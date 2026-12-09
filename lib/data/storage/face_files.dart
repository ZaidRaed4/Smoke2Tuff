import 'dart:async';

import 'package:flutter/foundation.dart';

import 'face_files_none.dart'
    if (dart.library.io) 'face_files_io.dart'
    as platform;

abstract class FaceFiles {
  Future<Uint8List?> read(String key);

  Future<void> write(String key, Uint8List bytes);

  Future<void> deletePack(String packId);
}

FaceFiles openFaceFiles(String uid) => platform.openFaceFiles(uid);

class NoFaceFiles implements FaceFiles {
  const NoFaceFiles();

  @override
  Future<Uint8List?> read(String key) async => null;

  @override
  Future<void> write(String key, Uint8List bytes) async {}

  @override
  Future<void> deletePack(String packId) async {}
}

Future<Uint8List> loadFace(
  String key, {
  required Map<String, Uint8List> fresh,
  required FaceFiles files,
  required Future<Uint8List?> Function() download,
  int attempts = 3,
  Duration pause = const Duration(seconds: 1),
}) async {
  final local = fresh[key] ?? await files.read(key);
  if (local != null) return local;
  Object error = StateError('photo $key is missing');
  for (var attempt = 0; attempt < attempts; attempt++) {
    if (attempt > 0) await Future<void>.delayed(pause * attempt);
    try {
      final bytes = await download();
      if (bytes == null) continue;
      await files.write(key, bytes);
      return bytes;
    } on Object catch (e) {
      error = e;
    }
  }
  throw error;
}
