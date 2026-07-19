import 'package:flutter/material.dart';

/// Brand palette: blue + white, premium educational feel.
class AppColors {
  AppColors._();

  // Primary blues
  static const Color primary = Color(0xFF1857F7);
  static const Color primaryDark = Color(0xFF0D3FC4);
  static const Color primaryLight = Color(0xFF5C8CFF);
  static const Color primarySurface = Color(0xFFEAF1FF);

  // Accents
  static const Color accentGold = Color(0xFFF5B841); // premium badge
  static const Color success = Color(0xFF1FAF66);
  static const Color error = Color(0xFFE0453B);
  static const Color warning = Color(0xFFF2994A);

  // Neutrals — Light mode
  static const Color lightBackground = Color(0xFFF7F9FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE3E8F0);
  static const Color lightTextPrimary = Color(0xFF10182B);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Neutrals — Dark mode
  static const Color darkBackground = Color(0xFF0B0F1A);
  static const Color darkSurface = Color(0xFF141A2A);
  static const Color darkBorder = Color(0xFF232B3E);
  static const Color darkTextPrimary = Color(0xFFF3F6FC);
  static const Color darkTextSecondary = Color(0xFF9AA5B8);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
