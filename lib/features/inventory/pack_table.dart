import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

import '../../core/theme.dart';
import '../../data/pack.dart';
import '../../data/table_layout.dart';
import '../pack_viewer/pack_box.dart';
import '../pack_viewer/pack_face_view.dart';

class PackTable extends StatefulWidget {
  const PackTable({
    super.key,
    required this.packs,
    required this.onOpen,
    this.shuffles = 0,
    this.layout = const [],
    this.onLayout,
  });

  final List<Pack> packs;
  final ValueChanged<Pack> onOpen;
  final int shuffles;
  final List<PackSpot> layout;
  final ValueChanged<List<PackSpot>>? onLayout;

  @override
  State<PackTable> createState() => _PackTableState();
}

class _PackTableState extends State<PackTable>
    with SingleTickerProviderStateMixin {
  static const _navHeight = 112.0;

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  final _items = <_TableItem>[];
  Size _size = Size.zero;
  double _scale = 1;
  _TableItem? _held;

  late List<PackSpot> _spots = widget.layout;
  late List<PackSpot> _lastSaved = widget.layout;
  bool _unsaved = false;

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void didUpdateWidget(PackTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_size.isEmpty) return;
    _syncPacks();
    if (widget.shuffles != oldWidget.shuffles) _scatter(math.Random());
  }

  @override
  void dispose() {
    _ticker.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _layOut(Size size) {
    if (size == _size || size.isEmpty) return;
    final first = _size.isEmpty;
    final spots = [for (final item in _items) _spotOf(item)];
    _size = size;
    _scale = _scaleFor(widget.packs.length);
    if (first) {
      _dealOut();
      return;
    }
    for (final (i, item) in _items.indexed) {
      item
        ..target = null
        ..position = _placeOf(spots[i]);
    }
  }

  void _dealOut() {
    final byId = {for (final pack in widget.packs.reversed) pack.id: pack};
    for (final spot in _spots) {
      final pack = byId.remove(spot.id);
      if (pack != null) _items.add(_restored(pack, spot));
    }
    final remembered = _items.isNotEmpty;
    for (final pack in byId.values) {
      _items.add(remembered ? _newcomer(pack) : _TableItem(pack));
    }
    if (!remembered) _scatter(math.Random(7), jump: true);
  }

  PackSpot _spotOf(_TableItem item) {
    final b = _bounds;
    final place = item.target ?? item.position;
    double share(double value, double from, double length) =>
        length <= 0 ? 0.5 : (value - from) / length;
    return (
      id: item.pack.id,
      x: share(place.dx, b.left, b.width),
      y: share(place.dy, b.top, b.height),
      angle: item.targetAngle ?? item.angle,
    );
  }

  Offset _placeOf(PackSpot spot) {
    final b = _bounds;
    return _inside(
      Offset(b.left + b.width * spot.x, b.top + b.height * spot.y),
    );
  }

  _TableItem _restored(Pack pack, PackSpot spot) => _TableItem(pack)
    ..position = _placeOf(spot)
    ..angle = spot.angle;

  _TableItem _newcomer(Pack pack) {
    final random = math.Random();
    double near() => 0.5 + (random.nextDouble() - 0.5) * 0.3;
    return _restored(pack, (
      id: pack.id,
      x: near(),
      y: near(),
      angle: (random.nextDouble() - 0.5) * 0.5,
    ));
  }

  void _remember() {
    final onTable = {for (final item in _items) item.pack.id};
    final spots = [
      for (final spot in _spots)
        if (!onTable.contains(spot.id)) spot,
      for (final item in _items) _spotOf(item),
    ];
    _spots = spots;
    if (listEquals(spots, _lastSaved)) return;
    _lastSaved = spots;
    widget.onLayout?.call(spots);
  }

  double _scaleFor(int count) {
    const king = PackSize.kingSize;
    final room = _size.width * math.max(120, _size.height - _navHeight);
    final perPack = room * 1.1 / math.max(1, count);
    return math
        .sqrt(perPack / (king.widthMm * king.heightMm))
        .clamp(0.7, _size.width * 0.5 / king.widthMm)
        .clamp(0.7, 2.6);
  }

  Rect get _bounds {
    final w = PackSize.kingSize.widthMm * _scale;
    final h = PackSize.kingSize.heightMm * _scale;
    final left = w * 0.46, top = h * 0.54;
    return Rect.fromLTRB(
      left,
      top,
      math.max(left, _size.width - left),
      math.max(top, _size.height - _navHeight - h * 0.46),
    );
  }

  Offset _inside(Offset p) {
    final b = _bounds;
    return Offset(p.dx.clamp(b.left, b.right), p.dy.clamp(b.top, b.bottom));
  }

  void _syncPacks() {
    final byId = {for (final pack in widget.packs.reversed) pack.id: pack};
    final saved = {for (final spot in _spots) spot.id: spot};
    _items.removeWhere((item) {
      final pack = byId.remove(item.pack.id);
      if (pack == null) {
        _spots = [
          for (final spot in _spots)
            if (spot.id != item.pack.id) spot,
        ];
        if (_held == item) _held = null;
        item.dispose();
        return true;
      }
      item.pack = pack;
      return false;
    });
    _scale = _scaleFor(widget.packs.length);
    for (final pack in byId.values) {
      final spot = saved[pack.id];
      _items.add(spot == null ? _newcomer(pack) : _restored(pack, spot));
    }
    for (final item in _items) {
      final inside = _inside(item.target ?? item.position);
      if (inside != item.position) item.target = inside;
    }
    _wake();
  }

  void _scatter(math.Random random, {bool jump = false}) {
    if (_items.isEmpty) return;
    final b = _bounds;
    final count = _items.length;
    final ratio = math.max(0.2, b.width / math.max(1, b.height));
    final columns = math.max(1, math.sqrt(count * ratio * 1.6).round());
    final rows = (count / columns).ceil();
    final cells = [for (var i = 0; i < count; i++) i]..shuffle(random);
    double jitter() => (random.nextDouble() - 0.5) * 0.7;

    for (final (i, item) in _items.indexed) {
      final row = cells[i] ~/ columns;
      final inRow = row == rows - 1 ? count - columns * row : columns;
      final column = cells[i] % columns;
      final spot = count == 1
          ? b.center
          : Offset(
              b.left + b.width * ((column + 0.5 + jitter()) / inRow),
              b.top + b.height * ((row + 0.5 + jitter()) / rows),
            );
      final angle = (random.nextDouble() - 0.5) * (count == 1 ? 0.4 : 1.1);
      if (jump || _still) {
        item
          ..target = null
          ..position = _inside(spot)
          ..angle = angle;
      } else {
        item
          ..target = _inside(spot)
          ..targetAngle = angle;
      }
      item
        ..velocity = Offset.zero
        ..spin = 0;
    }
    if (!jump) {
      setState(() => _items.shuffle(random));
      for (final item in _items) {
        item.changed();
      }
      _wake();
    }
  }

  void _wake() {
    _unsaved = true;
    if (_ticker.isActive) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final dt = math.min(0.05, (elapsed - _lastTick).inMicroseconds / 1e6);
    _lastTick = elapsed;
    var moving = false;
    for (final item in _items) {
      if (item.step(dt, held: item == _held, bounds: _bounds, still: _still)) {
        moving = true;
      }
    }
    if (!moving) _ticker.stop();
    if (_held == null && (_unsaved || !moving)) {
      _unsaved = false;
      _remember();
    }
  }

  _TableItem? _itemAt(Offset point) {
    for (final item in _items.reversed) {
      if (item.covers(point - _size.center(Offset.zero), _size, _scale)) {
        return item;
      }
    }
    return null;
  }

  void _pickUp(DragStartDetails details) {
    final item = _itemAt(details.localPosition);
    if (item == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _held = item
        ..target = null
        ..targetAngle = null
        ..velocity = Offset.zero
        ..spin = 0;
      _items
        ..remove(item)
        ..add(item);
    });
    _wake();
  }

  void _drag(DragUpdateDetails details) {
    final item = _held;
    if (item == null) return;
    final arm = details.localPosition - item.position;
    final reach = PackSize.kingSize.heightMm * _scale;
    final d = details.delta;
    item
      ..position += d
      ..angle +=
          (arm.dx * d.dy - arm.dy * d.dx) /
          (arm.distanceSquared + reach * reach * 0.25)
      ..changed();
  }

  void _letGo([DragEndDetails? details]) {
    final item = _held;
    if (item == null) return;
    _held = null;
    final velocity = details?.velocity.pixelsPerSecond ?? Offset.zero;
    item.velocity = _still
        ? Offset.zero
        : velocity * math.min(1, 900 / math.max(1, velocity.distance)) * 0.6;
    if (_inside(item.position) != item.position) {
      item
        ..target = _inside(item.position)
        ..velocity = Offset.zero;
    }
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        _layOut(box.biggest);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: (details) {
            final item = _itemAt(details.localPosition);
            if (item != null) widget.onOpen(item.pack);
          },
          onPanStart: _pickUp,
          onPanUpdate: _drag,
          onPanEnd: _letGo,
          onPanCancel: _letGo,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              for (final item in _items)
                _TablePack(
                  key: ValueKey(item.pack.id),
                  item: item,
                  table: _size,
                  scale: _scale,
                  onOpen: () => widget.onOpen(item.pack),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TableItem extends ChangeNotifier {
  _TableItem(this.pack);

  static const perspective = 0.0011;
  static const _liftHeight = 60.0;

  Pack pack;
  Offset position = Offset.zero;
  double angle = 0;
  double lift = 0;

  Offset? target;
  double? targetAngle;
  Offset velocity = Offset.zero;
  double spin = 0;

  void changed() => notifyListeners();

  bool step(
    double dt, {
    required bool held,
    required Rect bounds,
    required bool still,
  }) {
    final wantedLift = held ? 1.0 : 0.0;
    final goal = target, goalAngle = targetAngle;
    final resting =
        goal == null &&
        goalAngle == null &&
        velocity == Offset.zero &&
        lift == wantedLift;
    if (resting) return false;

    final ease = still ? 1.0 : 1 - math.exp(-9 * dt);
    lift += (wantedLift - lift) * (still ? 1 : 1 - math.exp(-16 * dt));
    if ((lift - wantedLift).abs() < 0.01) lift = wantedLift;

    if (goal != null) {
      position += (goal - position) * ease;
      if ((goal - position).distance < 0.3) {
        position = goal;
        target = null;
      }
    } else if (!held && velocity != Offset.zero) {
      position += velocity * dt;
      velocity *= math.exp(-6 * dt);
      var (x, y) = (position.dx, position.dy);
      if (x < bounds.left || x > bounds.right) {
        x = x.clamp(bounds.left, bounds.right);
        velocity = Offset(-velocity.dx * 0.3, velocity.dy);
      }
      if (y < bounds.top || y > bounds.bottom) {
        y = y.clamp(bounds.top, bounds.bottom);
        velocity = Offset(velocity.dx, -velocity.dy * 0.3);
      }
      position = Offset(x, y);
      if (velocity.distance < 4) velocity = Offset.zero;
    }
    if (goalAngle != null) {
      angle += (goalAngle - angle) * ease;
      if ((goalAngle - angle).abs() < 0.002) {
        angle = goalAngle;
        targetAngle = null;
      }
    }
    changed();
    return true;
  }

  Matrix4 transform(Size table, double scale) {
    final center = position - table.center(Offset.zero);
    final height = lift * _liftHeight + pack.size.depthMm * scale / 2;
    return (Matrix4.identity()..setEntry(3, 2, perspective)).multiplied(
      Matrix4.translationValues(center.dx, center.dy, -height)..rotateZ(angle),
    );
  }

  bool covers(Offset point, Size table, double scale) {
    final size = pack.size;
    final front = transform(
      table,
      scale,
    ).multiplied(Matrix4.translationValues(0, 0, -size.depthMm * scale / 2));
    final quad = projectedCorners(
      front,
      Size(size.widthMm * scale, size.heightMm * scale),
    );
    for (var i = 0; i < 4; i++) {
      final edge = quad[(i + 1) % 4] - quad[i];
      final to = point - quad[i];
      if (edge.dx * to.dy - edge.dy * to.dx < 0) return false;
    }
    return true;
  }
}

class _TablePack extends StatelessWidget {
  const _TablePack({
    super.key,
    required this.item,
    required this.table,
    required this.scale,
    required this.onOpen,
  });

  final _TableItem item;
  final Size table;
  final double scale;
  final VoidCallback onOpen;

  static final _outward = vm.Vector3(0, 0, -1);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: item.pack.brand,
      onTap: onOpen,
      child: ListenableBuilder(
        listenable: item,
        builder: (context, _) {
          final size = item.pack.size;
          final model = item.transform(table, scale);
          final center = item.position - table.center(Offset.zero);
          final lift = item.lift;
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: center + Offset(5 + 12 * lift, 8 + 20 * lift),
                child: Transform.rotate(
                  angle: item.angle,
                  child: Container(
                    width: size.widthMm * scale,
                    height: size.heightMm * scale,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF000000).withValues(alpha: 0.3),
                          blurRadius: 13 + 22 * lift,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              for (final (face, faceSize, local) in packSides(size, scale))
                if (face != PackFace.back)
                  ?_side(
                    face,
                    faceSize,
                    model.multiplied(local),
                    context.colors.packEdge,
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget? _side(PackFace face, Size size, Matrix4 transform, Color edge) {
    final quad = projectedCorners(transform, size);
    var area = 0.0;
    for (var i = 0; i < 4; i++) {
      final a = quad[i], b = quad[(i + 1) % 4];
      area += a.dx * b.dy - b.dx * a.dy;
    }
    if (area <= 1) return null;

    final normal = transform.rotated3(_outward);
    final shade = face == PackFace.front
        ? 0.0
        : (0.26 + 0.14 * (normal.x + normal.y)).clamp(0.08, 0.5);
    return Transform(
      alignment: Alignment.center,
      transform: transform,
      child: SizedBox(
        width: size.width + 1,
        height: size.height + 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PackFaceView(pack: item.pack, face: face),
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF000000).withValues(alpha: shade),
                border: Border.all(color: edge),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
