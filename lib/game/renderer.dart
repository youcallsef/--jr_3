import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'engine.dart';
import 'models.dart';
import 'world.dart';

/// Draws the whole city, the entities and the screen-space overlays.
class GamePainter extends CustomPainter {
  GamePainter(this.engine) : super(repaint: engine);

  final GameEngine engine;

  static const Color _asphalt = Color(0xFF3A3E44);
  static const Color _concrete = Color(0xFF71757B);
  static const Color _lane = Color(0xFFE2CE78);

  final Paint _p = Paint()..isAntiAlias = true;
  final Paint _line = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final e = engine;
    canvas.clipRect(Offset.zero & size);
    final zoom = e.zoom;
    final halfW = size.width / (2 * zoom);
    final halfH = size.height / (2 * zoom);
    var cx = e.camX;
    var cy = e.camY;
    cx = CityWorld.size > halfW * 2 ? clampD(cx, halfW, CityWorld.size - halfW) : CityWorld.size / 2;
    cy = CityWorld.size > halfH * 2 ? clampD(cy, halfH, CityWorld.size - halfH) : CityWorld.size / 2;

    var shakeX = 0.0;
    var shakeY = 0.0;
    if (e.shake > 0.1) {
      shakeX = (math.Random().nextDouble() - 0.5) * 2 * e.shake;
      shakeY = (math.Random().nextDouble() - 0.5) * 2 * e.shake;
    }

    canvas.save();
    canvas.translate(size.width / 2 + shakeX, size.height / 2 + shakeY);
    canvas.scale(zoom);
    canvas.translate(-cx, -cy);

    final view = Rect.fromCenter(
      center: Offset(cx, cy),
      width: halfW * 2 + 140,
      height: halfH * 2 + 140,
    );
    _ground(canvas, view);
    _blocks(canvas, view);
    _roadMarkings(canvas, view);
    _buildings(canvas, view);
    EffectsRenderer.drawAll(canvas, e, view);
    canvas.restore();

