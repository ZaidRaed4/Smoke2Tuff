import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../pack.dart';
import 'pack_storage_open_memory.dart'
    if (dart.library.io) 'pack_storage_io.dart'
    as platform;

abstract class PackStorage {
  List<Pack> get initialPacks;

  Future<void> savePacks(List<Pack> packs);

  Future<String> writeFace(String packId, PackFace face, Uint8List jpeg);

  Future<void> deletePack(String packId);

  ImageProvider face(String key);
}

Future<PackStorage> openPackStorage() => platform.openPlatformStorage();

final packStorageProvider = Provider<PackStorage>((ref) => MemoryPackStorage());

class MemoryPackStorage implements PackStorage {
  MemoryPackStorage([List<Pack> packs = const []]) : _packs = [...packs];

  List<Pack> _packs;
  final _images = <String, Uint8List>{};

  @override
  List<Pack> get initialPacks => _packs;

  @override
  Future<void> savePacks(List<Pack> packs) async => _packs = [...packs];

  @override
  Future<String> writeFace(String packId, PackFace face, Uint8List jpeg) async {
    final key = 'packs/$packId/${face.name}.jpg';
    _images[key] = jpeg;
    return key;
  }

  @override
  Future<void> deletePack(String packId) async =>
      _images.removeWhere((key, _) => key.startsWith('packs/$packId/'));

  @override
  ImageProvider face(String key) => MemoryImage(_images[key]!);
}
