import 'dart:math' as math;
import 'dart:ui';

import 'models.dart';

/// What occupies a city block.
enum BlockKind { buildings, park, lot, plaza }

class BlockInfo {
  BlockInfo(this.rect, this.kind, this.tint);
  final Rect rect;
  final BlockKind kind;
  final Color tint;
}

enum PropKind { car, tree, planter, crate, fountain, bench, lamp }

class Prop {
  Prop({
    required this.rect,
    required this.kind,
    required this.color,
    this.rot = 0,
    this.solid = true,
  });

  final Rect rect;
  final PropKind kind;
  final Color color;
  final double rot;
  final bool solid;
}

class Building {
  Building({
    required this.rect,
    required this.base,
    required this.roof,
    required this.windows,
    required this.units,
    required this.style,
    required this.litSeed,
  });

  final Rect rect;
  final Color base;
  final Color roof;
  final List<Rect> windows;
  final List<Rect> units;
  final int style;
  final double litSeed;
}

/// The generated city: blocks, buildings, street props and the collision index.
class CityWorld {
  CityWorld._({
    required this.blocks,
    required this.buildings,
    required this.props,
    required this.spawn,
  }) {
    _index();
  }

  static const int grid = 12;
  static const double cell = 340;
  static const double roadW = 112;
  static const double size = grid * cell;
  static const double _bucket = 170;

  final List<BlockInfo> blocks;
  final List<Building> buildings;
  final List<Prop> props;
  final Offset spawn;

  final List<Rect> _solids = <Rect>[];
  final Map<int, List<Rect>> _solidIndex = <int, List<Rect>>{};
  final Map<int, List<Building>> _buildingIndex = <int, List<Building>>{};

  static const List<Color> _facades = <Color>[
    Color(0xFF7A6552),
    Color(0xFF6B6E7C),
    Color(0xFF8A7A5E),
    Color(0xFF5E6E66),
    Color(0xFF8C6E58),
    Color(0xFF6A5F70),
    Color(0xFF7C6146),
    Color(0xFF586575),
    Color(0xFF75604F),
    Color(0xFF666F73),
    Color(0xFF8B7C63),
    Color(0xFF5B6469),
  ];

  static const List<Color> _carColors = <Color>[
    Color(0xFF9C4038),
    Color(0xFF34517E),
    Color(0xFF3F6B4A),
    Color(0xFF8F7C3A),
    Color(0xFF6E7280),
    Color(0xFF7A3F6B),
    Color(0xFF9DA2AA),
    Color(0xFF2F5F63),
  ];

  static CityWorld generate({int seed = 7}) {
    final rnd = math.Random(seed);
    final blocks = <BlockInfo>[];
    final buildings = <Building>[];
    final props = <Prop>[];

    for (var i = 0; i < grid; i++) {
      for (var j = 0; j < grid; j++) {
        final inner = Rect.fromLTWH(
          i * cell + roadW / 2,
          j * cell + roadW / 2,
          cell - roadW,
          cell - roadW,
        );
        final roll = rnd.nextDouble();
        // Centre block stays open so the player always spawns in a plaza.
        final isCentre = (i - grid ~/ 2).abs() <= 1 && (j - grid ~/ 2).abs() <= 1;
        final kind = isCentre
            ? (roll < 0.5 ? BlockKind.plaza : BlockKind.buildings)
            : roll < 0.60
            ? BlockKind.buildings
            : roll < 0.75
            ? BlockKind.park
            : roll < 0.88
            ? BlockKind.lot
            : BlockKind.plaza;
        final tint = kind == BlockKind.park
            ? Color.lerp(const Color(0xFF3E5B3A), const Color(0xFF4E6B41), rnd.nextDouble())!
            : const Color(0x00000000);
        blocks.add(BlockInfo(inner, kind, tint));

        switch (kind) {
          case BlockKind.buildings:
            _buildBlock(rnd, inner, buildings);
          case BlockKind.park:
            _parkBlock(rnd, inner, props);
          case BlockKind.lot:
            _lotBlock(rnd, inner, props);
          case BlockKind.plaza:
            _plazaBlock(rnd, inner, props);
        }
      }
    }

    // Parked cars along the avenues.
    for (var k = 1; k < grid; k++) {
      for (var t = 0; t < 4; t++) {
        if (rnd.nextDouble() < 0.45) {
          final lane = rnd.nextBool() ? -30.0 : 30.0;
          final y = rand2(rnd, 90, size - 120);
          props.add(
            Prop(
              rect: Rect.fromLTWH(k * cell + lane - 12, y, 24, 48),
              kind: PropKind.car,
              color: _carColors[randInt(rnd, 0, _carColors.length - 1)],
              rot: rnd.nextBool() ? 0 : math.pi,
            ),
          );
        }
        if (rnd.nextDouble() < 0.45) {
          final lane = rnd.nextBool() ? -30.0 : 30.0;
          final x = rand2(rnd, 90, size - 120);
          props.add(
            Prop(
              rect: Rect.fromLTWH(x, k * cell + lane - 12, 48, 24),
              kind: PropKind.car,
              color: _carColors[randInt(rnd, 0, _carColors.length - 1)],
              rot: math.pi / 2,
            ),
          );
        }
      }
    }

    final spawnPoint = Offset(size / 2, size / 2);
    // Keep the spawn plaza clear.
    buildings.removeWhere((b) => (b.rect.center - spawnPoint).distance < 190);
    props.removeWhere((p) => (p.rect.center - spawnPoint).distance < 150);

    return CityWorld._(
      blocks: blocks,
      buildings: buildings,
      props: props,
      spawn: spawnPoint,
    );
  }

