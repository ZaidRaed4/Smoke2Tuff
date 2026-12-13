import 'dart:async';
import 'dart:collection';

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

/// The cloud answered, but without a photo the app can use, so asking again
/// won't help. [found] says what came back instead.
class MissingPhoto implements Exception {
  const MissingPhoto(this.key, [this.found]);

  final String key;
  final String? found;

  @override
  String toString() => found == null
      ? 'photo $key is not in the cloud'
      : 'photo $key came back unusable: $found';
}

/// Lets only [limit] downloads run at once and queues the rest, so opening
/// a full shelf doesn't start every photo at the same moment and leave them
/// all fighting over the connection until they time out together.
class DownloadQueue {
  DownloadQueue([this.limit = 2]);

  final int limit;
  int _running = 0;
  final _waiting = Queue<Completer<void>>();

  Future<T> run<T>(Future<T> Function() task) async {
    if (_running < limit) {
      _running++;
    } else {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    }
    try {
      return await task();
    } finally {
      if (_waiting.isNotEmpty) {
        _waiting.removeFirst().complete();
      } else {
        _running--;
      }
    }
  }
}

/// Finds a photo on the phone, or downloads it and keeps a copy on the
/// phone. A failed download is tried again, waiting longer each time, so a
/// weak connection gets a couple of minutes to come back.
Future<Uint8List> loadFace(
  String key, {
  required Map<String, Uint8List> fresh,
  required FaceFiles files,
  required Future<Uint8List?> Function() download,
  int attempts = 8,
  Duration pause = const Duration(seconds: 1),
  Duration longestPause = const Duration(seconds: 30),
}) async {
  Object error = MissingPhoto(key);
  for (var attempt = 0; attempt < attempts; attempt++) {
    if (attempt > 0) {
      final wait = pause * (1 << (attempt - 1));
      await Future<void>.delayed(wait < longestPause ? wait : longestPause);
    }
    final local = fresh[key] ?? await files.read(key);
    if (local != null) return local;
    try {
      final bytes = await download();
      if (bytes == null) throw MissingPhoto(key);
      await files.write(key, bytes);
      return bytes;
    } on MissingPhoto {
      rethrow;
    } on Object catch (e) {
      error = e;
    }
  }
  throw error;
}
