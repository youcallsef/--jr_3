import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../game/renderer.dart';
import 'hud.dart';
import 'theme.dart';

/// The playable screen: canvas, HUD, stick, action pad and the overlays.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.engine});

  final GameEngine engine;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1000000.0;
    _last = elapsed;
    if (dt <= 0) return;
    widget.engine.update(dt.clamp(0.0, 0.05));
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = widget.engine;
    return AnimatedBuilder(
      animation: engine,
      builder: (BuildContext context, Widget? child) {
        final over = engine.mode == GameMode.gameOver;
        final paused = engine.mode == GameMode.paused;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const ColoredBox(color: HarbColors.bg),
            RepaintBoundary(child: CustomPaint(painter: GamePainter(engine))),
            HudLayer(engine: engine, onPause: engine.pause),
            Positioned(
              left: 18,
              bottom: 18,
              child: Joystick(
                key: const Key('joystick'),
                onChanged: (double x, double y, bool active) =>
                    engine.setStick(x, y, active: active),
              ),
            ),
            Positioned(
              right: 18,
              bottom: 18,
              child: ActionPad(engine: engine),
            ),
            if (paused) _PauseOverlay(engine: engine),
            if (over) _GameOverOverlay(engine: engine),
          ],
        );
      },
    );
  }
}

class _OverlayScrim extends StatelessWidget {
  const _OverlayScrim({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xCC06090C),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(18),
      child: child,
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      decoration: BoxDecoration(
        color: const Color(0xF2111619),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x2EFFFFFF)),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x8C000000), blurRadius: 26, offset: Offset(0, 10)),
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[child]),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: primary ? null : const Color(0x1FFFFFFF),
          gradient: primary
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xFF8CF2B4), HarbColors.accentDeep],
                )
              : null,
          border: primary ? null : Border.all(color: const Color(0x33FFFFFF)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: HarbTheme.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: primary ? const Color(0xFF08150F) : HarbColors.text,
          ),
        ),
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _Card(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(
              'انتهت اللعبة',
              style: TextStyle(
                fontFamily: HarbTheme.fontFamily,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: HarbColors.danger,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'وصلت للموجة ${engine.wave} وقتلت ${engine.kills} من الأعداء.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: HarbTheme.fontFamily,
                fontSize: 14,
                height: 1.5,
                color: HarbColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'النقاط: ${engine.score}',
              style: const TextStyle(
                fontFamily: HarbTheme.fontFamily,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: HarbColors.gold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _PillButton(
                  key: const Key('restart-button'),
                  label: 'العب تاني',
                  primary: true,
                  onPressed: engine.restart,
                ),
                const SizedBox(width: 10),
                _PillButton(
                  label: 'الأساسيات',
                  onPressed: engine.showWelcome,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _Card(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(
              'واقف شوية',
              style: TextStyle(
                fontFamily: HarbTheme.fontFamily,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: HarbColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'النقاط: ${engine.score}   •   الموجة: ${engine.wave}',
              style: const TextStyle(
                fontFamily: HarbTheme.fontFamily,
                fontSize: 13,
                color: HarbColors.muted,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _PillButton(
                  key: const Key('resume-button'),
                  label: 'استكمال',
                  primary: true,
                  onPressed: engine.resume,
                ),
                const SizedBox(width: 10),
                _PillButton(label: 'من الأول', onPressed: engine.restart),
                const SizedBox(width: 10),
                _PillButton(label: 'الأساسيات', onPressed: engine.showWelcome),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
