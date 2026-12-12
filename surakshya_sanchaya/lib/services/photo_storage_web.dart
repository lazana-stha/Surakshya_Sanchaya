import 'dart:typed_data';

import 'package:idb_shim/idb_browser.dart';

/// Web implementation of [PhotoStorage].
///
/// Photo bytes are kept in the browser's IndexedDB database, which persists
/// across page refreshes and full browser restarts. The report itself only
/// stores the photo IDs in Hive.
class PhotoStorage {
  static Database? _database;

  static Future<Database> _openDatabase() async {
    if (_database != null) return _database!;

    final factory = getIdbFactory();
    if (factory == null) {
      throw Exception('Browser photo storage is unavailable.');
    }

    _database = await factory.open(
      'surakshya_photos',
      version: 1,
      onUpgradeNeeded: (event) {
        event.database.createObjectStore('photos');
      },
    );

    return _database!;
  }

  static Future<void> save(String id, Uint8List bytes) async {
    final db = await _openDatabase();
    final txn = db.transaction('photos', idbModeReadWrite);
    txn.objectStore('photos').put(bytes, id);
    await txn.completed;
  }

  static Future<Uint8List?> read(String id) async {
    final db = await _openDatabase();
    final txn = db.transaction('photos', idbModeReadOnly);
    final result = await txn.objectStore('photos').getObject(id);
    await txn.completed;

    if (result == null) return null;
    if (result is Uint8List) return result;
    if (result is List<int>) return Uint8List.fromList(result);
    return null;
  }

  static Future<void> delete(String id) async {
    final db = await _openDatabase();
    final txn = db.transaction('photos', idbModeReadWrite);
    txn.objectStore('photos').delete(id);
    await txn.completed;
  }
}
