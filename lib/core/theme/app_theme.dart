import 'package:flutter/material.dart';

/// Centralized design tokens and cinema-inspired Material 3 [ThemeData]
/// for the application.
class AppTheme {
  const AppTheme._();

  // Cinema Dark Palette
  static const Color primaryGold = Color(0xFFF59E0B);
  static const Color primaryGoldContainer = Color(0xFF78350F);
  static const Color secondaryCrimson = Color(0xFFE11D48);
  static const Color secondaryCrimsonContainer = Color(0xFF881337);
  static const Color darkBackground = Color(0xFF0B0F19);
  static const Color darkSurface = Color(0xFF161E2E);
  static const Color darkSurfaceCard = Color(0xFF1E293B);
  static const Color darkSurfaceMuted = Color(0xFF334155);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkError = Color(0xFFEF4444);
  static const Color darkErrorContainer = Color(0xFF7F1D1D);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Light Fallback Palette
  static const Color primaryColor = Color(0xFF1D4ED8);
  static const Color primaryContainerColor = Color(0xFFDBEAFE);
  static const Color secondaryColor = Color(0xFF0F766E);
  static const Color secondaryContainerColor = Color(0xFFCCFBF1);
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color surfaceMutedColor = Color(0xFFF1F5F9);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color errorColor = Color(0xFFDC2626);
  static const Color errorContainerColor = Color(0xFFFEE2E2);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);

  static const ColorScheme darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: primaryGold,
    onPrimary: Color(0xFF0F172A),
    primaryContainer: primaryGoldContainer,
    onPrimaryContainer: Color(0xFFFDE68A),
    secondary: secondaryCrimson,
    onSecondary: Colors.white,
    secondaryContainer: secondaryCrimsonContainer,
    onSecondaryContainer: Color(0xFFFECDD3),
    error: darkError,
    onError: Colors.white,
    errorContainer: darkErrorContainer,
    onErrorContainer: Color(0xFFFEE2E2),
    surface: darkSurface,
    onSurface: darkTextPrimary,
    surfaceContainerHighest: darkSurfaceCard,
    onSurfaceVariant: darkTextSecondary,
    outline: darkBorder,
    outlineVariant: Color(0xFF475569),
  );

  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: primaryColor,
    onPrimary: Colors.white,
    primaryContainer: primaryContainerColor,
    onPrimaryContainer: Color(0xFF1E3A8A),
    secondary: secondaryColor,
    onSecondary: Colors.white,
    secondaryContainer: secondaryContainerColor,
    onSecondaryContainer: Color(0xFF134E4A),
    error: errorColor,
    onError: Colors.white,
    errorContainer: errorContainerColor,
    onErrorContainer: Color(0xFF7F1D1D),
    surface: surfaceColor,
    onSurface: textPrimary,
    surfaceContainerHighest: surfaceMutedColor,
    onSurfaceVariant: textSecondary,
    outline: borderColor,
    outlineVariant: Color(0xFFCBD5E1),
  );

  static const TextTheme darkTextTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      height: 1.2,
      color: darkTextPrimary,
    ),
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.25,
      height: 1.25,
      color: darkTextPrimary,
    ),
    headlineSmall: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: darkTextPrimary,
    ),
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: darkTextPrimary,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.4,
      color: darkTextPrimary,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
      color: darkTextPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.5,
      color: darkTextPrimary,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.5,
      color: darkTextSecondary,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: darkTextSecondary,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      color: darkTextPrimary,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: darkTextSecondary,
    ),
  );

  static ThemeData get darkTheme {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: darkBorder),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: darkColorScheme,
      scaffoldBackgroundColor: darkBackground,
      textTheme: darkTextTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkSurfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: darkTextTheme.bodyMedium,
        labelStyle: darkTextTheme.bodyMedium?.copyWith(color: darkTextPrimary),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: primaryGold, width: 1.5),
        ),
        errorBorder: border.copyWith(
          borderSide: const BorderSide(color: darkError),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: const BorderSide(color: darkError, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGold,
          foregroundColor: const Color(0xFF0F172A),
          textStyle: darkTextTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryGold,
          foregroundColor: const Color(0xFF0F172A),
          textStyle: darkTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGold,
          side: const BorderSide(color: darkBorder),
          textStyle: darkTextTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkSurfaceCard,
        selectedColor: primaryGoldContainer,
        labelStyle: darkTextTheme.labelMedium,
        side: const BorderSide(color: darkBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData get lightTheme => darkTheme;
}
