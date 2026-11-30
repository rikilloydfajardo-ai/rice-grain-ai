import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../models/nutrition_profile.dart';
import '../models/variety.dart';

/// Reads the bundled data files (labels.txt and the two JSON files).
class AssetDataService {
  /// One class id per line; the line number is the model output index.
  Future<List<String>> loadLabels() async {
    final text = await rootBundle.loadString(AppConfig.labelsAssetPath);
    return parseLabels(text);
  }

  /// Returns the varieties in the same order as [labels]. A label without an
  /// entry in varieties.json gets a placeholder so the app keeps working.
  Future<List<Variety>> loadVarieties(List<String> labels) async {
    final text = await rootBundle.loadString(AppConfig.varietiesAssetPath);
    return parseVarieties(text, labels);
  }

  /// [cache] is false so "Reload nutrition data" always re-reads the file.
  Future<NutritionDataset> loadNutrition() async {
    final text = await rootBundle.loadString(
      AppConfig.nutritionAssetPath,
      cache: false,
    );
    return parseNutrition(text);
  }

  // The parse functions are separate and static so they can be unit tested
  // without running the app.

  static List<String> parseLabels(String text) {
    return const LineSplitter()
        .convert(text)
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  static List<Variety> parseVarieties(String text, List<String> labels) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    final byId = <String, Variety>{};
    for (final item in json['varieties'] as List) {
      final variety = Variety.fromJson(item as Map<String, dynamic>);
      byId[variety.id] = variety;
    }
    return [for (final id in labels) byId[id] ?? Variety.unknown(id)];
  }

  static NutritionDataset parseNutrition(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    final definitions = json['nutrient_definitions'] as List;
    final basis = json['basis'] as String? ?? 'per 100 g';
    return NutritionDataset(
      version: json['version'] as int? ?? 1,
      profiles: [
        for (final item in json['profiles'] as List)
          NutritionProfile.fromJson(
            item as Map<String, dynamic>,
            definitions: definitions,
            basis: basis,
          ),
      ],
    );
  }
}
