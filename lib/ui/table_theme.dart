import 'package:flutter/material.dart';

/// Card-room palette: solid felt green, wood rails, cream cards.
/// No gradients (AGENTS.md rule 2).
abstract final class TableTheme {
  static const felt = Color(0xFF17502E);
  static const feltDark = Color(0xFF0F3A20);
  static const wood = Color(0xFF4E342E);
  static const woodDark = Color(0xFF3E2723);
  static const woodLight = Color(0xFF6D4C41);
  static const cardCream = Color(0xFFFFFDF7);
  static const ink = Color(0xFF1A1A1A);
  static const red = Color(0xFFC62828);
  static const turnGold = Color(0xFFFFC107);
  static const chip = Color(0xFFB71C1C);
  static const chipInk = Color(0xFFFFF8E1);

  static ThemeData build() {
    final base = ThemeData(brightness: Brightness.dark);
    return base.copyWith(
      scaffoldBackgroundColor: wood,
      appBarTheme: const AppBarTheme(
        backgroundColor: wood,
        foregroundColor: chipInk,
        elevation: 0,
        centerTitle: true,
      ),
      colorScheme: base.colorScheme.copyWith(
        primary: turnGold,
        secondary: turnGold,
        surface: feltDark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: woodLight,
          foregroundColor: chipInk,
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: feltDark,
        contentTextStyle: TextStyle(color: chipInk),
      ),
    );
  }
}
