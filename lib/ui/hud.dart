import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/renderer.dart';
import 'theme.dart';

/// Health, score, wave, ammo, the minimap and the pause button.
class HudLayer extends StatelessWidget {
  const HudLayer({super.key, required this.engine, required this.onPause});

  final GameEngine engine;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final p = engine.player;
    final hpRatio = (p.hp / p.maxHp).clamp(0.0, 1.0);
    return IgnorePointer(
      ignoring: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Stack(
          children: <Widget>[
            Align(
              alignment: Alignment.topLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  HealthBar(ratio: hpRatio, hp: p.hp, maxHp: p.maxHp),
                  const SizedBox(height: 7),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      HudChip(
                        key: const Key('score-text'),
                        icon: Icons.star_rounded,
                        text: 'النقاط: ${engine.score}',
                        color: HarbColors.gold,
                      ),
                      const SizedBox(width: 7),
                      HudChip(
                        key: const Key('wave-text'),
                        icon: Icons.waves_rounded,
                        text: 'الموجة: ${math.max(1, engine.wave)}',
                        color: HarbColors.accent,
                      ),
                      const SizedBox(width: 7),
                      HudChip(
                        key: const Key('kills-text'),
                        icon: Icons.gps_fixed_rounded,
                        text: '${engine.kills}',
                        color: HarbColors.muted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PauseButton(onPressed: onPause),
                  const SizedBox(width: 8),
                  MinimapBox(engine: engine),
                ],
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HealthBar extends StatelessWidget {
  const HealthBar({super.key, required this.ratio, required this.hp, required this.maxHp});

  final double ratio;
  final double hp;
  final double maxHp;

  @override
  Widget build(BuildContext context) {
    final low = ratio < 0.34;
    return Container(
      width: 178,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xCC0A0E12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x33FFFFFF), width: 1.4),
      ),
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: SizedBox(
              height: 16,
              width: double.infinity,
              child: Stack(
                children: <Widget>[
                  const ColoredBox(color: Color(0xFF2A1414), child: SizedBox.expand()),
                  FractionallySizedBox(
                    widthFactor: ratio,
                    alignment: AlignmentDirectional.centerStart,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: low
                              ? const <Color>[Color(0xFFE0524B), Color(0xFFFF8A7A)]
                              : const <Color>[Color(0xFF4BE08A), Color(0xFF8EF0A8)],
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            '${hp.round()} / ${maxHp.round()}',
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              fontFamily: HarbTheme.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Color(0xF2FFFFFF),
              shadows: <Shadow>[Shadow(color: Color(0xCC000000), blurRadius: 3)],
            ),
          ),
        ],
      ),
    );
  }
}

class HudChip extends StatelessWidget {
  const HudChip({super.key, required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xCC0A0E12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(text, style: HarbTheme.chip),
        ],
      ),
    );
  }
}

class PauseButton extends StatelessWidget {
  const PauseButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('pause-button'),
      color: const Color(0xCC0A0E12),
      shape: const CircleBorder(side: BorderSide(color: Color(0x33FFFFFF))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.pause_rounded, size: 22, color: HarbColors.text),
        ),
      ),
    );
  }
}

class MinimapBox extends StatelessWidget {
  const MinimapBox({super.key, required this.engine, this.size = 108});

  final GameEngine engine;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x40FFFFFF), width: 1.6),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x66000000), blurRadius: 8)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: CustomPaint(painter: MinimapPainter(engine)),
      ),
    );
  }
}

/// Virtual stick. Reports a normalised vector while a finger is held on it.
class Joystick extends StatefulWidget {
  const Joystick({super.key, required this.onChanged, this.size = 150});

  final void Function(double x, double y, bool active) onChanged;
  final double size;

