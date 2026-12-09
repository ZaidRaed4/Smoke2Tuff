import 'dart:async';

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
    _commit(_faces(packId).doc(face.name).set({'jpeg': Blob(jpeg)}));
    return key;
  }

  @override
  ImageProvider face(String key) => FaceImage(key, this, () => _load(key));

  Future<Uint8List> _load(String key) async {
    try {
      return await loadFace(
        key,
        fresh: _fresh,
        files: _files,
        download: () => _download(key),
      );
    } on Object catch (error) {
      _commit(
        _user.set({
          'photoError': '$key: $error',
          'photoErrorAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      );
      rethrow;
    }
  }

  Future<Uint8List?> _download(String key) async {
    final [packId, face] = key.split('/');
    final snapshot = await _faces(
      packId,
    ).doc(face).get().timeout(const Duration(seconds: 20));
    final blob = snapshot.data()?['jpeg'];
    return blob is Blob ? blob.bytes : null;
  }

  void _commit(Future<void> write) => unawaited(
    write.catchError((Object error) => debugPrint('cloud save failed: $error')),
  );
}
