import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Native (Android, iOS, Windows, macOS, Linux) implementation of
/// [PhotoStorage].
///
/// Photo bytes are written to files inside the app's documents directory,
/// which the OS keeps across app restarts. The report itself only stores the
/// photo IDs in Hive.
class PhotoStorage {
  static Directory? _directory;

  static Future<Directory> _photoDirectory() async {
    if (_directory != null) return _directory!;

    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}report_photos');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    _directory = dir;
    return dir;
  }

  static File _fileFor(Directory dir, String id) =>
      File('${dir.path}${Platform.pathSeparator}$id.jpg');

  static Future<void> save(String id, Uint8List bytes) async {
    final dir = await _photoDirectory();
    await _fileFor(dir, id).writeAsBytes(bytes, flush: true);
  }

  static Future<Uint8List?> read(String id) async {
    final dir = await _photoDirectory();
    final file = _fileFor(dir, id);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  static Future<void> delete(String id) async {
    final dir = await _photoDirectory();
    final file = _fileFor(dir, id);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
