import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'engine.dart';
import 'models.dart';
import 'sprites.dart';
import 'world.dart';

/// Entities and combat effects, drawn on top of the city.
class EffectsRenderer {
  static final Paint _p = Paint()..isAntiAlias = true;
  static final Paint _glow = Paint()
    ..isAntiAlias = true
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6);

  static void drawAll(Canvas c, GameEngine e, Rect view) {
    _decals(c, e, view);
    _props(c, e, view);
    _pickups(c, e);
    _grenades(c, e);
    _enemies(c, e);
    _player(c, e);
    _bullets(c, e, view);
    _particles(c, e);
    _shockwaves(c, e);
    _floaters(c, e);
  }

  static void _decals(Canvas c, GameEngine e, Rect view) {
    for (final d in e.decals) {
      if (!view.contains(Offset(d.x, d.y))) continue;
      _p
        ..shader = ui.Gradient.radial(Offset(d.x, d.y), d.r, <Color>[
          d.color,
          Color.fromRGBO(d.color.r.toInt(), d.color.g.toInt(), d.color.b.toInt(), 0),
        ])
        ..color = const Color(0xFFFFFFFF);
      c.drawCircle(Offset(d.x, d.y), d.r, _p);
      _p.shader = null;
    }
  }

  static void _props(Canvas c, GameEngine e, Rect view) {
    for (final p in e.world.props) {
      if (!view.overlaps(p.rect.inflate(30))) continue;
      switch (p.kind) {
        case PropKind.car:
          Sprites.car(c, p.rect, p.color, p.rot);
        case PropKind.tree:
          Sprites.tree(c, p.rect, p.color);
        case PropKind.planter:
          Sprites.planter(c, p.rect, p.color);
        case PropKind.crate:
          Sprites.crate(c, p.rect, p.color);
        case PropKind.bench:
          Sprites.bench(c, p.rect);
        case PropKind.fountain:
          Sprites.fountain(c, p.rect, p.color, e.time);
        case PropKind.lamp:
          break;
      }
    }
  }

  static void _pickups(Canvas c, GameEngine e) {
    for (final p in e.pickups) {
      Sprites.pickup(c, p.x, p.y, p.t, p.kind == PickupKind.health);
    }
  }

  static void _grenades(Canvas c, GameEngine e) {
    for (final n in e.grenades) {
      _p
        ..color = const Color(0x59000000)
        ..shader = null;
      c.drawOval(Rect.fromCenter(center: Offset(n.x + 2, n.y + 4), width: 14, height: 10), _p);
      c.save();
      c.translate(n.x, n.y);
      c.rotate(n.spin);
      _p.color = n.fuse < 0.4 ? const Color(0xFFFF6B5A) : const Color(0xFF3F4A3A);
      c.drawCircle(Offset.zero, 6.8, _p);
      _p.color = const Color(0xFF6E7A5E);
      c.drawRect(const Rect.fromLTWH(-1.5, -9, 3, 4), _p);
      c.restore();
      if (n.fuse < 0.4) {
        _glow.color = const Color(0x66FF6B5A);
        c.drawCircle(Offset(n.x, n.y), 11, _glow);
      }
    }
  }

  static void _enemies(Canvas c, GameEngine e) {
    for (final en in e.enemies) {
      if (!en.alive) continue;
      final (shirt, pants, skin) = _enemyColors(en.kind);
      if (en.kind == EnemyKind.sniper) {
        _p
          ..color = const Color(0x59FF5A4D)
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke;
        c.drawLine(
          Offset(en.x, en.y),
          Offset(en.x + math.cos(en.aim) * 420, en.y + math.sin(en.aim) * 420),
          _p,
        );
        _p.style = PaintingStyle.fill;
      }
      Sprites.character(
        c,
        x: en.x,
        y: en.y,
        ang: en.aim,
        walk: en.walk,
        shirt: shirt,
        pants: pants,
        skin: skin,
        isPlayer: false,
        muzzle: en.muzzle,
        hurt: en.hurt > 0,
        scale: en.kind == EnemyKind.heavy ? 1.34 : (en.kind == EnemyKind.scout ? 1.05 : 1.16),
      );
      if (en.hp < en.maxHp) {
        const w = 28.0;
        final ratio = (en.hp / en.maxHp).clamp(0.0, 1.0);
        final top = en.y - (en.kind == EnemyKind.heavy ? 32 : 27);
        _p.color = const Color(0x99000000);
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(en.x - w / 2 - 1, top - 1, w + 2, 6),
            const Radius.circular(2),
          ),
          _p,
        );
        _p.color = const Color(0xFF3A1F1C);
        c.drawRect(Rect.fromLTWH(en.x - w / 2, top, w, 4), _p);
        _p.color = Color.lerp(const Color(0xFFE0524B), const Color(0xFFFFB37A), ratio)!;
        c.drawRect(Rect.fromLTWH(en.x - w / 2, top, w * ratio, 4), _p);
      }
    }
  }

  static (Color, Color, Color) _enemyColors(EnemyKind kind) => switch (kind) {
    EnemyKind.grunt => (const Color(0xFFA8382F), const Color(0xFF3A3F45), const Color(0xFFC98D63)),
    EnemyKind.scout => (const Color(0xFFB98B2E), const Color(0xFF3F4436), const Color(0xFFCFA07A)),
    EnemyKind.heavy => (const Color(0xFF7A2320), const Color(0xFF2B2F34), const Color(0xFFB57C55)),
    EnemyKind.sniper => (const Color(0xFF6B3F7A), const Color(0xFF33323C), const Color(0xFFC79A74)),
  };

  static void _player(Canvas c, GameEngine e) {
    final p = e.player;
    if (e.mode == GameMode.gameOver) return;
    // Aim laser.
    final laserEnd = Offset(p.x + math.cos(p.aim) * 96, p.y + math.sin(p.aim) * 96);
    _p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = ui.Gradient.linear(Offset(p.x, p.y), laserEnd, <Color>[
        const Color(0x40FFF0AA),
        const Color(0x00FFF0AA),
      ]);
    c.drawLine(Offset(p.x, p.y), laserEnd, _p);
    _p
      ..shader = null
      ..style = PaintingStyle.fill;
    Sprites.character(
      c,
      x: p.x,
      y: p.y,
      ang: p.aim,
      walk: p.walk,
      shirt: const Color(0xFF2F6EA8),
      pants: const Color(0xFF2B3138),
      skin: const Color(0xFFD8A077),
      isPlayer: true,
      muzzle: p.muzzle,
      hurt: p.hurt > 0,
      recoil: p.recoil,
    );
  }

  static void _bullets(Canvas c, GameEngine e, Rect view) {
    for (final b in e.bullets) {
      if (!view.contains(Offset(b.x, b.y))) continue;
      final tail = Offset(b.x - b.vx * 0.017, b.y - b.vy * 0.017);
      _p
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = b.width * 3
        ..color = b.color.withValues(alpha: 0.16);
      c.drawLine(Offset(b.x, b.y), tail, _p);
      _p
        ..strokeWidth = b.width
        ..color = b.color;
      c.drawLine(Offset(b.x, b.y), tail, _p);
      _p
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFFFFFFF);
      c.drawCircle(Offset(b.x, b.y), b.width * 0.42, _p);
    }
  }

  static void _particles(Canvas c, GameEngine e) {
    for (final s in e.smoke) {
      final a = (s.life / s.max).clamp(0.0, 1.0);
      _p.color = Color.fromRGBO(180, 186, 194, 0.16 * a);
      c.drawCircle(Offset(s.x, s.y), s.size, _p);
    }
    for (final p in e.particles) {
      final a = (p.life / p.max).clamp(0.0, 1.0);
      _p.color = p.color.withValues(alpha: p.color.a * a);
      c.drawRect(
        Rect.fromCenter(center: Offset(p.x, p.y), width: p.size, height: p.size),
        _p,
      );
    }
  }

  static void _shockwaves(Canvas c, GameEngine e) {
    for (final s in e.shockwaves) {
      final t = (s.t / Shockwave.duration).clamp(0.0, 1.0);
      final r = s.maxRadius * (0.25 + t * 0.95);
      _p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * (1 - t) + 1
        ..color = Color.fromRGBO(255, 214, 140, 0.55 * (1 - t));
      c.drawCircle(Offset(s.x, s.y), r, _p);
      _p
        ..style = PaintingStyle.fill
        ..shader = ui.Gradient.radial(Offset(s.x, s.y), r, <Color>[
          Color.fromRGBO(255, 236, 180, 0.5 * (1 - t)),
          const Color(0x00FFD36B),
        ]);
      c.drawCircle(Offset(s.x, s.y), r, _p);
      _p.shader = null;
    }
  }

  static void _floaters(Canvas c, GameEngine e) {
    for (final f in e.floaters) {
      final t = (f.t / FloatText.duration).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: f.color.withValues(alpha: 1 - t),
            shadows: const <Shadow>[Shadow(color: Color(0x99000000), blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(c, Offset(f.x - tp.width / 2, f.y - 26 * t));
    }
  }
}
