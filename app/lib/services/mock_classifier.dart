import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../models/prediction.dart';
import 'classifier_service.dart';
import 'image_preprocessor.dart';

/// Stand-in classifier used until the trained model exists.
///
/// It does NOT look at the grains. It returns made-up but realistic-looking
/// top-3 results so the whole app flow can be built, tested and demonstrated.
/// The UI always shows a "Demo mode" banner while this is active.
class MockClassifier implements ClassifierService {
  MockClassifier({required this.labels});

  final List<String> labels;

  @override
  bool get isDemo => true;

  @override
  String get description =>
      'Mock classifier (demo mode) · results are simulated, not real';

  @override
  Future<void> load() async {}

  @override
  Future<List<Prediction>> classify(File image) async {
    // Still run the real preprocessing in a background isolate, so that part
    // of the pipeline is exercised and a corrupt image fails here exactly as
    // it would with the real model. Only the model itself is faked.
    await compute(preprocessForDemo, image.path);
    await Future<void>.delayed(AppConfig.mockDelay);

    // Seeding with the file size makes the same photo give the same answer.
    final random = Random(await image.length());
    return generate(random, labels, AppConfig.topK);
  }

  /// Builds [k] fake predictions whose confidences are sorted and sum to < 1.
  /// The top confidence ranges from 45% to 97%, so the "low confidence" path
  /// also shows up from time to time.
  @visibleForTesting
  static List<Prediction> generate(Random random, List<String> labels, int k) {
    final indices = List<int>.generate(labels.length, (i) => i)
      ..shuffle(random);
    final count = min(k, labels.length);

    final confidences = <double>[];
    var remaining = 1.0;
    for (var i = 0; i < count; i++) {
      final double share;
      if (i == 0) {
        share = 0.45 + random.nextDouble() * 0.52;
      } else {
        // Each next guess takes 50-80% of what is left, so it is always
        // smaller than the one before it.
        share = remaining * (0.5 + random.nextDouble() * 0.3);
      }
      confidences.add(share);
      remaining -= share;
    }

    return [
      for (var i = 0; i < count; i++)
        Prediction(
          index: indices[i],
          label: labels[indices[i]],
          confidence: confidences[i],
        ),
    ];
  }

  @override
  void dispose() {}
}
