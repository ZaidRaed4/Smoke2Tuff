import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account.dart';
import '../pack.dart';
import 'firestore_pack_storage.dart';

abstract class PackStorage {
  Stream<List<Pack>> watchPacks();

  Future<void> savePack(Pack pack);

  Future<void> deletePack(String packId);

  Future<String> writeFace(String packId, PackFace face, Uint8List jpeg);

  ImageProvider face(String key);
}

final packStorageProvider = Provider<PackStorage>((ref) {
  final uid = ref.watch(currentUserProvider.select((user) => user.value?.uid));
  return uid == null ? MemoryPackStorage() : FirestorePackStorage.forUser(uid);
});

class MemoryPackStorage implements PackStorage {
  MemoryPackStorage([List<Pack> packs = const []])
    : _packs = {for (final pack in packs) pack.id: pack};

  final Map<String, Pack> _packs;
  final _images = <String, Uint8List>{};
  final _changes = StreamController<List<Pack>>.broadcast();

  List<Pack> get packs => [..._packs.values];

  @override
  Stream<List<Pack>> watchPacks() async* {
    yield packs;
    yield* _changes.stream;
  }

  @override
  Future<void> savePack(Pack pack) async {
    _packs[pack.id] = pack;
    _changes.add(packs);
  }

  @override
  Future<void> deletePack(String packId) async {
    _images.removeWhere((key, _) => key.startsWith('$packId/'));
    if (_packs.remove(packId) != null) _changes.add(packs);
  }

  @override
  Future<String> writeFace(String packId, PackFace face, Uint8List jpeg) async {
    final key = '$packId/${face.name}';
    _images[key] = jpeg;
    await FaceImage(key, this, () async => jpeg).evict();
    return key;
  }

  @override
  ImageProvider face(String key) =>
      FaceImage(key, this, () async => _images[key]!);
}

@immutable
class FaceImage extends ImageProvider<FaceImage> {
  const FaceImage(this.key, this.owner, this.bytes);

  final String key;
  final Object owner;
  final Future<Uint8List> Function() bytes;

  @override
  Future<FaceImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(FaceImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _decode(key, decode),
        scale: 1,
        debugLabel: key.key,
      );

  Future<ui.Codec> _decode(FaceImage key, ImageDecoderCallback decode) async {
    try {
      return await decode(
        await ui.ImmutableBuffer.fromUint8List(await bytes()),
      );
    } on Object {
      // Flutter's image cache would otherwise keep the failure, leaving the
      // photo blank until the app is closed. Clearing it, as network images
      // do, lets the next time the photo is shown try again.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is FaceImage && other.key == key && identical(other.owner, owner);

  @override
  int get hashCode => Object.hash(key, identityHashCode(owner));
}
