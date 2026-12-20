import 'package:flutter/material.dart';

/// Sri Sathya Sai District Government Design Tokens (WCAG 2.2 AA verified).
/// Matches the official SSS District Navy + Saffron-Orange visual identity.
class AppColors {
  // Brand core
  static const navy = Color(0xFF0B2D5C);        // White text: 13.60:1 [AA]
  static const navyDark = Color(0xFF071F42);
  /// Decorative accent only — NEVER pair with white text (2.76:1 fails AA).
  static const orange = Color(0xFFF47920);
  static const orangeAction = Color(0xFFB54B06); // White text: 5.28:1 [AA] (sunlight-safe)
  static const orangeTab = Color(0xFFD95E0D);    // vs White UI: 3.78:1 [AA 1.4.11]
  static const orangeSoft = Color(0xFFFFF1E6);

  // Dark-surface text tokens (verified >= 7.99:1 on AppColors.navy)
  static const orangeOnDark = Color(0xFFFFB780);   // 7.99:1
  static const okOnDark = Color(0xFF9DF0B8);       // 10.10:1
  static const warnOnDark = Color(0xFFFFDE9C);     // 10.48:1
  static const criticalOnDark = Color(0xFFFFB4AB); // 8.01:1
  static const onDarkMuted = Color(0xFFE2E8F0);    // high contrast tagline on hero

  // Neutral surfaces & borders
  static const background = Color(0xFFF2F6FA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceTint = Color(0xFFEDF4FC);
  static const unitBg = Color(0xFFEEF3F8);
  static const borderSubtle = Color(0xFFDCE5EE); // Card hairline
  static const borderInput = Color(0xFF8596A9);  // vs White: 3.03:1 [AA 1.4.11]

  // Text hierarchy
  static const textPrimary = Color(0xFF0F223D);  // vs Canvas: 14.69:1 [AA]
  static const textSecondary = Color(0xFF4A5E75); // vs White: 6.67:1, Canvas: 6.14:1 [AA]

  // Semantic status ramps (all fg on bg verified >= 5.70:1 [AA])
  static const ok = Color(0xFF146C38);
  static const okBg = Color(0xFFEAF8F0);
  static const okBorder = Color(0xFFB7E4C7);

  static const warn = Color(0xFF9A4D00);
  static const warnBg = Color(0xFFFFF6E5);
  static const warnBorder = Color(0xFFFAD390);

  static const critical = Color(0xFFB42318);
  static const criticalBg = Color(0xFFFDEEEE);
  static const criticalBorder = Color(0xFFF5B7B1);

  static const info = Color(0xFF154B91);
  static const infoBg = Color(0xFFEDF4FC);
  static const infoBorder = Color(0xFFBDD4F2);

  static const review = Color(0xFF5B21B6);
  static const reviewBg = Color(0xFFF3EEFF);

  // Domain-specific chart & quick-action tiles (distinct from brand orange)
  static const dryColor = Color(0xFF9A5B13);
  static const dryLight = Color(0xFFFDF3E7);
  static const greenColor = Color(0xFF146C38);
  static const greenLight = Color(0xFFEAF8F0);
  static const teal = Color(0xFF0E6B74);
  static const indigoTile = Color(0xFF3F3D9E);
  static const blueTile = Color(0xFF0F62C9);
  static const waterColor = Color(0xFF0369A1);
}

class AppTheme {
  static const double radiusCard = 16;
  static const double radiusControl = 12;
  static const double radiusChip = 10;

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.orangeAction,
      tertiary: AppColors.teal,
      surface: AppColors.surface,
      error: AppColors.critical,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.navy,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: AppColors.navy),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusChip),
          borderSide: const BorderSide(color: AppColors.borderInput, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusChip),
          borderSide: const BorderSide(color: AppColors.borderInput, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusChip),
          borderSide: const BorderSide(color: AppColors.navy, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusChip),
          borderSide: const BorderSide(color: AppColors.critical, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusChip),
          borderSide: const BorderSide(color: AppColors.critical, width: 2),
        ),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
        ),
        errorStyle: const TextStyle(
          color: AppColors.critical,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orangeAction,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.borderInput, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      dividerColor: AppColors.borderSubtle,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusChip)),
      ),
    );
  }
}
