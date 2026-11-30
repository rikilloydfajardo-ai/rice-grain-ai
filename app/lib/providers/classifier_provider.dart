import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/errors.dart';
import '../models/prediction.dart';
import '../services/classifier_service.dart';
import '../services/mock_classifier.dart';
import '../services/tflite_classifier.dart';

/// Chooses which classifier the app uses and exposes it to the screens.
///
/// Rule: try the real TensorFlow Lite model first. If the model file is
/// missing or cannot be loaded, fall back to the mock and turn on demo mode.
class ClassifierProvider extends ChangeNotifier {
  ClassifierService? _service;
  String? _fallbackReason;

  /// true while the mock classifier is in use.
  bool get isDemoMode => _service?.isDemo ?? true;

  /// Why the real model is not being used (null when it is).
  String? get fallbackReason => _fallbackReason;

  /// Summary of the active classifier for the About screen.
  String get description => _service?.description ?? 'Not initialised';

  /// Called once from the splash screen, after the labels are loaded.
  Future<void> init(List<String> labels) async {
    _service?.dispose();

    final real = TFLiteClassifier(labels: labels);
    try {
      await real.load();
      _service = real;
      _fallbackReason = null;
    } catch (error) {
      // Missing model is the normal case for now; any other load error is
      // also handled by falling back, and its reason is kept for About.
      real.dispose();
      final mock = MockClassifier(labels: labels);
      await mock.load();
      _service = mock;
      _fallbackReason = friendlyError(error);
      debugPrint('Using mock classifier: $error');
    }
    notifyListeners();
  }

  /// Classifies a photo with whichever classifier is active.
  Future<List<Prediction>> classify(File image) async {
    final service = _service;
    if (service == null) {
      throw const ClassifierException('The classifier is not ready yet.');
    }
    return service.classify(image);
  }

  @override
  void dispose() {
    _service?.dispose();
    super.dispose();
  }
}
