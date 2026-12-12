/// Stores report photo bytes in local storage that survives restarts.
///
/// The concrete implementation is chosen at compile time:
///   * Web    -> the browser's IndexedDB (`photo_storage_web.dart`)
///   * Native -> files in the app documents directory (`photo_storage_io.dart`)
///
/// Reports store only the photo IDs in Hive; the bytes live in this storage.
library;

export 'photo_storage_io.dart'
    if (dart.library.js_interop) 'photo_storage_web.dart';
