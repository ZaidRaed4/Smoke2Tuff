import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'face_files.dart';

FaceFiles openFaceFiles(String uid) => DiskFaceFiles(
  () async =>
      Directory('${(await getApplicationSupportDirectory()).path}/faces/$uid'),
);

class DiskFaceFiles implements FaceFiles {
  DiskFaceFiles(this._locate);

  final Future<Directory> Function() _locate;
  Future<Directory>? _folder;

  Future<File> _file(String key) async {
    final folder = await (_folder ??= _locate());
    return File('${folder.path}/${key.replaceAll('/', '_')}.jpg');
  }

  @override
  Future<Uint8List?> read(String key) async {
    try {
      final file = await _file(key);
      return await file.exists() ? await file.readAsBytes() : null;
    } on Object catch (error) {
      debugPrint('photo file $key unreadable: $error');
      return null;
    }
  }

  @override
  Future<void> write(String key, Uint8List bytes) async {
    try {
      final file = await _file(key);
      await file.parent.create(recursive: true);
      final temp = File('${file.path}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
    } on Object catch (error) {
      debugPrint('photo file $key not saved: $error');
    }
  }

  @override
  Future<void> deletePack(String packId) async {
    try {
      final folder = await (_folder ??= _locate());
      if (!await folder.exists()) return;
      await for (final entry in folder.list()) {
        if (entry is File &&
            entry.uri.pathSegments.last.startsWith('${packId}_')) {
          await entry.delete();
        }
      }
    } on Object catch (error) {
      debugPrint('photo files of $packId not removed: $error');
    }
  }
}
