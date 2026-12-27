import 'package:material_ui/material_ui.dart';

class SnapSenseTheme {
  const SnapSenseTheme._();

  // Palette mirrors SnapSense AI web app & Kotlin theme (#3949AB / #00796B).
  static const Color _lightPrimary = Color(0xFF3949AB);
  static const Color _lightPrimaryContainer = Color(0xFFE8EAF6);
  static const Color _lightSecondary = Color(0xFF00796B);
  static const Color _lightSecondaryContainer = Color(0xFFE0F2F1);
  static const Color _lightBg = Color(0xFFF5F7FC);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightBorder = Color(0xFFDFE4F0);
  static const Color _lightError = Color(0xFFB3261E);

  static const Color _darkPrimary = Color(0xFF9FA8FF);
  static const Color _darkPrimaryContainer = Color(0xFF242D5A);
  static const Color _darkSecondary = Color(0xFF80CBC4);
  static const Color _darkSecondaryContainer = Color(0xFF133834);
  static const Color _darkBg = Color(0xFF0F131A);
  static const Color _darkSurface = Color(0xFF171C26);
  static const Color _darkBorder = Color(0xFF2A3242);
  static const Color _darkError = Color(0xFFF28B82);

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: _lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: _lightPrimaryContainer,
      onPrimaryContainer: Color(0xFF1A237E),
      secondary: _lightSecondary,
      onSecondary: Colors.white,
      secondaryContainer: _lightSecondaryContainer,
      onSecondaryContainer: Color(0xFF003D33),
      surface: _lightSurface,
      onSurface: Color(0xFF161B26),
      onSurfaceVariant: Color(0xFF5A6378),
      outlineVariant: _lightBorder,
      error: _lightError,
      errorContainer: Color(0xFFFDECEA),
      onErrorContainer: Color(0xFF7F1D17),
    );
    return _buildTheme(scheme, _lightBg, _lightBorder);
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: _darkPrimary,
      onPrimary: Color(0xFF131936),
      primaryContainer: _darkPrimaryContainer,
      onPrimaryContainer: Color(0xFFE0E4FF),
      secondary: _darkSecondary,
      onSecondary: Color(0xFF00201C),
      secondaryContainer: _darkSecondaryContainer,
      onSecondaryContainer: Color(0xFFCFF5F1),
      surface: _darkSurface,
      onSurface: Color(0xFFEAEEF7),
      onSurfaceVariant: Color(0xFFA7B0C4),
      outlineVariant: _darkBorder,
      error: _darkError,
      errorContainer: Color(0xFF3B1C1A),
      onErrorContainer: Color(0xFFFFDAD6),
    );
    return _buildTheme(scheme, _darkBg, _darkBorder);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme,
    Color scaffoldBg,
    Color borderColor,
  ) {
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: borderColor),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarThemeData(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: rounded,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scaffoldBg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
      ),
    );
  }
}
