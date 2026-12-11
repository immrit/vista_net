import 'package:flutter/material.dart';

class AppTheme {
  // Primary VistaNet emerald & deep teal palette
  static const Color snappPrimary = Color(0xFF10B981); // Emerald 500
  static const Color snappSecondary = Color(0xFF047857); // Emerald 700
  static const Color snappAccent = Color(0xFF34D399); // Emerald 400
  static const Color snappPrimaryLight = Color(0xFFECFDF5); // Emerald 50
  static const Color deepForest = Color(0xFF064E3B); // Emerald 900

  // Neutral surfaces & text (Light)
  static const Color snappDark = Color(0xFF111827);
  static const Color snappGray = Color(0xFF6B7280);
  static const Color snappLightGray = Color(0xFFF4F7F6); // Warm soft mist
  static const Color cardBorderLight = Color(0xFFE5ECE9);

  // Neutral surfaces & text (Dark)
  static const Color darkBackground = Color(0xFF0D1412);
  static const Color darkSurface = Color(0xFF15201D);
  static const Color darkSurfaceElevated = Color(0xFF1C2A26);
  static const Color darkBorder = Color(0xFF283A34);
  static const Color darkTextPrimary = Color(0xFFF3F6F5);
  static const Color darkTextSecondary = Color(0xFF9CA8A4);

  // Supporting multi-accent colors so screens feel vibrant, not monotonous
  static const Color accentBlue = Color(0xFF3B82F6);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentViolet = Color(0xFF8B5CF6);
  static const Color accentCyan = Color(0xFF0EA5E9);
  static const Color accentRose = Color(0xFFF43F5E);

  // Semantic colors
  static const Color successColor = snappPrimary;
  static const Color warningColor = accentAmber;
  static const Color errorColor = Color(0xFFEF4444);
  static const Color infoColor = accentCyan;

  static const String persianFont = 'Vazir';

  /// Category-aware pastel accent color based on index or title keywords.
  static Color categoryAccent(int index, [String? title]) {
    final t = (title ?? '').trim();
    if (t.contains('خودرو') || t.contains('ترافیک') || t.contains('پلاک')) {
      return accentBlue;
    }
    if (t.contains('قضایی') || t.contains('ثنا') || t.contains('حقوق')) {
      return accentViolet;
    }
    if (t.contains('دانشگاه') || t.contains('آموزش') || t.contains('کنکور')) {
      return accentAmber;
    }
    if (t.contains('بیمه') || t.contains('تامین') || t.contains('بانک')) {
      return accentCyan;
    }
    if (t.contains('یارانه') || t.contains('مسکن') || t.contains('تایپ')) {
      return snappPrimary;
    }
    const palette = [
      snappPrimary,
      accentBlue,
      accentAmber,
      accentViolet,
      accentCyan,
      accentRose,
    ];
    return palette[index % palette.length];
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color surfaceCard(BuildContext context) =>
      isDark(context) ? darkSurface : Colors.white;

  static Color surfaceSubtle(BuildContext context) =>
      isDark(context) ? darkSurfaceElevated : const Color(0xFFF0F5F3);

  static Color borderSubtle(BuildContext context) =>
      isDark(context) ? darkBorder : cardBorderLight;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : snappDark;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : snappGray;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: persianFont,
      scaffoldBackgroundColor: snappLightGray,
      colorScheme: const ColorScheme.light(
        primary: snappPrimary,
        secondary: snappSecondary,
        tertiary: accentCyan,
        surface: Colors.white,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: snappDark,
        error: errorColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: snappPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: persianFont,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: snappPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: persianFont,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: snappSecondary,
          textStyle: const TextStyle(
            fontFamily: persianFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: cardBorderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: cardBorderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: snappPrimary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: errorColor, width: 1.5),
        ),
        labelStyle: const TextStyle(fontFamily: persianFont, color: snappGray),
        hintStyle: const TextStyle(
          fontFamily: persianFont,
          color: Color(0xFF9CA3AF),
          fontSize: 13,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: cardBorderLight),
        ),
        color: Colors.white,
      ),
      dividerTheme: const DividerThemeData(
        color: cardBorderLight,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: snackBarTheme,
      textTheme: _buildTextTheme(snappDark, snappGray),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: persianFont,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: snappPrimary,
        secondary: snappAccent,
        tertiary: accentCyan,
        surface: darkSurface,
        onPrimary: Colors.white,
        onSecondary: darkBackground,
        onSurface: darkTextPrimary,
        error: errorColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: persianFont,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: darkTextPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: snappPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: persianFont,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: snappAccent,
          textStyle: const TextStyle(
            fontFamily: persianFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: snappAccent, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: errorColor, width: 1.5),
        ),
        labelStyle: const TextStyle(
          fontFamily: persianFont,
          color: darkTextSecondary,
        ),
        hintStyle: const TextStyle(
          fontFamily: persianFont,
          color: darkTextSecondary,
          fontSize: 13,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: darkBorder),
        ),
        color: darkSurface,
      ),
      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: darkSurfaceElevated,
        contentTextStyle: TextStyle(
          fontFamily: persianFont,
          color: darkTextPrimary,
        ),
        actionTextColor: snappAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      textTheme: _buildTextTheme(darkTextPrimary, darkTextSecondary),
    );
  }

  static TextTheme _buildTextTheme(Color primaryText, Color secondaryText) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: persianFont,
        fontSize: 30,
        fontWeight: FontWeight.bold,
        color: primaryText,
        height: 1.35,
      ),
      displayMedium: TextStyle(
        fontFamily: persianFont,
        fontSize: 26,
        fontWeight: FontWeight.bold,
        color: primaryText,
        height: 1.35,
      ),
      displaySmall: TextStyle(
        fontFamily: persianFont,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: primaryText,
        height: 1.35,
      ),
      headlineLarge: TextStyle(
        fontFamily: persianFont,
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: primaryText,
        height: 1.4,
      ),
      headlineMedium: TextStyle(
        fontFamily: persianFont,
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: primaryText,
        height: 1.4,
      ),
      headlineSmall: TextStyle(
        fontFamily: persianFont,
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: primaryText,
        height: 1.4,
      ),
      titleLarge: TextStyle(
        fontFamily: persianFont,
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: persianFont,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: primaryText,
      ),
      titleSmall: TextStyle(
        fontFamily: persianFont,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: primaryText,
      ),
      bodyLarge: TextStyle(
        fontFamily: persianFont,
        fontSize: 15,
        fontWeight: FontWeight.normal,
        color: primaryText,
        height: 1.6,
      ),
      bodyMedium: TextStyle(
        fontFamily: persianFont,
        fontSize: 13.5,
        fontWeight: FontWeight.normal,
        color: primaryText,
        height: 1.55,
      ),
      bodySmall: TextStyle(
        fontFamily: persianFont,
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: secondaryText,
        height: 1.5,
      ),
      labelLarge: TextStyle(
        fontFamily: persianFont,
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: persianFont,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: secondaryText,
      ),
      labelSmall: TextStyle(
        fontFamily: persianFont,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        color: secondaryText,
      ),
    );
  }

  static SnackBarThemeData get snackBarTheme {
    return const SnackBarThemeData(
      backgroundColor: snappDark,
      contentTextStyle: TextStyle(fontFamily: persianFont, color: Colors.white),
      actionTextColor: snappAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
    );
  }
}
