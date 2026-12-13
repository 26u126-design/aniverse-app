import 'package:flutter/material.dart';

/// Unified AniVerse v2 design system:
/// - Display / Heading font: Poppins (bundled in lib/assets/fonts)
/// - Body / UI font: Inter (bundled in lib/assets/fonts)
class AniVerseTheme {
  AniVerseTheme._();

  static const Color bg = Color(0xFF07070D);
  static const Color surface = Color(0xFF11111D);
  static const Color card = Color(0xFF161626);
  static const Color cardElevated = Color(0xFF1D1D32);
  static const Color primary = Color(0xFF8B5CF6);
  static const Color pink = Color(0xFFEC4899);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color textMain = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF9AA0B8);
  static const Color border = Color(0x18FFFFFF);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, pink],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const String displayFont = 'Poppins';
  static const String bodyFont = 'Inter';

  static TextTheme buildTextTheme() {
    return const TextTheme(
      displayLarge: TextStyle(fontFamily: displayFont, fontWeight: FontWeight.w700, color: textMain),
      displayMedium: TextStyle(fontFamily: displayFont, fontWeight: FontWeight.w700, color: textMain),
      headlineLarge: TextStyle(fontFamily: displayFont, fontWeight: FontWeight.w700, color: textMain),
      headlineMedium: TextStyle(fontFamily: displayFont, fontWeight: FontWeight.w700, color: textMain),
      headlineSmall: TextStyle(fontFamily: displayFont, fontWeight: FontWeight.w600, color: textMain),
      titleLarge: TextStyle(fontFamily: displayFont, fontWeight: FontWeight.w700, color: textMain),
      titleMedium: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w700, color: textMain),
      titleSmall: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w600, color: textMain),
      bodyLarge: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w500, color: textMain),
      bodyMedium: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w500, color: textMain),
      bodySmall: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w400, color: textMuted),
      labelLarge: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w700, color: textMain),
      labelMedium: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w600, color: textMain),
      labelSmall: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w600, color: textMuted),
    );
  }

  static ThemeData buildThemeData({bool isDark = true, Color? seedColor, Color? scaffoldBg}) {
    final bgCol = scaffoldBg ?? (isDark ? bg : const Color(0xFFF8FAFC));
    final surfCol = isDark ? surface : Colors.white;
    final cardCol = isDark ? card : Colors.white;
    final mainText = isDark ? textMain : const Color(0xFF0F172A);

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      fontFamily: bodyFont,
      scaffoldBackgroundColor: bgCol,
      textTheme: isDark ? buildTextTheme() : ThemeData.light().textTheme.apply(fontFamily: bodyFont, bodyColor: mainText),
      colorScheme: ColorScheme.fromSeed(
        brightness: isDark ? Brightness.dark : Brightness.light,
        seedColor: seedColor ?? primary,
        surface: surfCol,
      ),
      cardTheme: CardThemeData(
        color: cardCol,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bgCol,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: mainText,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? card : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfCol,
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(fontFamily: bodyFont, fontSize: 12, fontWeight: FontWeight.w600, color: mainText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfCol,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.4),
        ),
      ),
      iconTheme: IconThemeData(color: mainText),
    );
  }
}
