import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pack.dart';
import 'storage/pack_storage.dart';

class CollectionNotifier extends Notifier<List<Pack>> {
  PackStorage get _storage => ref.read(packStorageProvider);

  @override
  List<Pack> build() {
    final subscription = ref
        .watch(packStorageProvider)
        .watchPacks()
        .listen((packs) => state = _newestFirst(packs));
    ref.onDispose(subscription.cancel);
    return const [];
  }

  static List<Pack> _newestFirst(List<Pack> packs) =>
      [...packs]..sort((a, b) => b.addedAt.compareTo(a.addedAt));

  Future<void> add(Pack pack) async {
    state = _newestFirst([
      pack,
      for (final p in state)
        if (p.id != pack.id) p,
    ]);
    await _storage.savePack(pack);
  }

  Future<void> remove(Pack pack) async {
    state = [
      for (final p in state)
        if (p.id != pack.id) p,
    ];
    await _storage.deletePack(pack.id);
  }
}

final collectionProvider = NotifierProvider<CollectionNotifier, List<Pack>>(
  CollectionNotifier.new,
);

enum PackSort {
  newest('newest first'),
  brand('brand'),
  country('country'),
  year('year');

  const PackSort(this.label);
  final String label;
}

class PackSortNotifier extends Notifier<PackSort> {
  @override
  PackSort build() => PackSort.newest;

  void select(PackSort sort) => state = sort;
}

final packSortProvider = NotifierProvider<PackSortNotifier, PackSort>(
  PackSortNotifier.new,
);

final sortedPacksProvider = Provider<List<Pack>>((ref) {
  final packs = [...ref.watch(collectionProvider)];
  int byBrand(Pack a, Pack b) =>
      a.brand.toLowerCase().compareTo(b.brand.toLowerCase());
  switch (ref.watch(packSortProvider)) {
    case PackSort.newest:
      packs.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    case PackSort.brand:
      packs.sort(byBrand);
    case PackSort.country:
      packs.sort((a, b) {
        final c = (a.country ?? '~').compareTo(b.country ?? '~');
        return c != 0 ? c : byBrand(a, b);
      });
    case PackSort.year:
      packs.sort((a, b) => (b.year ?? 0).compareTo(a.year ?? 0));
  }
  return packs;
});
