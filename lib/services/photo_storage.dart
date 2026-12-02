// In plain words: saves each scan photo inside the app's own folder.
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// Keeps scan photos on the device instead of in Supabase storage. Photos are
// saved shrunk, since a scan only needs to be recognisable when reviewed.
class PhotoStorage {
  const PhotoStorage();

  static const _folder = 'scan_photos';

  // Longest side of the saved copy, which keeps a photo near 200 KB.
  static const _maxSide = 1024;
  static const _quality = 80;

  static Directory? _dir;

  static Future<Directory> _photoDir() async {
    final cached = _dir;
    if (cached != null) return cached;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _folder));
    if (!dir.existsSync()) await dir.create(recursive: true);
    return _dir = dir;
  }

  // Saves a shrunk copy and returns its file name, which is what the scan
  // row stores. Shrinking happens here so history stays small.
  Future<String> save(File photo, String scanId) async {
    final dir = await _photoDir();
    final name = '$scanId.jpg';
    final decoded = img.decodeImage(await photo.readAsBytes());
    if (decoded == null) throw const FormatException('Unreadable image.');
    final upright = img.bakeOrientation(decoded);
    final resized = upright.width >= upright.height
        ? img.copyResize(upright, width: _maxSide)
        : img.copyResize(upright, height: _maxSide);
    final target = upright.width <= _maxSide && upright.height <= _maxSide
        ? upright
        : resized;
    await File(p.join(dir.path, name))
        .writeAsBytes(img.encodeJpg(target, quality: _quality));
    return name;
  }

  // Writes bytes downloaded from the backup under the given name, used when
  // a reinstalled phone restores its history.
  Future<void> saveBytes(String name, Uint8List bytes) async {
    final dir = await _photoDir();
    await File(p.join(dir.path, name)).writeAsBytes(bytes);
  }

  // Full path for a saved photo, or null when the file is gone, for example
  // after the app's data was cleared.
  Future<File?> file(String name) async {
    final dir = await _photoDir();
    final file = File(p.join(dir.path, name));
    return file.existsSync() ? file : null;
  }

  // Best effort: a missing file is fine, the scan row is deleted either way.
  Future<void> delete(String name) async {
    final found = await file(name);
    try {
      await found?.delete();
    } catch (_) {
      // Ignored, nothing the user can do about it.
    }
  }
}
