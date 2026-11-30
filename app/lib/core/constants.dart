// Central place for every value the team may need to tune.
// Nothing in the UI or services should hardcode these numbers or paths.

/// How pixel values (0-255) are converted before they are given to the model.
/// This MUST match what was used when the model was trained.
enum PixelNormalization {
  /// pixel / 255  ->  0.0 to 1.0 (most custom CNNs, "rescale=1./255").
  zeroToOne,

  /// (pixel / 127.5) - 1  ->  -1.0 to 1.0 (Keras MobileNetV2 preprocess_input).
  minusOneToOne,

  /// No scaling, 0 to 255. Use this when the model already contains its own
  /// Rescaling/preprocessing layer.
  raw0To255,
}

class AppConfig {
  AppConfig._();

  // ---- Asset paths -------------------------------------------------------
  /// The two files to replace when the trained model is ready.
  static const String modelAssetPath = 'assets/models/rice_model.tflite';
  static const String labelsAssetPath = 'assets/models/labels.txt';

  static const String varietiesAssetPath = 'assets/data/varieties.json';
  static const String nutritionAssetPath = 'assets/data/nutrition.json';

  // ---- Classification ----------------------------------------------------
  /// Below this top-1 confidence the app asks the user to retake the photo.
  static const double confidenceThreshold = 0.60;

  /// How many predictions are shown on the result screen.
  static const int topK = 3;

  // ---- Image preprocessing ----------------------------------------------
  /// Only used in demo mode. The real classifier reads the input size from
  /// the model itself.
  static const int defaultInputSize = 224;

  /// Change to [PixelNormalization.minusOneToOne] for a MobileNetV2 model
  /// trained with Keras preprocess_input.
  static const PixelNormalization normalization = PixelNormalization.zeroToOne;

  /// true  = cut the largest centered square, then resize (no distortion).
  /// false = squash the whole photo into the model input size.
  static const bool centerCrop = true;

  // ---- Mock classifier ---------------------------------------------------
  /// Fake "thinking" time so the loading state is visible in demo mode.
  static const Duration mockDelay = Duration(milliseconds: 1200);

  // ---- Storage -----------------------------------------------------------
  static const String databaseName = 'rice_grain.db';
  static const int databaseVersion = 1;

  /// Sub-folder of the app documents directory where scan photos are kept.
  static const String scansFolder = 'scans';
}

/// Text shown on the Splash and About screens.
class AppInfo {
  AppInfo._();

  static const String appName = 'Rice Grain AI';
  static const String projectTitle =
      'AI-Based Rice Grain Variety Classification and Nutritional Information '
      'System Using Image Processing and Mobile Camera';
  static const String institution =
      'Caraga State University Cabadbaran Campus (CSUCC)';
  static const String location = 'Cabadbaran City, Agusan del Norte';
  static const String program = 'BSIT Capstone Project';

  // TODO(team): replace these placeholders with the real names.
  static const List<String> teamMembers = [
    'Team member 1 (placeholder)',
    'Team member 2 (placeholder)',
    'Team member 3 (placeholder)',
  ];
  static const String adviser = 'Adviser name (placeholder)';

  static const List<String> dataSources = [
    'DOST-FNRI Philippine Food Composition Table (PhilFCT) — nutritional values',
    'Department of Agriculture (DA) — list of rice varieties',
    'Cabadbaran Public Market monitoring — locally sold rice types',
  ];

  static const String disclaimer =
      'Results are AI estimates based on a photo and may be wrong. They are '
      'not a laboratory analysis and must not be used as the only basis for '
      'buying, selling, labeling, or dietary decisions. Nutritional values are '
      'reference values per 100 g of raw rice and can differ between samples.';
}
