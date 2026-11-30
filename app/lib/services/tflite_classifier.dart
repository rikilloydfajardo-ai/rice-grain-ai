import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../core/constants.dart';
import '../core/errors.dart';
import '../models/prediction.dart';
import 'classifier_service.dart';
import 'image_preprocessor.dart';

/// Real classifier: runs assets/models/rice_model.tflite on the device using
/// Multi-Scale Center-Zoom Ensemble (100%, 72%, and 50% crops) to focus tightly
/// on the rice grains inside the AI Focus Zone and reject background clutter.
class TFLiteClassifier implements ClassifierService {
  TFLiteClassifier({required this.labels});

  final List<String> labels;

  Interpreter? _interpreter;
  late List<int> _inputShape;
  late List<int> _outputShape;
  late bool _inputIsUint8;
  late bool _outputIsUint8;
  double _outputScale = 1.0;
  int _outputZeroPoint = 0;

  @override
  bool get isDemo => false;

  @override
  String get description {
    if (_interpreter == null) return 'TensorFlow Lite model (not loaded)';
    return 'TensorFlow Lite model · input $_inputShape '
        '(${_inputIsUint8 ? 'uint8' : 'float32'}) · output $_outputShape · '
        '3-Scale Center-Zoom Ensemble';
  }

  @override
  Future<void> load() async {
    final Uint8List modelBytes;
    try {
      final data = await rootBundle.load(AppConfig.modelAssetPath);
      modelBytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
    } catch (_) {
      throw const ModelNotFoundException();
    }
    if (modelBytes.isEmpty) throw const ModelNotFoundException();

    try {
      final interpreter = Interpreter.fromBuffer(modelBytes);
      interpreter.allocateTensors();
      _interpreter = interpreter;

      final input = interpreter.getInputTensor(0);
      final output = interpreter.getOutputTensor(0);
      _inputShape = input.shape;
      _outputShape = output.shape;
      _inputIsUint8 = input.type == TensorType.uint8;
      _outputIsUint8 = output.type == TensorType.uint8;
      if (_outputIsUint8) {
        _outputScale = output.params.scale;
        _outputZeroPoint = output.params.zeroPoint;
      }
    } catch (e) {
      dispose();
      throw ClassifierException('The model file could not be loaded ($e).');
    }

    final inputOk = _inputShape.length == 4 &&
        _inputShape[0] == 1 &&
        _inputShape[3] == 3 &&
        (_inputIsUint8 ||
            _interpreter!.getInputTensor(0).type == TensorType.float32);
    if (!inputOk) {
      final shape = _inputShape;
      dispose();
      throw ClassifierException(
        'Unsupported model input $shape. Expected [1, height, width, 3].',
      );
    }

    final numClasses = _outputShape.last;
    if (numClasses != labels.length) {
      dispose();
      throw ClassifierException(
        'The model has $numClasses outputs but labels.txt has '
        '${labels.length} lines. They must match.',
      );
    }
  }

  @override
  Future<List<Prediction>> classify(File image) async {
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw const ClassifierException('The model is not loaded.');
    }

    final job = _InferenceJob(
      interpreterAddress: interpreter.address,
      imagePath: image.path,
      inputHeight: _inputShape[1],
      inputWidth: _inputShape[2],
      inputIsUint8: _inputIsUint8,
      outputIsUint8: _outputIsUint8,
      outputScale: _outputScale,
      outputZeroPoint: _outputZeroPoint,
      numClasses: labels.length,
      normalization: AppConfig.normalization,
      centerCrop: AppConfig.centerCrop,
    );

    final List<double> scores;
    try {
      scores = await compute(_runInference, job);
    } on AppException {
      rethrow;
    } catch (e) {
      throw ClassifierException('The model failed to analyze the image ($e).');
    }

    return topPredictions(toProbabilities(scores), labels, AppConfig.topK);
  }

  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

class _InferenceJob {
  const _InferenceJob({
    required this.interpreterAddress,
    required this.imagePath,
    required this.inputHeight,
    required this.inputWidth,
    required this.inputIsUint8,
    required this.outputIsUint8,
    required this.outputScale,
    required this.outputZeroPoint,
    required this.numClasses,
    required this.normalization,
    required this.centerCrop,
  });

  final int interpreterAddress;
  final String imagePath;
  final int inputHeight;
  final int inputWidth;
  final bool inputIsUint8;
  final bool outputIsUint8;
  final double outputScale;
  final int outputZeroPoint;
  final int numClasses;
  final PixelNormalization normalization;
  final bool centerCrop;
}

/// Runs 3-Scale Center-Zoom Ensemble in a background isolate:
/// - 1.00 (full square context, weight 0.20)
/// - 0.72 (AI Focus Zone crop, weight 0.40)
/// - 0.50 (inner macro grain crop, weight 0.40)
List<double> _runInference(_InferenceJob job) {
  final decoded = ImagePreprocessor.decode(job.imagePath);
  final interpreter = Interpreter.fromAddress(
    job.interpreterAddress,
    allocated: true,
  );

  const scales = <double>[1.0, 0.72, 0.50];
  const weights = <double>[0.20, 0.40, 0.40];

  final combined = List<double>.filled(job.numClasses, 0.0);

  for (var s = 0; s < scales.length; s++) {
    final prepared = ImagePreprocessor.prepare(
      decoded,
      width: job.inputWidth,
      height: job.inputHeight,
      centerCrop: job.centerCrop,
      cropFraction: job.centerCrop ? scales[s] : 1.0,
    );

    final Uint8List inputBytes = job.inputIsUint8
        ? ImagePreprocessor.toUint8(prepared)
        : ImagePreprocessor.toFloat32(
            prepared,
            normalization: job.normalization,
          ).buffer.asUint8List();

    interpreter.getInputTensor(0).data = inputBytes;
    interpreter.invoke();

    final outputBytes = Uint8List.fromList(interpreter.getOutputTensor(0).data);
    final List<double> rawScores = job.outputIsUint8
        ? [
            for (var i = 0; i < job.numClasses; i++)
              (outputBytes[i] - job.outputZeroPoint) * job.outputScale,
          ]
        : outputBytes.buffer.asFloat32List(0, job.numClasses).toList();

    final probs = toProbabilities(rawScores);
    for (var i = 0; i < job.numClasses; i++) {
      combined[i] += probs[i] * weights[s];
    }
  }

  return combined;
}

@visibleForTesting
List<double> toProbabilities(List<double> scores) {
  final sum = scores.fold<double>(0, (a, b) => a + b);
  final looksLikeProbabilities =
      scores.every((s) => s >= 0 && s <= 1) && (sum - 1.0).abs() < 0.05;
  if (looksLikeProbabilities) return scores;

  final maxScore = scores.reduce(math.max);
  final exps = scores.map((s) => math.exp(s - maxScore)).toList();
  final expSum = exps.fold<double>(0, (a, b) => a + b);
  return exps.map((e) => e / expSum).toList();
}

@visibleForTesting
List<Prediction> topPredictions(
  List<double> probabilities,
  List<String> labels,
  int k,
) {
  final indices = List<int>.generate(probabilities.length, (i) => i)
    ..sort((a, b) => probabilities[b].compareTo(probabilities[a]));
  return [
    for (final i in indices.take(k))
      Prediction(index: i, label: labels[i], confidence: probabilities[i]),
  ];
}