  static void _buildBlock(math.Random rnd, Rect inner, List<Building> out) {
    final pad = 6.0;
    final r = inner.deflate(pad);
    final style = rnd.nextDouble();
    final baseA = _facades[randInt(rnd, 0, _facades.length - 1)];
    final baseB = _facades[randInt(rnd, 0, _facades.length - 1)];

    void add(Rect rect, Color color) {
      if (rect.width < 26 || rect.height < 26) return;
      out.add(_makeBuilding(rnd, rect, color));
    }

    if (style < 0.30) {
      // Two buildings stacked, alley between.
      final h1 = r.height * rand2(rnd, 0.38, 0.54);
      add(Rect.fromLTWH(r.left, r.top, r.width, h1 - 10), baseA);
      add(
        Rect.fromLTWH(r.left + rand2(rnd, 0, 14), r.top + h1 + 12, r.width - rand2(rnd, 0, 20), r.height - h1 - 22),
        baseB,
      );
    } else if (style < 0.60) {
      final w1 = r.width * rand2(rnd, 0.38, 0.56);
      add(Rect.fromLTWH(r.left, r.top, w1 - 10, r.height), baseA);
      add(
        Rect.fromLTWH(r.left + w1 + 12, r.top + rand2(rnd, 0, 14), r.width - w1 - 22, r.height - rand2(rnd, 0, 18)),
        baseB,
      );
    } else if (style < 0.82) {
      // Quad: four small buildings around a courtyard.
      final w1 = r.width * 0.46;
      final h1 = r.height * 0.46;
      add(Rect.fromLTWH(r.left, r.top, w1 - 8, h1 - 8), baseA);
      add(Rect.fromLTWH(r.left + w1 + 8, r.top, r.width - w1 - 8, h1 - 8), baseB);
      add(Rect.fromLTWH(r.left, r.top + h1 + 8, w1 - 8, r.height - h1 - 8), baseB);
      add(Rect.fromLTWH(r.left + w1 + 8, r.top + h1 + 8, r.width - w1 - 8, r.height - h1 - 8), baseA);
    } else {
      add(r, baseA);
      if (rnd.nextBool()) {
        add(
          Rect.fromLTWH(r.left + r.width * 0.6, r.top + r.height * 0.6, r.width * 0.34, r.height * 0.34),
          baseB,
        );
      }
    }
  }

