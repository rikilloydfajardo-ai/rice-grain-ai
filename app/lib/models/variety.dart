/// One rice class the model can recognise. Loaded from
/// assets/data/varieties.json — never hardcoded in the UI.
class Variety {
  const Variety({
    required this.id,
    required this.name,
    required this.grainColor,
    required this.colorHex,
    required this.category,
    required this.evidenceNote,
    required this.description,
    required this.nutritionProfileId,
    this.nutritionNote,
    this.healthTags = const [],
    this.waterRatio = 1.25,
    this.cookingTimeMins = 25,
    this.cookingTips = '',
    this.marketPriceRange = '₱50 – ₱65 / kg',
    this.avgPricePerKg = 55.0,
  });

  /// Same text as the line in labels.txt, e.g. "nsic_rc160".
  final String id;

  /// Display name, e.g. "NSIC Rc160".
  final String name;

  /// e.g. "White", "Red", "Black/Purple-black".
  final String grainColor;

  /// Color of the chip shown beside the name, e.g. "#9C4A3A".
  final String colorHex;

  /// "documented", "market" or "da_listed".
  final String category;

  /// Where the evidence for this class comes from.
  final String evidenceNote;

  final String description;

  /// Links to NutritionProfile.id. Null only for labels with no metadata.
  final String? nutritionProfileId;

  /// Extra caveat shown above the nutrition table (may be null).
  final String? nutritionNote;

  /// Key health, dietary, and agronomic badges (e.g. "Low GI", "Anthocyanins")
  final List<String> healthTags;

  /// Recommended water-to-grain ratio (cups of water per 1 cup of raw grain)
  final double waterRatio;

  /// Estimated cooking duration in minutes
  final int cookingTimeMins;

  /// Practical advice on soaking, temperature, and resting
  final String cookingTips;

  /// Average market price range at Cabadbaran Public Market
  final String marketPriceRange;

  /// Average baseline price in Philippine Pesos per kilogram
  final double avgPricePerKg;

  factory Variety.fromJson(Map<String, dynamic> json) {
    return Variety(
      id: json['id'] as String,
      name: json['name'] as String,
      grainColor: json['grain_color'] as String? ?? 'Unknown',
      colorHex: json['color_hex'] as String? ?? '#9E9E9E',
      category: json['category'] as String? ?? 'documented',
      evidenceNote: json['evidence_note'] as String? ?? '',
      description: json['description'] as String? ?? '',
      nutritionProfileId: json['nutrition_profile_id'] as String?,
      nutritionNote: json['nutrition_note'] as String?,
      healthTags: (json['health_tags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      waterRatio: (json['water_ratio'] as num?)?.toDouble() ?? 1.25,
      cookingTimeMins: (json['cooking_time_mins'] as num?)?.toInt() ?? 25,
      cookingTips: json['cooking_tips'] as String? ?? '',
      marketPriceRange:
          json['market_price_range'] as String? ?? '₱50 – ₱65 / kg',
      avgPricePerKg: (json['avg_price_per_kg'] as num?)?.toDouble() ?? 55.0,
    );
  }

  /// Used when labels.txt contains a class that has no entry in
  /// varieties.json yet, so a new model still works before the JSON is updated.
  factory Variety.unknown(String id) {
    return Variety(
      id: id,
      name: id,
      grainColor: 'Unknown',
      colorHex: '#9E9E9E',
      category: 'documented',
      evidenceNote: 'No details added yet',
      description: 'No description has been added for this class yet.',
      nutritionProfileId: null,
    );
  }
}

