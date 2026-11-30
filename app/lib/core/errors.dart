// Custom exceptions. Each one carries a message that is safe to show to the
// user, so screens can simply display `error.message`.

class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The photo could not be read (corrupt file, unsupported format, missing).
class ImageDecodeException extends AppException {
  const ImageDecodeException([
    super.message =
        'This image could not be read. Please take or choose another photo.',
  ]);
}

/// assets/models/rice_model.tflite is not in the app yet. This is expected
/// until the trained model is added, and triggers demo mode.
class ModelNotFoundException extends AppException {
  const ModelNotFoundException()
      : super('No trained model found (rice_model.tflite).');
}

/// The model file exists but could not be loaded or run.
class ClassifierException extends AppException {
  const ClassifierException(super.message);
}

/// Returns a user-friendly message for any error object.
String friendlyError(Object error) {
  if (error is AppException) return error.message;
  return 'Something went wrong. Please try again.';
}
