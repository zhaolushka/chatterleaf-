import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/mood.dart';

/// Tamyr design tokens — taken from the GreenHouse Figma mockups:
/// mint background, white rounded cards, leaf-green buttons.
class AppColors {
  static const background = Color(0xFFF2F7F0); // mint
  static const ink = Color(0xFF1E2A1E);
  static const muted = Color(0xFF6E7B6C);
  static const black = Color(0xFF2F6B35); // dark leaf green: dark cards, chat bubbles
  static const primary = Color(0xFF5E9C58); // buttons, active tab, selected pill
  static const lime = Color(0xFFD6EBD0); // soft green accent
  static const limeDark = Color(0xFF5E9C58); // switch "on"
  static const red = Color(0xFFE0352B);
  static const yellow = Color(0xFFF2A23A);
  static const green = Color(0xFF5E9C58);
  static const sky = Color(0xFF3D8FE0);
  static const field = Color(0xFFEFF6EC);
  static const track = Color(0xFFE3EDE0);
  static const border = Color(0xFFCBE0C6);

  /// Soft tint of each plant (behind its face). Cards themselves are white, as in Figma.
  static Color pastel(String cropKey) => switch (cropKey) {
        'tomato' => const Color(0xFFFDEDE9),
        'cucumber' => const Color(0xFFE8F4E5),
        'strawberry' => const Color(0xFFFCEBF0),
        _ => const Color(0xFFEEF5E4),
      };

  /// Glow behind the character.
  static Color glow(String cropKey) => switch (cropKey) {
        'tomato' => const Color(0xFFFFC9BE),
        'cucumber' => const Color(0xFFBFE6B8),
        'strawberry' => const Color(0xFFFFC4D3),
        _ => const Color(0xFFD6EBAE),
      };

  static Color forMood(Mood m) => switch (m) {
        Mood.happy => green,
        Mood.hot => red,
        Mood.cold => sky,
        Mood.thirsty => yellow,
        Mood.sleepy => muted,
      };

  static const softShadow = [
    BoxShadow(color: Color(0x0F1E2A1E), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x1A1E2A1E), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.green,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.lime,
      onSecondary: AppColors.ink,
      error: AppColors.red,
      surface: Colors.white,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: AppColors.background,
  );

  // google_fonts' TextTheme helpers target flutter/material types, so fonts are applied per style.
  TextStyle n(TextStyle? s, FontWeight w) => GoogleFonts.inter(textStyle: s, fontWeight: figmaWeight(w));
  final t = base.textTheme;
  final text = t.copyWith(
    displayLarge: n(t.displayLarge, FontWeight.w900),
    displayMedium: n(t.displayMedium, FontWeight.w900),
    displaySmall: n(t.displaySmall, FontWeight.w900),
    headlineLarge: n(t.headlineLarge, FontWeight.w900),
    headlineMedium: n(t.headlineMedium, FontWeight.w900),
    headlineSmall: n(t.headlineSmall, FontWeight.w900),
    titleLarge: n(t.titleLarge, FontWeight.w900),
    titleMedium: n(t.titleMedium, FontWeight.w800),
    titleSmall: n(t.titleSmall, FontWeight.w800),
    bodyLarge: n(t.bodyLarge, FontWeight.w600),
    bodyMedium: n(t.bodyMedium, FontWeight.w600),
    bodySmall: n(t.bodySmall, FontWeight.w600),
    labelLarge: n(t.labelLarge, FontWeight.w800),
    labelMedium: n(t.labelMedium, FontWeight.w800),
    labelSmall: n(t.labelSmall, FontWeight.w800),
  );

  return base.copyWith(
    textTheme: text.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    appBarTheme: const AppBarTheme(backgroundColor: AppColors.background, foregroundColor: AppColors.ink, elevation: 0),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.black,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentTextStyle: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 15),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
  );
}

/// Figma uses Inter with calmer weights than the old Nunito design:
/// black/extra-bold become bold, bold becomes semi-bold.
FontWeight figmaWeight(FontWeight w) {
  if (w.value >= 800) return FontWeight.w700;
  if (w.value >= 700) return FontWeight.w600;
  if (w.value >= 600) return FontWeight.w500;
  return w;
}

/// Text style used across screens. The name stays from the first version;
/// the font is now Inter, as in the Figma mockups.
TextStyle nunito(double size, FontWeight weight, {Color color = AppColors.ink, double? height, double? spacing}) =>
    GoogleFonts.inter(fontSize: size, fontWeight: figmaWeight(weight), color: color, height: height, letterSpacing: spacing);
