import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'game/engine.dart';
import 'game/models.dart';
import 'ui/game_screen.dart';
import 'ui/theme.dart';
import 'ui/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const HarbApp());
}

/// Root widget: shows the welcome screen first, then the game.
class HarbApp extends StatefulWidget {
  const HarbApp({super.key, this.engine});

  final GameEngine? engine;

  @override
  State<HarbApp> createState() => _HarbAppState();
}

class _HarbAppState extends State<HarbApp> {
  late final GameEngine _engine = widget.engine ?? GameEngine();

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'حرب',
      debugShowCheckedModeBanner: false,
      theme: HarbTheme.build(),
      builder: (BuildContext context, Widget? child) {
        // Material supplies the default text style; without it Flutter falls
        // back to its underlined debug text style.
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Material(color: HarbColors.bg, child: child ?? const SizedBox.shrink()),
        );
      },
      home: AnimatedBuilder(
        animation: _engine,
        builder: (BuildContext context, Widget? child) {
          if (_engine.mode == GameMode.welcome) {
            return WelcomeScreen(engine: _engine);
          }
          return GameScreen(engine: _engine);
        },
      ),
    );
  }
}
