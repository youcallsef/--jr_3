import 'dart:math' as math;
import 'dart:ui';


/// Hand-drawn sprites, all built from paths so they stay crisp at any zoom.
class Sprites {
  static final Paint _fill = Paint()..isAntiAlias = true;
  static final Paint _stroke = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke;

  static void shadow(Canvas c, double x, double y, double rx, double ry, {double alpha = 0.34}) {
    _fill
      ..shader = null
      ..color = Color.fromRGBO(0, 0, 0, alpha);
    c.drawOval(Rect.fromCenter(center: Offset(x + 3, y + 5), width: rx * 2, height: ry * 2), _fill);
  }

  static void character(
    Canvas c, {
    required double x,
    required double y,
    required double ang,
    required double walk,
    required Color shirt,
    required Color pants,
    required Color skin,
    required bool isPlayer,
    double muzzle = 0,
    bool hurt = false,
    double scale = 1.16,
    double recoil = 0,
  }) {
    shadow(c, x, y, 15, 12, alpha: 0.36);
    c.save();
    c.translate(x, y);
    c.scale(scale);
    c.rotate(ang);

    final swing = math.sin(walk) * 4.6;
    // Legs.
    _fill.color = pants;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-15, -9 + swing, 14, 7), const Radius.circular(3.4)),
      _fill,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-15, 2 - swing, 14, 7), const Radius.circular(3.4)),
      _fill,
    );
    _fill.color = Color.lerp(pants, const Color(0xFF000000), 0.35)!;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-16, -9.5 + swing, 5, 8), const Radius.circular(2.4)),
      _fill,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-16, 1.5 - swing, 5, 8), const Radius.circular(2.4)),
      _fill,
    );

    // Torso with a light-from-above-left gradient.
    final torsoRect = Rect.fromCenter(center: Offset(-1, 0), width: 19, height: 23);
    _fill.shader = Gradient.radial(
      Offset(-5, -6),
      16,
      <Color>[
        Color.lerp(hurt ? const Color(0xFFFFD7D2) : shirt, const Color(0xFFFFFFFF), 0.30)!,
        hurt ? const Color(0xFFFFB4AA) : shirt,
        Color.lerp(shirt, const Color(0xFF000000), 0.35)!,
      ],
      <double>[0, 0.55, 1],
    );
    c.drawOval(torsoRect, _fill);
    _fill.shader = null;
    _stroke
      ..color = const Color(0x66000000)
      ..strokeWidth = 1.6;
    c.drawOval(torsoRect, _stroke);

    // Shoulders / vest straps.
    _fill.color = Color.lerp(shirt, const Color(0xFF000000), 0.18)!;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-6, -10.5, 11, 4.4), const Radius.circular(2)),
      _fill,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-6, 6.1, 11, 4.4), const Radius.circular(2)),
      _fill,
    );

    // Arms gripping the weapon.
    _fill.color = Color.lerp(shirt, const Color(0xFF000000), 0.1)!;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(1 - recoil * 2, -9.6, 10, 5.4), const Radius.circular(2.6)),
      _fill,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(1 - recoil * 2, 4.2, 10, 5.4), const Radius.circular(2.6)),
      _fill,
    );

    // Rifle.
    _fill.color = const Color(0xFF23262A);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4 - recoil * 3, -2.7, 19, 5.4),
        const Radius.circular(1.6),
      ),
      _fill,
    );
    _fill.color = const Color(0xFF3A3F45);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(13 - recoil * 3, -4.8, 6, 9.6),
        const Radius.circular(1.6),
      ),
      _fill,
    );
    _fill.color = const Color(0xFF15171A);
    c.drawRect(Rect.fromLTWH(19 - recoil * 3, -1.4, 7, 2.8), _fill);

    // Head.
    _fill.color = skin;
    c.drawCircle(const Offset(2.6, 0), 5.4, _fill);
    _stroke
      ..color = const Color(0x70000000)
      ..strokeWidth = 1.3;
    c.drawCircle(const Offset(2.6, 0), 5.4, _stroke);
    // Hair on the back edge only, so the face reads as forward.
    _stroke
      ..color = const Color(0xD91A1411)
      ..strokeWidth = 2.8;
    c.drawArc(
      Rect.fromCircle(center: const Offset(2.6, 0), radius: 4.2),
      math.pi * 0.58,
      math.pi * 0.84,
      false,
      _stroke,
    );
    if (isPlayer) {
      // Helmet highlight.
      _stroke
        ..color = const Color(0x8C7EF0A8)
        ..strokeWidth = 1.6;
      c.drawArc(
        Rect.fromCircle(center: const Offset(2.6, 0), radius: 5.4),
        math.pi * 1.15,
        math.pi * 0.7,
        false,
        _stroke,
      );
    }

    if (muzzle > 0) {
      final f = muzzle / 0.06;
      _fill.color = const Color(0xFFFFE07A);
      final flash = Path()
        ..moveTo(26, 0)
        ..lineTo(37, -7.5 * f)
        ..lineTo(41, 0)
        ..lineTo(37, 7.5 * f)
        ..close();
      c.drawPath(flash, _fill);
      _fill.color = const Color(0xF2FFFFFF);
      c.drawCircle(Offset(28, 0), 3.2, _fill);
      _fill.shader = Gradient.radial(Offset(27, 0), 22, <Color>[
          const Color(0x66FFD36B),
          const Color(0x00FFD36B),
        ]);
      c.drawCircle(const Offset(27, 0), 22, _fill);
      _fill.shader = null;
    }

    if (isPlayer) {
      _stroke
        ..color = const Color(0x8C78E6AA)
        ..strokeWidth = 2;
      c.drawCircle(Offset.zero, 16.8, _stroke);
    }
    c.restore();
  }

  static void car(Canvas c, Rect r, Color color, double rot) {
    shadow(c, r.center.dx, r.center.dy, r.width * 0.6, r.height * 0.6, alpha: 0.4);
    c.save();
    c.translate(r.center.dx, r.center.dy);
    c.rotate(rot);
    final rr = Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height);
    _fill.shader = Gradient.linear(
      rr.topLeft,
      rr.bottomRight,
      <Color>[
        Color.lerp(color, const Color(0xFFFFFFFF), 0.22)!,
        color,
        Color.lerp(color, const Color(0xFF000000), 0.35)!,
      ],
      <double>[0, 0.55, 1],
    );
    c.drawRRect(RRect.fromRectAndRadius(rr, const Radius.circular(5)), _fill);
    _fill.shader = null;
    // Windscreen + roof.
    _fill.color = const Color(0x59000000);
    final long = r.width > r.height;
    if (long) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r.width * 0.34, height: r.height - 8),
          const Radius.circular(3),
        ),
        _fill,
      );
      _fill.color = const Color(0x331E2A33);
      c.drawRect(
        Rect.fromCenter(center: Offset(r.width * 0.22, 0), width: r.width * 0.16, height: r.height - 10),
        _fill,
      );
    } else {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r.width - 8, height: r.height * 0.34),
          const Radius.circular(3),
        ),
        _fill,
      );
    }
    _stroke
      ..color = const Color(0x73000000)
      ..strokeWidth = 1.4;
    c.drawRRect(RRect.fromRectAndRadius(rr, const Radius.circular(5)), _stroke);
    c.restore();
  }

  static void tree(Canvas c, Rect r, Color color) {
    shadow(c, r.center.dx + 4, r.center.dy + 6, r.width * 0.6, r.height * 0.55, alpha: 0.36);
    final centre = r.center;
    _fill.color = const Color(0xFF4A3A28);
    c.drawCircle(centre, r.width * 0.18, _fill);
    _fill.shader = Gradient.radial(
      Offset(centre.dx - r.width * 0.18, centre.dy - r.height * 0.2),
      r.width * 0.7,
      <Color>[
        Color.lerp(color, const Color(0xFFFFFFFF), 0.35)!,
        color,
        Color.lerp(color, const Color(0xFF000000), 0.4)!,
      ],
      <double>[0, 0.6, 1],
    );
    c.drawCircle(centre, r.width * 0.55, _fill);
    _fill.shader = null;
    _fill.color = Color.lerp(color, const Color(0xFFFFFFFF), 0.18)!.withValues(alpha: 0.35);
    c.drawCircle(Offset(centre.dx - r.width * 0.14, centre.dy - r.height * 0.16), r.width * 0.26, _fill);
  }

  static void planter(Canvas c, Rect r, Color color) {
    shadow(c, r.center.dx, r.center.dy, r.width * 0.62, r.height * 0.62, alpha: 0.3);
    _fill.color = const Color(0xFF5B5148);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), _fill);
    _fill.color = color;
    c.drawCircle(r.center, r.width * 0.34, _fill);
  }

  static void crate(Canvas c, Rect r, Color color) {
    shadow(c, r.center.dx, r.center.dy, r.width * 0.6, r.height * 0.6, alpha: 0.3);
    _fill.color = color;
    c.drawRect(r, _fill);
    _stroke
      ..color = const Color(0x59000000)
      ..strokeWidth = 1.4;
    c.drawRect(r.deflate(1), _stroke);
    c.drawLine(r.topLeft, r.bottomRight, _stroke);
    c.drawLine(r.topRight, r.bottomLeft, _stroke);
  }

  static void bench(Canvas c, Rect r) {
    shadow(c, r.center.dx, r.center.dy, r.width * 0.55, r.height * 0.55, alpha: 0.26);
    _fill.color = const Color(0xFF7A5A3C);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2.5)), _fill);
    _fill.color = const Color(0xFF4A3624);
    c.drawRect(Rect.fromLTWH(r.left, r.bottom - 3, r.width, 3), _fill);
  }

  static void fountain(Canvas c, Rect r, Color color, double t) {
    shadow(c, r.center.dx, r.center.dy, r.width * 0.62, r.height * 0.62, alpha: 0.3);
    _fill.color = const Color(0xFF7C7A74);
    c.drawCircle(r.center, r.width * 0.5, _fill);
    _fill.color = const Color(0xFF4E5B62);
    c.drawCircle(r.center, r.width * 0.4, _fill);
    _fill.shader = Gradient.radial(r.center, r.width * 0.4, <Color>[
      Color.lerp(color, const Color(0xFFFFFFFF), 0.5)!,
      color,
    ]);
    c.drawCircle(r.center, r.width * 0.34, _fill);
    _fill.shader = null;
    _fill.color = const Color(0x66FFFFFF);
    final pulse = 0.5 + 0.5 * math.sin(t * 2.2);
    c.drawCircle(r.center, r.width * (0.1 + 0.08 * pulse), _fill);
  }

  static void pickup(Canvas c, double x, double y, double t, bool health) {
    final bob = math.sin(t * 5) * 2.4;
    _fill.shader = Gradient.radial(Offset(x, y + bob), 22, <Color>[
      health ? const Color(0x66FF7A6E) : const Color(0x6666A8FF),
      const Color(0x00FFFFFF),
    ]);
    c.drawCircle(Offset(x, y + bob), 22, _fill);
    _fill.shader = null;
    _fill.color = const Color(0xF2F2F6F9);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y + bob), width: 20, height: 20),
        const Radius.circular(4),
      ),
      _fill,
    );
    _fill.color = health ? const Color(0xFFE0524B) : const Color(0xFF3F7FB5);
    if (health) {
      c.drawRect(Rect.fromCenter(center: Offset(x, y + bob), width: 5, height: 13), _fill);
      c.drawRect(Rect.fromCenter(center: Offset(x, y + bob), width: 13, height: 5), _fill);
    } else {
      c.drawRect(Rect.fromCenter(center: Offset(x, y + bob - 1), width: 12, height: 7), _fill);
      c.drawRect(Rect.fromCenter(center: Offset(x, y + bob + 5), width: 6, height: 5), _fill);
    }
  }
}