  static Building _makeBuilding(math.Random rnd, Rect rect, Color base) {
    final style = randInt(rnd, 0, 2);
    final roof = Color.lerp(base, const Color(0xFF2A2A2E), 0.20)!;
    final windows = <Rect>[];
    final units = <Rect>[];

    // Facade window grid along the long edges.
    const winW = 9.0;
    const winH = 7.0;
    final cols = ((rect.width - 16) / 17).floor();
    final rows = ((rect.height - 16) / 15).floor();
    if (cols > 0 && rows > 0 && rect.width > 34 && rect.height > 34) {
      final stepX = (rect.width - 14) / cols;
      final stepY = (rect.height - 14) / rows;
      for (var c = 0; c < cols; c++) {
        for (var r = 0; r < rows; r++) {
          if (rnd.nextDouble() < 0.18) continue;
          windows.add(
            Rect.fromLTWH(
              rect.left + 7 + c * stepX + (stepX - winW) / 2,
              rect.top + 7 + r * stepY + (stepY - winH) / 2,
              winW,
              winH,
            ),
          );
        }
      }
    }
    final unitCount = randInt(rnd, 1, 3);
    for (var u = 0; u < unitCount; u++) {
      final s = rand2(rnd, 12, 22);
      if (rect.width < s + 20 || rect.height < s + 20) continue;
      units.add(
        Rect.fromLTWH(
          rand2(rnd, rect.left + 8, rect.right - s - 8),
          rand2(rnd, rect.top + 8, rect.bottom - s - 8),
          s,
          s,
        ),
      );
    }

    return Building(
      rect: rect,
      base: base,
      roof: roof,
      windows: windows,
      units: units,
      style: style,
      litSeed: rnd.nextDouble(),
    );
  }

  static void _parkBlock(math.Random rnd, Rect inner, List<Prop> out) {
    final r = inner.deflate(4);
    out.add(
      Prop(
        rect: Rect.fromLTWH(r.left + r.width * 0.42, r.top + r.height * 0.42, 26, 26),
        kind: PropKind.fountain,
        color: const Color(0xFF4E6B7A),
        solid: true,
      ),
    );
    final trees = randInt(rnd, 5, 8);
    for (var i = 0; i < trees; i++) {
      final s = rand2(rnd, 20, 28);
      out.add(
        Prop(
          rect: Rect.fromLTWH(
            rand2(rnd, r.left + 14, r.right - s - 14),
            rand2(rnd, r.top + 14, r.bottom - s - 14),
            s,
            s,
          ),
          kind: PropKind.tree,
          color: Color.lerp(const Color(0xFF2F5233), const Color(0xFF46703F), rnd.nextDouble())!,
        ),
      );
    }
    for (var i = 0; i < 2; i++) {
      out.add(
        Prop(
          rect: Rect.fromLTWH(
            rand2(rnd, r.left + 20, r.right - 60),
            rand2(rnd, r.top + 20, r.bottom - 30),
            40,
            12,
          ),
          kind: PropKind.bench,
          color: const Color(0xFF7A5A3C),
          solid: false,
        ),
      );
    }
  }

  static void _lotBlock(math.Random rnd, Rect inner, List<Prop> out) {
    final r = inner.deflate(10);
    for (var i = 0; i < 3; i++) {
      final y = r.top + 16 + i * (r.height - 30) / 3;
      for (var c = 0; c < 3; c++) {
        if (rnd.nextDouble() < 0.42) continue;
        final x = r.left + 14 + c * (r.width - 34) / 3;
        out.add(
          Prop(
            rect: Rect.fromLTWH(x, y, 24, 46),
            kind: PropKind.car,
            color: _carColors[randInt(rnd, 0, _carColors.length - 1)],
            rot: rnd.nextDouble() < 0.5 ? 0 : math.pi,
          ),
        );
      }
    }
    for (var i = 0; i < 2; i++) {
      out.add(
        Prop(
          rect: Rect.fromLTWH(rand2(rnd, r.left + 10, r.right - 30), rand2(rnd, r.top + 10, r.bottom - 30), 20, 20),
          kind: PropKind.crate,
          color: const Color(0xFF7A6440),
        ),
      );
    }
  }

  static void _plazaBlock(math.Random rnd, Rect inner, List<Prop> out) {
    final r = inner.deflate(8);
    final cx = r.center.dx;
    final cy = r.center.dy;
    out.add(
      Prop(
        rect: Rect.fromLTWH(cx - 34, cy - 34, 68, 68),
        kind: PropKind.fountain,
        color: const Color(0xFF4C6E80),
      ),
    );
    for (var i = 0; i < 4; i++) {
      final ang = i * math.pi / 2 + math.pi / 4;
      out.add(
        Prop(
          rect: Rect.fromLTWH(cx + math.cos(ang) * 78 - 11, cy + math.sin(ang) * 78 - 11, 22, 22),
          kind: PropKind.planter,
          color: const Color(0xFF55674A),
        ),
      );
    }
    for (var i = 0; i < 3; i++) {
      out.add(
        Prop(
          rect: Rect.fromLTWH(rand2(rnd, r.left + 6, r.right - 20), rand2(rnd, r.top + 6, r.bottom - 20), 14, 14),
          kind: PropKind.crate,
          color: const Color(0xFF6E6250),
        ),
      );
    }
  }

