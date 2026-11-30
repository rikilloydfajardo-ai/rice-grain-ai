import 'package:flutter/foundation.dart';

import '../models/nutrition_profile.dart';
import '../models/variety.dart';
import '../services/asset_data_service.dart';
import '../services/database_service.dart';

/// Holds the reference data the whole app reads: the class labels, the rice
/// varieties, and the nutrition profiles (served from SQLite).
class AppDataProvider extends ChangeNotifier {
  AppDataProvider(this._database, [AssetDataService? assets])
      : _assets = assets ?? AssetDataService();

  final DatabaseService _database;
  final AssetDataService _assets;

  List<String> _labels = const [];
  List<Variety> _varieties = const [];
  Map<String, Variety> _varietyById = const {};
  Map<String, NutritionProfile> _profileById = const {};

  /// Class ids in model-output order.
  List<String> get labels => _labels;

  /// All varieties, in the same order as [labels].
  List<Variety> get varieties => _varieties;

  /// Called once from the splash screen.
  Future<void> load() async {
    _labels = await _assets.loadLabels();
    _varieties = await _assets.loadVarieties(_labels);
    _varietyById = {for (final v in _varieties) v.id: v};

    // First launch (or a new data version): copy nutrition.json into SQLite.
    final dataset = await _assets.loadNutrition();
    await _database.seedNutritionIfNeeded(dataset);
    await _readProfilesFromDatabase();
    notifyListeners();
  }

  /// Throws away the nutrition rows in SQLite and loads them again from
  /// nutrition.json. Returns how many profiles were loaded.
  Future<int> reseedNutrition() async {
    final dataset = await _assets.loadNutrition();
    await _database.reseedNutrition(dataset);
    await _readProfilesFromDatabase();
    notifyListeners();
    return _profileById.length;
  }

  Future<void> _readProfilesFromDatabase() async {
    final profiles = await _database.getNutritionProfiles();
    _profileById = {for (final p in profiles) p.id: p};
  }

  /// Looks up a variety by its label. Never returns null: an unknown label
  /// gets a placeholder so old history rows still display.
  Variety varietyById(String id) => _varietyById[id] ?? Variety.unknown(id);

  /// The nutrition profile linked to [variety], or null if none is linked.
  NutritionProfile? profileFor(Variety variety) =>
      _profileById[variety.nutritionProfileId];
}
