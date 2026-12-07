import 'package:flutter/material.dart';

abstract final class TableTheme {
  static const felt = Color(0xFF123C2E);
  static const feltDark = Color(0xFF0B281F);
  static const feltMuted = Color(0xFF557A62);
  static const oxblood = Color(0xFF702B35);
  static const cream = Color(0xFFE9DDBF);
  static const brass = Color(0xFFB18A45);
  static const ink = Color(0xFF171713);
  static const wood = Color(0xFF553725);
  static const secondaryText = Color(0xFFB7AD96);
  static const win = Color(0xFF91B78B);
  static const danger = Color(0xFFC66B68);
  static const cardCream = Color(0xFFF4ECD6);
  static const cardRed = Color(0xFF9A2430);
  static const cardBlack = Color(0xFF1A1814);
  static const cardBrass = Color(0xFFB8924A);
  static const cardShadow = Color(0x40000000);

  static const woodDark = ink;
  static const woodLight = Color(0xFF352F25);
  static const turnGold = brass;
  static const chip = oxblood;
  static const chipInk = cream;
  static const red = cardRed;

  static const display = TextStyle(
    fontFamily: 'Bree Serif',
    color: cream,
    fontWeight: FontWeight.w400,
    height: 1.08,
  );
  static const body = TextStyle(
    fontFamily: 'Inter',
    color: cream,
    height: 1.35,
  );
  static const secondary = TextStyle(
    fontFamily: 'Inter',
    color: secondaryText,
    height: 1.3,
  );
  static const label = TextStyle(
    fontFamily: 'Roboto Mono',
    color: secondaryText,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
  );
  static const money = TextStyle(
    fontFamily: 'Roboto Mono',
    color: cream,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static String formatMoney(int amount) {
    final digits = amount.abs().toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '${amount < 0 ? '−' : ''}₱$grouped';
  }

  static ThemeData build() {
    final base = ThemeData(
      brightness: Brightness.dark,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: feltDark,
      colorScheme: const ColorScheme.dark(
        primary: brass,
        onPrimary: ink,
        secondary: brass,
        onSecondary: ink,
        surface: ink,
        onSurface: cream,
        error: danger,
        onError: ink,
      ),
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: feltDark,
        foregroundColor: cream,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Bree Serif',
          color: cream,
          fontSize: 20,
        ),
      ),
      textTheme: base.textTheme.copyWith(
        displayLarge: display.copyWith(fontSize: 36),
        displayMedium: display.copyWith(fontSize: 30),
        headlineSmall: display.copyWith(fontSize: 24),
        titleLarge: body.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
        bodyLarge: body.copyWith(fontSize: 16),
        bodyMedium: body.copyWith(fontSize: 14),
        labelLarge: label.copyWith(color: cream),
        labelMedium: label,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brass,
          foregroundColor: ink,
          disabledBackgroundColor: brass.withValues(alpha: 0.45),
          disabledForegroundColor: cream.withValues(alpha: 0.55),
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: label.copyWith(color: ink, fontSize: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cream,
          side: const BorderSide(color: brass),
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: label.copyWith(color: cream, fontSize: 12),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: TextStyle(color: cream, fontFamily: 'Inter'),
      ),
    );
  }
}
