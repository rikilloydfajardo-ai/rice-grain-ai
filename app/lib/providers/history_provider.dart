import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../models/prediction.dart';
import '../models/scan_result.dart';
import '../services/database_service.dart';
import '../services/image_storage_service.dart';

/// The list of past scans, kept in sync with the scan_history table.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider(this._database, [ImageStorageService? storage])
      : _storage = storage ?? ImageStorageService();

  final DatabaseService _database;
  final ImageStorageService _storage;

  List<ScanResult> _scans = [];

  /// Newest first.
  List<ScanResult> get scans => List.unmodifiable(_scans);

  Future<void> load() async {
    _scans = await _database.getScans();
    notifyListeners();
  }

  /// Stores a finished scan: copies the photo into app storage and writes a
  /// row to SQLite.
  ///
  /// A result below the confidence threshold is still kept so the user can
  /// review it, but it is flagged `isConfident = false` and shown as
  /// "Low confidence" everywhere — it is never presented as a confident result.
  Future<ScanResult> saveScan({
    required File image,
    required List<Prediction> predictions,
    required bool isDemo,
  }) async {
    final savedPath = await _storage.saveScanImage(image);
    final scan = await _database.insertScan(
      ScanResult(
        imagePath: savedPath,
        predictions: predictions,
        isConfident:
            predictions.first.confidence >= AppConfig.confidenceThreshold,
        isDemo: isDemo,
        createdAt: DateTime.now(),
      ),
    );
    _scans.insert(0, scan);
    notifyListeners();
    return scan;
  }

  /// Deletes one scan and its photo.
  Future<void> delete(ScanResult scan) async {
    final id = scan.id;
    if (id != null) await _database.deleteScan(id);
    await _storage.deleteImage(scan.imagePath);
    _scans.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  /// Deletes every scan and every saved photo.
  Future<void> clearAll() async {
    await _database.clearScans();
    await _storage.deleteAllImages();
    _scans = [];
    notifyListeners();
  }
}
