import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account.dart';

typedef PackSpot = ({String id, double x, double y, double angle});

abstract class TableLayoutStore {
  Future<List<PackSpot>> load();

  Future<void> save(List<PackSpot> spots);
}

class MemoryTableLayoutStore implements TableLayoutStore {
  MemoryTableLayoutStore([this.spots = const []]);

  List<PackSpot> spots;

  @override
  Future<List<PackSpot>> load() async => spots;

  @override
  Future<void> save(List<PackSpot> spots) async => this.spots = spots;
}

class PhoneTableLayoutStore implements TableLayoutStore {
  const PhoneTableLayoutStore(this.uid);

  final String uid;

  String get _key => 'table/$uid';

  @override
  Future<List<PackSpot>> load() async {
    try {
      final saved = await SharedPreferencesAsync().getString(_key);
      return saved == null ? const [] : decodeSpots(saved);
    } on Object catch (error) {
      debugPrint('table layout unreadable: $error');
      return const [];
    }
  }

  @override
  Future<void> save(List<PackSpot> spots) async {
    try {
      await SharedPreferencesAsync().setString(_key, encodeSpots(spots));
    } on Object catch (error) {
      debugPrint('table layout not saved: $error');
    }
  }
}

String encodeSpots(List<PackSpot> spots) {
  double short(double value) => double.parse(value.toStringAsFixed(4));
  return jsonEncode([
    for (final spot in spots)
      [spot.id, short(spot.x), short(spot.y), short(spot.angle)],
  ]);
}

List<PackSpot> decodeSpots(String saved) => [
  for (final entry in jsonDecode(saved) as List)
    if (entry case [final String id, final num x, final num y, final num angle])
      (id: id, x: x.toDouble(), y: y.toDouble(), angle: angle.toDouble()),
];

final tableLayoutStoreProvider = Provider<TableLayoutStore>((ref) {
  final uid = ref.watch(currentUserProvider.select((user) => user.value?.uid));
  return uid == null ? MemoryTableLayoutStore() : PhoneTableLayoutStore(uid);
});

class TableLayoutNotifier extends AsyncNotifier<List<PackSpot>> {
  @override
  Future<List<PackSpot>> build() => ref.watch(tableLayoutStoreProvider).load();

  Future<void> save(List<PackSpot> spots) {
    state = AsyncData(spots);
    return ref.read(tableLayoutStoreProvider).save(spots);
  }
}

final tableLayoutProvider =
    AsyncNotifierProvider<TableLayoutNotifier, List<PackSpot>>(
      TableLayoutNotifier.new,
    );
