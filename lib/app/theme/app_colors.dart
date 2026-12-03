import 'package:flutter/material.dart';

/// FIMER Care design tokens (light, cobalt-blue-on-white).
abstract final class AppColors {
  static const primary = Color(0xFF2457D6);
  static const primaryDark = Color(0xFF183B98);
  static const accent = Color(0xFF5C8DFA);

  static const background = Color(0xFFF6F8FC);
  static const surface = Color(0xFFFFFFFF);

  static const textMain = Color(0xFF18243A);
  static const textSecondary = Color(0xFF788399);
  static const border = Color(0xFFE6EAF2);

  static const success = Color(0xFF159B72);
  static const warning = Color(0xFFE5A13B);
  static const error = Color(0xFFDC5365);

  // Soft tints used for badges, icon wells and selected states.
  static const primarySoft = Color(0xFFEAF0FE);
  static const successSoft = Color(0xFFE3F5EF);
  static const warningSoft = Color(0xFFFCF1DE);
  static const errorSoft = Color(0xFFFBE7EA);
  static const neutralSoft = Color(0xFFEEF1F7);

  /// Cobalt gradient for hero cards / primary emphasis.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDark],
  );

  /// Chart series colours (blue family first, then semantic).
  static const chartSeries = [primary, accent, success, warning, error];
}