    _screenOverlay(canvas, size, e);
  }

  void _ground(Canvas c, Rect view) {
    _p.shader = null;
    _p.color = _asphalt;
    c.drawRect(view, _p);
    // Faint asphalt grain.
    final rnd = math.Random(4);
    _p.color = const Color(0x0F000000);
    for (var i = 0; i < 260; i++) {
      final x = view.left + rnd.nextDouble() * view.width;
      final y = view.top + rnd.nextDouble() * view.height;
      c.drawRect(Rect.fromLTWH(x, y, 6, 6), _p);
    }
  }

  void _blocks(Canvas c, Rect view) {
    for (final b in engine.world.blocks) {
      if (!view.overlaps(b.rect.inflate(40))) continue;
      final walk = b.rect.inflate(15);
      // Sidewalk with a soft inner edge.
      _p.shader = ui.Gradient.linear(
          walk.topLeft,
          walk.bottomRight,
          const <Color>[Color(0xFF8A8E94), _concrete, Color(0xFF5C6066)],
          const <double>[0, 0.5, 1],
        );
      c.drawRRect(RRect.fromRectAndRadius(walk, const Radius.circular(7)), _p);
      _p.shader = null;
      _line
        ..color = const Color(0x40000000)
        ..strokeWidth = 1.6;
      c.drawRRect(RRect.fromRectAndRadius(walk, const Radius.circular(7)), _line);
      // Paving joints.
      _line
        ..color = const Color(0x1A000000)
        ..strokeWidth = 1;
      for (var x = walk.left + 22; x < walk.right; x += 22) {
        c.drawLine(Offset(x, walk.top + 3), Offset(x, walk.bottom - 3), _line);
      }

      switch (b.kind) {
        case BlockKind.park:
          _p.color = b.tint;
          c.drawRect(b.rect, _p);
          _p.color = const Color(0x2E000000);
          for (var i = 0; i < 5; i++) {
            final r = 18.0 + i * 9;
            c.drawCircle(
              Offset(b.rect.left + b.rect.width * (0.2 + 0.15 * i), b.rect.top + b.rect.height * 0.3 + i * 7),
              r,
              _p,
            );
          }
          _p.color = const Color(0x40D9C9A0);
          c.drawRect(Rect.fromLTWH(b.rect.left + b.rect.width * 0.45, b.rect.top, 16, b.rect.height), _p);
          c.drawRect(Rect.fromLTWH(b.rect.left, b.rect.top + b.rect.height * 0.5, b.rect.width, 16), _p);
        case BlockKind.lot:
          _p.color = const Color(0xFF33363B);
          c.drawRect(b.rect, _p);
          _p.color = const Color(0x40FFFFFF);
          for (var i = 1; i < 4; i++) {
            final y = b.rect.top + b.rect.height * i / 4;
            c.drawRect(Rect.fromLTWH(b.rect.left + 8, y - 1, b.rect.width - 16, 2), _p);
          }
        case BlockKind.plaza:
          _p.color = const Color(0xFF7E7A70);
          c.drawRect(b.rect, _p);
          _p.color = const Color(0x1F000000);
          for (var x = b.rect.left + 20; x < b.rect.right; x += 20) {
            c.drawRect(Rect.fromLTWH(x, b.rect.top, 1.4, b.rect.height), _p);
          }
          for (var y = b.rect.top + 20; y < b.rect.bottom; y += 20) {
            c.drawRect(Rect.fromLTWH(b.rect.left, y, b.rect.width, 1.4), _p);
          }
        case BlockKind.buildings:
          _p.color = const Color(0xFF4A4E54);
          c.drawRect(b.rect, _p);
      }
    }
  }

  void _roadMarkings(Canvas c, Rect view) {
    const cell = CityWorld.cell;
    const roadW = CityWorld.roadW;
    const grid = CityWorld.grid;
    // Curbs.
    _line
      ..color = const Color(0x59FFFFFF)
      ..strokeWidth = 3;
    for (var k = 0; k <= grid; k++) {
      final x = k * cell - roadW / 2;
      c.drawLine(Offset(x, view.top), Offset(x, view.bottom), _line);
      c.drawLine(Offset(x + roadW, view.top), Offset(x + roadW, view.bottom), _line);
      final y = k * cell - roadW / 2;
      c.drawLine(Offset(view.left, y), Offset(view.right, y), _line);
      c.drawLine(Offset(view.left, y + roadW), Offset(view.right, y + roadW), _line);
    }
    // Dashed centre lines.
    _line
      ..color = _lane.withValues(alpha: 0.62)
      ..strokeWidth = 3;
    const dash = 24.0;
    const gap = 20.0;
    for (var k = 0; k <= grid; k++) {
      final x = k * cell;
      for (var y = view.top - (view.top % (dash + gap)); y < view.bottom; y += dash + gap) {
        c.drawLine(Offset(x, y), Offset(x, y + dash), _line);
      }
      final yy = k * cell;
      for (var x = view.left - (view.left % (dash + gap)); x < view.right; x += dash + gap) {
        c.drawLine(Offset(x, yy), Offset(x + dash, yy), _line);
      }
    }
    // Zebra crossings around each intersection.
    _p.color = const Color(0x40FFFFFF);
    for (var i = 1; i < grid; i++) {
      for (var j = 1; j < grid; j++) {
        final ix = i * cell;
        final iy = j * cell;
        if (ix < view.left - 60 || ix > view.right + 60 || iy < view.top - 60 || iy > view.bottom + 60) {
          continue;
        }
        for (var s = 0; s < 4; s++) {
          final off = -roadW / 2 + 10 + s * 24;
          // North and south approaches (stripes run along y).
          c.drawRect(Rect.fromLTWH(ix + off, iy - roadW / 2 - 30, 12, 20), _p);
          c.drawRect(Rect.fromLTWH(ix + off, iy + roadW / 2 + 10, 12, 20), _p);
          // East and west approaches (stripes run along x).
          c.drawRect(Rect.fromLTWH(ix - roadW / 2 - 30, iy + off, 20, 12), _p);
          c.drawRect(Rect.fromLTWH(ix + roadW / 2 + 10, iy + off, 20, 12), _p);
        }
      }
    }
  }

  void _buildings(Canvas c, Rect view) {
    final rnd = math.Random(11);
    for (final b in engine.world.buildings) {
      if (!view.overlaps(b.rect.inflate(40))) continue;
      final r = b.rect;
      final wall = (r.shortestSide * 0.09).clamp(7.0, 15.0);
      // Soft cast shadow toward the lower right.
      for (var i = 4; i >= 1; i--) {
        _p.color = Color.fromRGBO(0, 0, 0, 0.028 * i);
        c.drawRRect(
          RRect.fromRectAndRadius(
            r.shift(Offset(i * 3.0, i * 3.4)).inflate(i * 1.6),
            Radius.circular(3.0 + i),
          ),
          _p,
        );
      }
      // Visible walls on the lower and right edges give the blocks height.
      _p.shader = ui.Gradient.linear(
          Offset(r.left, r.top),
          Offset(r.left, r.bottom),
          <Color>[
            Color.lerp(b.base, const Color(0xFF000000), 0.30)!,
            Color.lerp(b.base, const Color(0xFF000000), 0.52)!,
          ],
        );
      c.drawRect(Rect.fromLTRB(r.left, r.bottom - wall, r.right, r.bottom), _p);
      _p.shader = ui.Gradient.linear(
          Offset(r.left, r.top),
          Offset(r.right, r.top),
          <Color>[
            Color.lerp(b.base, const Color(0xFF000000), 0.38)!,
            Color.lerp(b.base, const Color(0xFF000000), 0.58)!,
          ],
        );
      c.drawRect(Rect.fromLTRB(r.right - wall * 0.8, r.top, r.right, r.bottom - wall), _p);
      _p.shader = null;

      // Lit windows on the visible walls.
      if (r.width > 60 && r.height > 60) {
        for (var x = r.left + 10; x < r.right - wall - 8; x += 18) {
          final lit = ((b.litSeed * 1000).toInt() + x.toInt()) % 7 == 0;
          _p.color = lit ? const Color(0xCCFFD98A) : const Color(0x6614181C);
          c.drawRect(Rect.fromLTWH(x, r.bottom - wall + wall * 0.25, 8, wall * 0.45), _p);
        }
        for (var y = r.top + 10; y < r.bottom - wall - 8; y += 18) {
          final lit = ((b.litSeed * 1000).toInt() + y.toInt()) % 9 == 0;
          _p.color = lit ? const Color(0xCCFFD98A) : const Color(0x5914181C);
          c.drawRect(Rect.fromLTWH(r.right - wall * 0.8 + wall * 0.2, y, wall * 0.4, 8), _p);
        }
      }

      // Roof.
      final roof = Rect.fromLTRB(r.left, r.top, r.right - wall * 0.8, r.bottom - wall);
      _p.shader = ui.Gradient.linear(
        roof.topLeft,
        roof.bottomRight,
        <Color>[
          Color.lerp(b.roof, const Color(0xFFFFFFFF), 0.16)!,
          b.roof,
          Color.lerp(b.roof, const Color(0xFF000000), 0.22)!,
        ],
        const <double>[0, 0.55, 1],
      );
      c.drawRect(roof, _p);
      _p.shader = null;

      // Rooftop gravel speckle.
      _p.color = const Color(0x14000000);
      for (var i = 0; i < 14; i++) {
        final s = 2.0 + rnd.nextDouble() * 4;
        c.drawRect(
          Rect.fromLTWH(
            roof.left + rnd.nextDouble() * (roof.width - s),
            roof.top + rnd.nextDouble() * (roof.height - s),
            s,
            s,
          ),
          _p,
        );
      }

      // Rooftop units with their own shadows.
      for (final u in b.units) {
        if (!roof.contains(u.center)) continue;
        _p.color = const Color(0x4D000000);
        c.drawRect(u.shift(const Offset(2.4, 2.8)), _p);
        _p.color = const Color(0xFF9AA0A6);
        c.drawRect(u, _p);
        _p.color = const Color(0xFF6E747A);
        c.drawRect(Rect.fromLTWH(u.left, u.top, u.width, u.height * 0.34), _p);
      }

      // Parapet.
      _line
        ..color = Color.lerp(b.roof, const Color(0xFFFFFFFF), 0.3)!
        ..strokeWidth = 2;
      c.drawLine(roof.topLeft, roof.topRight, _line);
      c.drawLine(roof.topLeft, roof.bottomLeft, _line);
      _line.color = const Color(0x66000000);
      c.drawLine(roof.bottomLeft, roof.bottomRight, _line);
      c.drawLine(roof.topRight, roof.bottomRight, _line);

      // Fire-escape / antenna detail on some roofs.
      if (b.style == 2 && roof.width > 70 && roof.height > 70) {
        _line
          ..color = const Color(0x8C2A2A2E)
          ..strokeWidth = 1.6;
        final cxy = roof.center;
        c.drawLine(Offset(cxy.dx, cxy.dy), Offset(cxy.dx, cxy.dy - 18), _line);
        c.drawCircle(Offset(cxy.dx, cxy.dy - 20), 3, _p..color = const Color(0xFFE0524B));
      }
    }
  }

  void _screenOverlay(Canvas c, Size size, GameEngine e) {
    // Sunlight wash from the top-left.
    _p.shader = ui.Gradient.linear(
      Offset.zero,
      Offset(size.width * 0.8, size.height),
      const <Color>[Color(0x14FFE9B0), Color(0x00000000)],
    );
    c.drawRect(Offset.zero & size, _p);
    _p.shader = null;
    // Vignette.
    _p.shader = ui.Gradient.radial(
      Offset(size.width / 2, size.height / 2),
      size.longestSide * 0.72,
      const <Color>[Color(0x00000000), Color(0x59000000)],
      const <double>[0.55, 1],
    );
    c.drawRect(Offset.zero & size, _p);
    _p.shader = null;

    if (e.flash > 0.01) {
      _p.color = Color.fromRGBO(190, 30, 20, e.flash * 0.45);
      c.drawRect(Offset.zero & size, _p);
    }

    for (final b in e.banners) {
      final fadeIn = math.min(1.0, (b.duration - b.t) / 0.25 + 0.2);
      final fadeOut = math.min(1.0, b.t / 0.5);
      final a = clampD(math.min(fadeIn, fadeOut), 0.0, 1.0);
      _text(
        c,
        b.text,
        Offset(size.width / 2, size.height * 0.26),
        40,
        const Color(0xFFFFD36B),
        a,
        weight: FontWeight.w900,
      );
    }

    if (e.hint > 0 && e.mode == GameMode.playing) {
      final a = clampD(e.hint / 1.5, 0.0, 1.0) * 0.92;
      _text(
        c,
        'حرّك بالعصا، واضغط نار لما تشوف حد',
        Offset(size.width / 2, size.height * 0.62),
        15,
        const Color(0xFFDBE6EE),
        a,
        weight: FontWeight.w700,
      );
    }
  }

  void _text(
    Canvas c,
    String text,
    Offset centre,
    double size,
    Color color,
    double alpha, {
    FontWeight weight = FontWeight.w700,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: size,
          fontWeight: weight,
          color: color.withValues(alpha: alpha),
          shadows: const <Shadow>[Shadow(color: Color(0xA6000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(c, Offset(centre.dx - tp.width / 2, centre.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

/// The corner minimap: buildings, enemies, the player and the camera window.
class MinimapPainter extends CustomPainter {
  MinimapPainter(this.engine) : super(repaint: engine);

  final GameEngine engine;
  final Paint _p = Paint()..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / CityWorld.size;
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)));
    _p.color = const Color(0xE60C1014);
    canvas.drawRect(Offset.zero & size, _p);
    _p.color = const Color(0x8CB6C0CC);
    for (final b in engine.world.buildings) {
      canvas.drawRect(
        Rect.fromLTWH(b.rect.left * k, b.rect.top * k, b.rect.width * k, b.rect.height * k),
        _p,
      );
    }
    _p.color = const Color(0xFFFF5A4D);
    for (final e in engine.enemies) {
      canvas.drawRect(Rect.fromLTWH(e.x * k - 1.4, e.y * k - 1.4, 3, 3), _p);
    }
    for (final p in engine.pickups) {
      _p.color = p.kind == PickupKind.health ? const Color(0xFF7EF0A8) : const Color(0xFF8FC8FF);
      canvas.drawRect(Rect.fromLTWH(p.x * k - 1, p.y * k - 1, 2.4, 2.4), _p);
    }
    final pl = engine.player;
    _p.color = const Color(0xFF7EF0A8);
    canvas.drawCircle(Offset(pl.x * k, pl.y * k), 2.8, _p);
    _p
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(pl.x * k, pl.y * k),
      Offset(pl.x * k + math.cos(pl.aim) * 7, pl.y * k + math.sin(pl.aim) * 7),
      _p,
    );
    _p
      ..style = PaintingStyle.fill
      ..color = const Color(0x38FFFFFF);
    final halfW = size.width / (2 * engine.zoom) * k;
    final halfH = size.height / (2 * engine.zoom) * k;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(engine.camX * k, engine.camY * k), width: halfW * 2, height: halfH * 2),
      _p..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant MinimapPainter oldDelegate) => true;
}
