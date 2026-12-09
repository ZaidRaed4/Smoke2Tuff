import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../pack.dart';
import 'pack_storage.dart';

class FirestorePackStorage implements PackStorage {
  FirestorePackStorage(this._user);

  factory FirestorePackStorage.forUser(String uid) => FirestorePackStorage(
    FirebaseFirestore.instance.collection('users').doc(uid),
  );

  final DocumentReference<Map<String, dynamic>> _user;
  final _bytes = <String, Uint8List>{};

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
    _bytes.removeWhere((key, _) => key.startsWith('$packId/'));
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
    _bytes[key] = jpeg;
    await FaceImage(key, this, () async => jpeg).evict();
    _commit(_faces(packId).doc(face.name).set({'jpeg': Blob(jpeg)}));
    return key;
  }

  @override
  ImageProvider face(String key) => FaceImage(key, this, () => _load(key));

  Future<Uint8List> _load(String key) async {
    final cached = _bytes[key];
    if (cached != null) return cached;
    final [packId, face] = key.split('/');
    final doc = _faces(packId).doc(face);
    DocumentSnapshot<Map<String, dynamic>>? snapshot;
    try {
      snapshot = await doc.get(const GetOptions(source: Source.cache));
    } on FirebaseException {
      snapshot = null;
    }
    if (snapshot == null || !snapshot.exists) snapshot = await doc.get();
    final blob = snapshot.data()?['jpeg'];
    if (blob is! Blob) throw StateError('photo $key is missing');
    return _bytes[key] = blob.bytes;
  }

  void _commit(Future<void> write) => unawaited(
    write.catchError((Object error) => debugPrint('cloud save failed: $error')),
  );
}
