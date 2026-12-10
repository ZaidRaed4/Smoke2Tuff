import 'pack.dart';

typedef MonthCount = ({int year, int month, int count});

class ShelfStats {
  const ShelfStats({
    required this.total,
    required this.thisMonth,
    required this.bestMonth,
    required this.since,
    required this.brands,
  });

  factory ShelfStats.of(List<Pack> packs, DateTime now) {
    final months = <(int, int), int>{};
    final names = <String, String>{};
    final counts = <String, int>{};
    DateTime? since;
    for (final pack in packs) {
      final added = pack.addedAt;
      final month = (added.year, added.month);
      months[month] = (months[month] ?? 0) + 1;
      if (since == null || added.isBefore(since)) since = added;
      final brand = pack.brand.trim();
      final key = brand.toLowerCase();
      names.putIfAbsent(key, () => brand);
      counts[key] = (counts[key] ?? 0) + 1;
    }

    MonthCount? best;
    for (final MapEntry(key: (year, month), value: count) in months.entries) {
      final later =
          best != null &&
          (year > best.year || (year == best.year && month > best.month));
      if (best == null ||
          count > best.count ||
          (count == best.count && later)) {
        best = (year: year, month: month, count: count);
      }
    }

    final keys = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    return ShelfStats(
      total: packs.length,
      thisMonth: months[(now.year, now.month)] ?? 0,
      bestMonth: best,
      since: since,
      brands: [
        for (final key in keys) (brand: names[key]!, count: counts[key]!),
      ],
    );
  }

  final int total;
  final int thisMonth;
  final MonthCount? bestMonth;
  final DateTime? since;
  final List<({String brand, int count})> brands;
}
