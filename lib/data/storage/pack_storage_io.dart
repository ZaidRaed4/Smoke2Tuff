import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import '../pack.dart';
import 'pack_storage.dart';

Future<PackStorage> openPlatformStorage() async {
  final docs = await getApplicationDocumentsDirectory();
  final root = Directory('${docs.path}/smoke2tuff');
  await root.create(recursive: true);

  final index = File('${root.path}/packs.json');
  var packs = <Pack>[];
  if (await index.exists()) {
    try {
      final list = jsonDecode(await index.readAsString()) as List;
      packs = [
        for (final item in list) Pack.fromJson(item as Map<String, Object?>),
      ];
    } catch (error) {
      debugPrint('packs.json unreadable, moved aside: $error');
      await index.rename('${index.path}.broken');
    }
  }
  return _FilePackStorage(root, packs);
}

class _FilePackStorage implements PackStorage {
  _FilePackStorage(this._root, this.initialPacks);

  final Directory _root;

  @override
  final List<Pack> initialPacks;

  @override
  Future<void> savePacks(List<Pack> packs) async {
    final temp = File('${_root.path}/packs.json.tmp');
    await temp.writeAsString(
      jsonEncode([for (final pack in packs) pack.toJson()]),
      flush: true,
    );
    await temp.rename('${_root.path}/packs.json');
  }

  @override
  Future<String> writeFace(String packId, PackFace face, Uint8List jpeg) async {
    final key = 'packs/$packId/${face.name}.jpg';
    final file = File('${_root.path}/$key');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(jpeg, flush: true);
    await FileImage(file).evict();
    return key;
  }

  @override
  Future<void> deletePack(String packId) async {
    final dir = Directory('${_root.path}/packs/$packId');
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  @override
  ImageProvider face(String key) => FileImage(File('${_root.path}/$key'));
}
