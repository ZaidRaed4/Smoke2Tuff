import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../pack.dart';
import 'face_files.dart';
import 'pack_storage.dart';

class FirestorePackStorage implements PackStorage {
  FirestorePackStorage(this._user, this._files);

  factory FirestorePackStorage.forUser(String uid) => FirestorePackStorage(
    FirebaseFirestore.instance.collection('users').doc(uid),
    openFaceFiles(uid),
  );

  final DocumentReference<Map<String, dynamic>> _user;
  final FaceFiles _files;
  final _fresh = <String, Uint8List>{};
  final _downloads = DownloadQueue();

  CollectionReference<Map<String, dynamic>> get _packs =>
      _user.collection('packs');

  CollectionReference<Map<String, dynamic>> _faces(String packId) =>
      _packs.doc(packId).collection('faces');

  @override
  Stream<List<Pack>> watchPacks() => _packs.snapshots().map(
    (snapshot) => [
      for (final doc in snapshot.docs)
        if (_read(doc) case final pack?) pack,
    ],
  );

  Pack? _read(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    try {
      return Pack.fromJson({...doc.data(), 'id': doc.id});
    } catch (error) {
      debugPrint('skipped unreadable pack ${doc.id}: $error');
      return null;
    }
  }

  @override
  Future<void> savePack(Pack pack) async =>
      _commit(_packs.doc(pack.id).set(pack.toJson()));

  @override
  Future<void> deletePack(String packId) async {
    _fresh.removeWhere((key, _) => key.startsWith('$packId/'));
    unawaited(_files.deletePack(packId));
    final batch = _user.firestore.batch();
    for (final face in PackFace.values) {
      batch.delete(_faces(packId).doc(face.name));
    }
    batch.delete(_packs.doc(packId));
    _commit(batch.commit());
  }

  @override
  Future<String> writeFace(String packId, PackFace face, Uint8List jpeg) async {
    final key = '$packId/${face.name}';
    _fresh[key] = jpeg;
    await _files.write(key, jpeg);
    await FaceImage(key, this, () async => jpeg).evict();
    _commit(
      _faces(packId).doc(face.name).set({'jpeg': Blob(jpeg)}),
      onError: (error) => _note('photoUploadError', '$key: $error'),
    );
    return key;
  }

  @override
  ImageProvider face(String key) => FaceImage(key, this, () => _load(key));

  Future<Uint8List> _load(String key) async {
    final started = Stopwatch()..start();
    try {
      return await loadFace(
        key,
        fresh: _fresh,
        files: _files,
        download: () => _download(key),
      );
    } on Object catch (error) {
      _note(
        'photoError',
        '$key after ${started.elapsed.inSeconds}s: '
            '${error.runtimeType}: $error',
      );
      rethrow;
    }
  }

  /// Fetches a photo. If the first answer has no usable photo, it asks the
  /// server directly once more, in case the phone's Firebase cache is stale.
  /// If that fails too, the error says exactly what came back, so the note
  /// left on the account shows the real cause.
  Future<Uint8List?> _download(String key) => _downloads.run(() async {
    final [packId, face] = key.split('/');
    final doc = _faces(packId).doc(face);
    const wait = Duration(seconds: 60);
    final first = await doc.get().timeout(wait);
    final bytes = jpegBytes(first.data()?['jpeg']);
    if (bytes != null) return bytes;
    final server = await doc
        .get(const GetOptions(source: Source.server))
        .timeout(wait);
    return jpegBytes(server.data()?['jpeg']) ??
        (throw MissingPhoto(key, '${_describe(first)}; ${_describe(server)}'));
  });

  /// Leaves the reason a photo failed on the account, where it can be read
  /// in the Firebase console.
  void _note(String field, String message) => _commit(
    _user.set({
      field: message,
      '${field}At': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  void _commit(Future<void> write, {void Function(Object error)? onError}) =>
      unawaited(
        write.catchError((Object error) {
          debugPrint('cloud save failed: $error');
          onError?.call(error);
        }),
      );
}

String _describe(DocumentSnapshot<Map<String, dynamic>> snapshot) =>
    describePhotoRecord(
      snapshot.data(),
      fromCache: snapshot.metadata.isFromCache,
    );

/// The photo's bytes, in whichever form the Firebase plugin hands them over:
/// on iPhone they arrive as a plain list of numbers. Anything that is not a
/// JPEG is turned away, so a bad download is never kept on the phone.
@visibleForTesting
Uint8List? jpegBytes(Object? value) => switch (_bytes(value)) {
  final bytes? when bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8 =>
    bytes,
  _ => null,
};

Uint8List? _bytes(Object? value) => switch (value) {
  Blob(:final bytes) => bytes,
  final Uint8List bytes => bytes,
  [final only] when only is! num => _bytes(only),
  final List<Object?> list => _byteList(list),
  final String text => _base64(text),
  _ => null,
};

/// A list of numbers from 0 to 255, as bytes.
Uint8List? _byteList(List<Object?> list) {
  final bytes = Uint8List(list.length);
  for (final (index, item) in list.indexed) {
    final byte = switch (item) {
      final int whole => whole,
      final double number
          when number.isFinite && number == number.truncateToDouble() =>
        number.toInt(),
      _ => -1,
    };
    if (byte < 0 || byte > 255) return null;
    bytes[index] = byte;
  }
  return bytes;
}

Uint8List? _base64(String text) {
  try {
    return base64Decode(text);
  } on FormatException {
    return null;
  }
}

/// A short account of what a photo request returned, for the error note.
@visibleForTesting
String describePhotoRecord(
  Map<String, dynamic>? data, {
  required bool fromCache,
}) {
  final source = fromCache ? 'cache' : 'server';
  if (data == null) return 'no record ($source)';
  final fields = [
    for (final MapEntry(:key, :value) in data.entries) '$key=${_shape(value)}',
  ];
  return 'record ($source) with ${fields.join(', ')}';
}

/// A value's type; for a list, also its length, what it holds and how it
/// starts.
String _shape(Object? value) => switch (value) {
  final List<Object?> list when list.isEmpty => '${list.runtimeType}(empty)',
  final List<Object?> list =>
    '${list.runtimeType}(${list.length} x '
        '${{for (final item in list.take(64)) item.runtimeType}.join('/')}, '
        'starts ${list.take(3).join(' ')})',
  _ => '${value.runtimeType}',
};