  @override
  State<Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<Joystick> {
  int? _pointer;
  Offset _knob = Offset.zero;

  double get _radius => widget.size / 2 - 26;

  void _handle(Offset local, Offset center) {
    var d = local - center;
    final len = d.distance;
    if (len > _radius) d = d * (_radius / len);
    final mag = (d.distance / _radius).clamp(0.0, 1.0);
    final nx = d.distance == 0 ? 0.0 : d.dx / d.distance;
    final ny = d.distance == 0 ? 0.0 : d.dy / d.distance;
    setState(() => _knob = d);
    widget.onChanged(nx * mag, ny * mag, true);
  }

  void _release() {
    setState(() => _knob = Offset.zero);
    widget.onChanged(0, 0, false);
  }

  @override
  Widget build(BuildContext context) {
    final centre = Offset(widget.size / 2, widget.size / 2);
    return Listener(
      onPointerDown: (event) {
        _pointer = event.pointer;
        _handle(event.localPosition, centre);
      },
      onPointerMove: (event) {
        if (_pointer == event.pointer) _handle(event.localPosition, centre);
      },
      onPointerUp: (event) {
        if (_pointer == event.pointer) {
          _pointer = null;
          _release();
        }
      },
      onPointerCancel: (event) {
        if (_pointer == event.pointer) {
          _pointer = null;
          _release();
        }
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x400A0E12),
          border: Border.all(color: const Color(0x33FFFFFF), width: 2),
          boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x4D000000), blurRadius: 12)],
        ),
        child: Stack(
          children: <Widget>[
            Center(
              child: Icon(
                Icons.control_camera_rounded,
                size: widget.size * 0.42,
                color: const Color(0x1FFFFFFF),
              ),
            ),
            Center(
              child: Transform.translate(
                offset: _knob,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: Alignment(-0.35, -0.4),
                      colors: <Color>[Color(0xB3FFFFFF), Color(0x738CAABE)],
                    ),
                    boxShadow: <BoxShadow>[BoxShadow(color: Color(0x59000000), blurRadius: 8)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The action pad: fire, grenade, reload.
class ActionPad extends StatelessWidget {
  const ActionPad({super.key, required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final p = engine.player;
    final reloading = p.reloadT > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AmmoChip(engine: engine),
                const SizedBox(height: 6),
                HoldButton(
                  key: const Key('fire-button'),
                  label: 'نار',
                  size: 104,
                  colors: const <Color>[Color(0xFFE8584C), Color(0xFFA52C25)],
                  onDown: () => engine.setFiring(true),
                  onUp: () => engine.setFiring(false),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                HoldButton(
                  key: const Key('grenade-button'),
                  label: 'قنبلة',
                  size: 68,
                  colors: const <Color>[Color(0xFFC8A13A), Color(0xFF7D6018)],
                  cooldown: engine.player.nadeCd / GameEngine.grenadeCooldown,
                  onDown: engine.requestGrenade,
                ),
                const SizedBox(height: 10),
                HoldButton(
                  key: const Key('reload-button'),
                  label: reloading ? '···' : 'تعبئة',
                  size: 68,
                  colors: const <Color>[Color(0xFF3F7FB5), Color(0xFF22496B)],
                  cooldown: reloading ? p.reloadT : 0,
                  onDown: engine.requestReload,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class AmmoChip extends StatelessWidget {
  const AmmoChip({super.key, required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final p = engine.player;
    final text = p.reloadT > 0 ? '··· / ${p.mag}' : '${p.ammo} / ${p.mag}';
    return Container(
      key: const Key('ammo-text'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xD90A0E12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        style: const TextStyle(
          fontFamily: HarbTheme.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w900,
          color: HarbColors.text,
        ),
      ),
    );
  }
}

/// A round button that reports press-down and press-up, with an optional
/// cooldown arc.
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.label,
    required this.size,
    required this.colors,
    required this.onDown,
    this.onUp,
    this.cooldown = 0,
  });

  final String label;
  final double size;
  final List<Color> colors;
  final VoidCallback onDown;
  final VoidCallback? onUp;
  final double cooldown;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final cool = widget.cooldown.clamp(0.0, 1.0);
    return Listener(
      onPointerDown: (event) {
        setState(() => _down = true);
        widget.onDown();
      },
      onPointerUp: (event) {
        setState(() => _down = false);
        widget.onUp?.call();
      },
      onPointerCancel: (event) {
        setState(() => _down = false);
        widget.onUp?.call();
      },
      child: AnimatedScale(
        scale: _down ? 0.94 : 1,
        duration: const Duration(milliseconds: 70),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.4, -0.45),
                    colors: <Color>[
                      Color.lerp(widget.colors[0], Colors.white, 0.22)!,
                      widget.colors[0],
                      widget.colors[1],
                    ],
                  ),
                  border: Border.all(color: const Color(0x59FFFFFF), width: 2),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(color: Color(0x73000000), blurRadius: 14, offset: Offset(0, 5)),
                  ],
                ),
              ),
              if (cool > 0.001)
                Positioned.fill(
                  child: CustomPaint(painter: CooldownPainter(cool)),
                ),
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: HarbTheme.fontFamily,
                  fontSize: widget.size * 0.2,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFFFFFFF),
                  shadows: const <Shadow>[Shadow(color: Color(0x99000000), blurRadius: 4)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CooldownPainter extends CustomPainter {
  CooldownPainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final centre = rect.center;
    final radius = size.width / 2 - 2;
    final paint = Paint()
      ..color = const Color(0x8C000000)
      ..style = PaintingStyle.fill;
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: radius),
      -math.pi / 2,
      math.pi * 2 * value,
      true,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CooldownPainter oldDelegate) => oldDelegate.value != value;
}
