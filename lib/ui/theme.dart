import 'package:material_ui/material_ui.dart';

/// Palette and shared text styles for the game UI.
class HarbColors {
  static const Color bg = Color(0xFF0B0E11);
  static const Color panel = Color(0xE60F1418);
  static const Color panelSoft = Color(0xCC161C22);
  static const Color accent = Color(0xFF7EF0A8);
  static const Color accentDeep = Color(0xFF3FBF78);
  static const Color gold = Color(0xFFFFD36B);
  static const Color danger = Color(0xFFE0524B);
  static const Color text = Color(0xFFEEF3F7);
  static const Color muted = Color(0xFF9DAAB6);
  static const Color steel = Color(0xFF3F7FB5);
  static const Color brass = Color(0xFFC8A13A);
}

class HarbTheme {
  static const String fontFamily = 'Tajawal';

  static ThemeData build() {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: fontFamily);
    return base.copyWith(
      scaffoldBackgroundColor: HarbColors.bg,
      colorScheme: base.colorScheme.copyWith(
        primary: HarbColors.accent,
        secondary: HarbColors.gold,
        surface: HarbColors.panel,
        onSurface: HarbColors.text,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: HarbColors.text,
        displayColor: HarbColors.text,
      ),
    );
  }

  static const TextStyle chip = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: HarbColors.text,
    height: 1.1,
  );

  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 34,
    fontWeight: FontWeight.w900,
    color: HarbColors.text,
    height: 1.1,
  );
}
