import 'dart:convert';

import 'prediction.dart';

/// One completed scan: the saved photo plus the classifier's top predictions.
/// This is what the History screen lists and what the scan_history table stores.
class ScanResult {
  const ScanResult({
    this.id,
    required this.imagePath,
    required this.predictions,
    required this.isConfident,
    required this.isDemo,
    required this.createdAt,
  });

  /// Database row id (null until saved).
  final int? id;

  /// Path of the photo inside the app documents directory.
  final String imagePath;

  /// Sorted from most to least likely. Never empty.
  final List<Prediction> predictions;

  /// false when the top confidence was below AppConfig.confidenceThreshold.
  final bool isConfident;

  /// true when the mock classifier produced this result.
  final bool isDemo;

  final DateTime createdAt;

  Prediction get top => predictions.first;

  ScanResult copyWith({int? id}) {
    return ScanResult(
      id: id ?? this.id,
      imagePath: imagePath,
      predictions: predictions,
      isConfident: isConfident,
      isDemo: isDemo,
      createdAt: createdAt,
    );
  }

  /// Row for the scan_history table.
  Map<String, Object?> toMap() => {
        'id': id,
        'image_path': imagePath,
        'variety_id': top.label,
        'confidence': top.confidence,
        'predictions_json':
            jsonEncode(predictions.map((p) => p.toJson()).toList()),
        'is_confident': isConfident ? 1 : 0,
        'is_demo': isDemo ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory ScanResult.fromMap(Map<String, Object?> map) {
    final decoded = jsonDecode(map['predictions_json'] as String) as List;
    return ScanResult(
      id: map['id'] as int?,
      imagePath: map['image_path'] as String,
      predictions: decoded
          .map((e) => Prediction.fromJson(e as Map<String, dynamic>))
          .toList(),
      isConfident: (map['is_confident'] as int) == 1,
      isDemo: (map['is_demo'] as int) == 1,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}