  void _index() {
    _solids.clear();
    _solidIndex.clear();
    _buildingIndex.clear();
    for (final b in buildings) {
      _solids.add(b.rect);
      _addToIndex(_buildingIndex, b.rect, b);
    }
    for (final p in props) {
      if (p.solid) _solids.add(p.rect);
    }
    for (final s in _solids) {
      _addRectToSolidIndex(s);
    }
  }

  int _key(double x, double y) {
    final bx = (x / _bucket).floor();
    final by = (y / _bucket).floor();
    return bx * 10000 + by;
  }

  void _addToIndex<T>(Map<int, List<T>> map, Rect r, T value) {
    final x0 = (r.left / _bucket).floor();
    final x1 = (r.right / _bucket).floor();
    final y0 = (r.top / _bucket).floor();
    final y1 = (r.bottom / _bucket).floor();
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        map.putIfAbsent(x * 10000 + y, () => <T>[]).add(value);
      }
    }
  }

  void _addRectToSolidIndex(Rect r) {
    final x0 = (r.left / _bucket).floor();
    final x1 = (r.right / _bucket).floor();
    final y0 = (r.top / _bucket).floor();
    final y1 = (r.bottom / _bucket).floor();
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        _solidIndex.putIfAbsent(x * 10000 + y, () => <Rect>[]).add(r);
      }
    }
  }

  /// True when a circle of [r] at (x, y) overlaps the world edge or a solid.
  bool blocked(double x, double y, double r) {
    if (x - r < 0 || y - r < 0 || x + r > size || y + r > size) return true;
    final list = _solidIndex[_key(x, y)];
    if (list == null) return false;
    for (final s in list) {
      if (x + r > s.left && x - r < s.right && y + r > s.top && y - r < s.bottom) return true;
    }
    return false;
  }

  /// True when a point lands inside a solid (bullet impact test).
  bool pointBlocked(double x, double y) {
    if (x < 0 || y < 0 || x > size || y > size) return true;
    final list = _solidIndex[_key(x, y)];
    if (list == null) return false;
    for (final s in list) {
      if (x > s.left && x < s.right && y > s.top && y < s.bottom) return true;
    }
    return false;
  }

  /// Line of sight between two points, blocked by buildings only.
  bool hasLineOfSight(double x1, double y1, double x2, double y2) {
    final bbox = Rect.fromLTRB(
      math.min(x1, x2),
      math.min(y1, y2),
      math.max(x1, x2),
      math.max(y1, y2),
    );
    final seen = <Building>{};
    final x0 = (bbox.left / _bucket).floor();
    final x1b = (bbox.right / _bucket).floor();
    final y0 = (bbox.top / _bucket).floor();
    final y1b = (bbox.bottom / _bucket).floor();
    for (var x = x0; x <= x1b; x++) {
      for (var y = y0; y <= y1b; y++) {
        final list = _buildingIndex[x * 10000 + y];
        if (list == null) continue;
        for (final b in list) {
          if (!seen.add(b)) continue;
          if (_segRect(x1, y1, x2, y2, b.rect)) return false;
        }
      }
    }
    return true;
  }

  static bool _segRect(double x1, double y1, double x2, double y2, Rect r) {
    var t0 = 0.0;
    var t1 = 1.0;
    final dx = x2 - x1;
    final dy = y2 - y1;
    final p = <double>[-dx, dx, -dy, dy];
    final q = <double>[x1 - r.left, r.right - x1, y1 - r.top, r.bottom - y1];
    for (var i = 0; i < 4; i++) {
      if (p[i] == 0) {
        if (q[i] < 0) return false;
      } else {
        final t = q[i] / p[i];
        if (p[i] < 0) {
          if (t > t1) return false;
          if (t > t0) t0 = t;
        } else {
          if (t < t0) return false;
          if (t < t1) t1 = t;
        }
      }
    }
    return true;
  }
}
