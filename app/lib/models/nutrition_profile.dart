/// One row of the nutrition table, e.g. Protein 7.4 g (per 100 g).
class NutrientValue {
  const NutrientValue({
    required this.key,
    required this.label,
    required this.unit,
    required this.amount,
  });

  final String key;
  final String label;
  final String unit;

  /// Amount per 100 g of raw rice.
  final double amount;

  /// Amount for a serving of [grams] (simple proportion of the 100 g value).
  double amountFor(double grams) => amount * grams / 100.0;
}

/// A set of nutrient values from one source (e.g. FNRI food item A019).
/// Several varieties can share the same profile.
class NutritionProfile {
  const NutritionProfile({
    required this.id,
    required this.foodName,
    required this.basis,
    required this.source,
    required this.dataStatus,
    required this.nutrients,
    this.note,
  });

  static const String statusVerified = 'verified';
  static const String statusPending = 'pending';

  final String id;
  final String foodName;

  /// e.g. "per 100 g, raw/uncooked".
  final String basis;

  /// Where the numbers come from. Required for every record.
  final String source;

  /// "verified" or "pending".
  final String dataStatus;

  final String? note;
  final List<NutrientValue> nutrients;

  bool get isVerified => dataStatus == statusVerified;

  /// Pending profiles have no numbers at all — we never show invented values.
  bool get hasValues => nutrients.isNotEmpty;

  /// Builds a profile from nutrition.json. [definitions] gives the label,
  /// unit and display order of each nutrient key.
  factory NutritionProfile.fromJson(
    Map<String, dynamic> json, {
    required List<dynamic> definitions,
    required String basis,
  }) {
    final raw = (json['nutrients'] as Map<String, dynamic>?) ?? const {};
    final nutrients = <NutrientValue>[];
    for (final def in definitions.cast<Map<String, dynamic>>()) {
      final key = def['key'] as String;
      final amount = raw[key];
      // Nutrients missing from the source are skipped, not shown as zero.
      if (amount is num) {
        nutrients.add(
          NutrientValue(
            key: key,
            label: def['label'] as String,
            unit: def['unit'] as String,
            amount: amount.toDouble(),
          ),
        );
      }
    }
    return NutritionProfile(
      id: json['id'] as String,
      foodName: json['food_name'] as String,
      basis: basis,
      source: json['source'] as String,
      dataStatus: json['data_status'] as String,
      note: json['note'] as String?,
      nutrients: nutrients,
    );
  }
}

/// Everything read from nutrition.json.
class NutritionDataset {
  const NutritionDataset({required this.version, required this.profiles});

  /// Increase this number in the JSON to make the app re-seed SQLite.
  final int version;
  final List<NutritionProfile> profiles;
}
