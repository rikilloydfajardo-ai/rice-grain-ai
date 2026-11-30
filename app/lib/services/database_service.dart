import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../models/nutrition_profile.dart';
import '../models/scan_result.dart';

/// All SQLite access lives here. The database is a single local file, so the
/// app needs no internet connection.
///
/// Tables:
///   nutrition_profiles  one row per nutrition source record (e.g. FNRI_A019)
///   nutrient_values     one row per nutrient of a profile (protein, iron, ...)
///   scan_history        one row per saved scan
///   app_meta            small key/value store (which data version is seeded)
class DatabaseService {
  static const String _metaNutritionVersion = 'nutrition_version';

  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), AppConfig.databaseName);
    return openDatabase(
      path,
      version: AppConfig.databaseVersion,
      // Needed so deleting a profile also deletes its nutrient rows.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE nutrition_profiles (
            id          TEXT PRIMARY KEY,
            food_name   TEXT NOT NULL,
            basis       TEXT NOT NULL,
            source      TEXT NOT NULL,
            data_status TEXT NOT NULL,
            note        TEXT
          )''');
        await db.execute('''
          CREATE TABLE nutrient_values (
            id           INTEGER PRIMARY KEY AUTOINCREMENT,
            profile_id   TEXT NOT NULL
                         REFERENCES nutrition_profiles(id) ON DELETE CASCADE,
            nutrient_key TEXT NOT NULL,
            label        TEXT NOT NULL,
            unit         TEXT NOT NULL,
            amount       REAL NOT NULL,
            sort_order   INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE scan_history (
            id               INTEGER PRIMARY KEY AUTOINCREMENT,
            image_path       TEXT NOT NULL,
            variety_id       TEXT NOT NULL,
            confidence       REAL NOT NULL,
            predictions_json TEXT NOT NULL,
            is_confident     INTEGER NOT NULL,
            is_demo          INTEGER NOT NULL,
            created_at       INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE app_meta (
            key   TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )''');
      },
    );
  }

  // ---- Nutrition ---------------------------------------------------------

  /// Seeds the nutrition tables on first launch, and again whenever the
  /// "version" number in nutrition.json is different from the seeded one.
  /// Returns true if the tables were (re)written.
  Future<bool> seedNutritionIfNeeded(NutritionDataset dataset) async {
    final db = await _database;
    final rows = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: [_metaNutritionVersion],
    );
    final seededVersion =
        rows.isEmpty ? null : int.tryParse(rows.first['value'] as String);
    if (seededVersion == dataset.version) return false;

    await reseedNutrition(dataset);
    return true;
  }

  /// Replaces ALL nutrition rows with the contents of [dataset].
  /// Scan history is not touched. No admin screen is needed: this is called
  /// automatically, or from the "Reload nutrition data" button on About.
  Future<void> reseedNutrition(NutritionDataset dataset) async {
    final db = await _database;
    // A transaction makes this all-or-nothing: a failure halfway through
    // leaves the old data in place.
    await db.transaction((txn) async {
      await txn.delete('nutrient_values');
      await txn.delete('nutrition_profiles');

      for (final profile in dataset.profiles) {
        await txn.insert('nutrition_profiles', {
          'id': profile.id,
          'food_name': profile.foodName,
          'basis': profile.basis,
          'source': profile.source,
          'data_status': profile.dataStatus,
          'note': profile.note,
        });
        for (var i = 0; i < profile.nutrients.length; i++) {
          final nutrient = profile.nutrients[i];
          await txn.insert('nutrient_values', {
            'profile_id': profile.id,
            'nutrient_key': nutrient.key,
            'label': nutrient.label,
            'unit': nutrient.unit,
            'amount': nutrient.amount,
            'sort_order': i,
          });
        }
      }

      await txn.insert(
        'app_meta',
        {'key': _metaNutritionVersion, 'value': '${dataset.version}'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Reads every profile together with its nutrient rows.
  Future<List<NutritionProfile>> getNutritionProfiles() async {
    final db = await _database;
    final profileRows = await db.query('nutrition_profiles', orderBy: 'id');
    final valueRows = await db.query(
      'nutrient_values',
      orderBy: 'profile_id, sort_order',
    );

    // Group nutrient rows by the profile they belong to.
    final valuesByProfile = <String, List<NutrientValue>>{};
    for (final row in valueRows) {
      valuesByProfile.putIfAbsent(row['profile_id'] as String, () => []).add(
            NutrientValue(
              key: row['nutrient_key'] as String,
              label: row['label'] as String,
              unit: row['unit'] as String,
              amount: (row['amount'] as num).toDouble(),
            ),
          );
    }

    return [
      for (final row in profileRows)
        NutritionProfile(
          id: row['id'] as String,
          foodName: row['food_name'] as String,
          basis: row['basis'] as String,
          source: row['source'] as String,
          dataStatus: row['data_status'] as String,
          note: row['note'] as String?,
          nutrients: valuesByProfile[row['id'] as String] ?? const [],
        ),
    ];
  }

  // ---- Scan history ------------------------------------------------------

  /// Saves a scan and returns it with its new database id.
  Future<ScanResult> insertScan(ScanResult scan) async {
    final db = await _database;
    final id = await db.insert('scan_history', scan.toMap()..remove('id'));
    return scan.copyWith(id: id);
  }

  /// Newest first.
  Future<List<ScanResult>> getScans() async {
    final db = await _database;
    final rows = await db.query('scan_history', orderBy: 'created_at DESC');
    return rows.map(ScanResult.fromMap).toList();
  }

  Future<void> deleteScan(int id) async {
    final db = await _database;
    await db.delete('scan_history', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearScans() async {
    final db = await _database;
    await db.delete('scan_history');
  }
}
