/// One guess from the classifier: which class, and how sure it is.
class Prediction {
  const Prediction({
    required this.index,
    required this.label,
    required this.confidence,
  });

  /// Position in the model output = line number in labels.txt (from 0).
  final int index;

  /// Class id from labels.txt, e.g. "brown_rice".
  final String label;

  /// 0.0 to 1.0.
  final double confidence;

  Map<String, dynamic> toJson() => {
        'index': index,
        'label': label,
        'confidence': confidence,
      };

  factory Prediction.fromJson(Map<String, dynamic> json) {
    return Prediction(
      index: json['index'] as int,
      label: json['label'] as String,
      confidence: (json['confidence'] as num).toDouble(),
    );
  }
}
