import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/renderer.dart';
import 'theme.dart';

/// First-run screen: explains the basics, then a big ابدأ button.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.engine});

  final GameEngine engine;

  static const List<(IconData, String)> basics = <(IconData, String)>[
    (Icons.gamepad_rounded, 'العصا الشمال: حرّك بيها في المدينة'),
    (Icons.my_location_rounded, 'نار: بيضرب لوحده على أقرب عدو'),
    (Icons.autorenew_rounded, 'تعبئة: بتملّي المخزن، وبتشتغل لوحدها لو خلص'),
    (Icons.local_fire_department_rounded, 'قنبلة: انفجار حواليك، بتبرد في ٧ ثواني'),
    (Icons.waves_rounded, 'الموجات: كل موجة أعداء أكتر وأقوى، اصمد'),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        RepaintBoundary(child: CustomPaint(painter: GamePainter(engine))),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xA60B0E11), Color(0xE60B0E11)],
            ),
          ),
          child: SizedBox.expand(),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                final compact = c.maxHeight < 400;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      flex: 5,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            'حرب',
                            style: HarbTheme.title.copyWith(
                              fontSize: compact ? 44 : 58,
                              color: HarbColors.gold,
                              shadows: const <Shadow>[
                                Shadow(color: Color(0x99000000), blurRadius: 14, offset: Offset(0, 4)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'لعبة حرب 2D',
                            style: TextStyle(
                              fontFamily: HarbTheme.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: HarbColors.muted,
                            ),
                          ),
                          SizedBox(height: compact ? 14 : 22),
                          _StartButton(onPressed: engine.startGame),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      flex: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: HarbColors.panel,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0x26FFFFFF)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'الأساسيات',
                              style: TextStyle(
                                fontFamily: HarbTheme.fontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: HarbColors.text,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final (icon, text) in basics)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0x1FFFFFFF),
                                      ),
                                      child: Icon(icon, size: 14, color: HarbColors.accent),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        text,
                                        style: const TextStyle(
                                          fontFamily: HarbTheme.fontFamily,
                                          fontSize: 13.5,
                                          height: 1.35,
                                          fontWeight: FontWeight.w500,
                                          color: HarbColors.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _StartButton extends StatefulWidget {
  const _StartButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<_StartButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _down ? 0.97 : 1,
          duration: const Duration(milliseconds: 80),
          child: Container(
            key: const Key('start-button'),
            padding: const EdgeInsets.symmetric(horizontal: 54, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0xFF8CF2B4), HarbColors.accentDeep],
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(color: Color(0x663FBF78), blurRadius: 20, offset: Offset(0, 8)),
              ],
            ),
            child: const Text(
              'ابدأ',
              style: TextStyle(
                fontFamily: HarbTheme.fontFamily,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Color(0xFF08150F),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
