import 'dart:io';

import '../models/prediction.dart';

/// Contract every classifier must follow.
///
/// The rest of the app only talks to this interface, so it does not care
/// whether the real TensorFlow Lite model or the mock is behind it. That is
/// what lets the trained model be dropped in later without touching any screen.
abstract class ClassifierService {
  /// true for the mock classifier (the UI then shows the "Demo mode" banner).
  bool get isDemo;

  /// Short human-readable summary for the About screen.
  String get description;

  /// Prepares the classifier. Throws if it cannot be used.
  Future<void> load();

  /// Classifies [image] and returns the best predictions, most likely first.
  Future<List<Prediction>> classify(File image);

  /// Frees native resources.
  void dispose();
}
