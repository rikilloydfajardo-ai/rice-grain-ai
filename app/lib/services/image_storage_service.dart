import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';

/// Keeps scan photos in the app's private documents directory.
///
/// This folder belongs to the app, so no storage permission is needed and the
/// photos are removed automatically if the app is uninstalled.
class ImageStorageService {
  Future<Directory> _scansDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(documents.path, AppConfig.scansFolder));
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  /// Copies a camera/gallery/cropped photo (which lives in a temporary cache
  /// folder) into permanent app storage. Returns the new path.
  Future<String> saveScanImage(File source) async {
    final dir = await _scansDirectory();
    final extension = p.extension(source.path).isEmpty
        ? '.jpg'
        : p.extension(source.path);
    final name = 'scan_${DateTime.now().millisecondsSinceEpoch}$extension';
    final saved = await source.copy(p.join(dir.path, name));
    return saved.path;
  }

  /// Deletes one saved photo. A missing file is not an error.
  Future<void> deleteImage(String path) async {
    final file = File(path);
    if (file.existsSync()) await file.delete();
  }

  /// Deletes every saved photo.
  Future<void> deleteAllImages() async {
    final dir = await _scansDirectory();
    if (dir.existsSync()) await dir.delete(recursive: true);
  }
}
