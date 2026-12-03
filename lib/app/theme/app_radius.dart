import 'package:flutter/material.dart';

/// Card radius 12–16, button radius 10–12.
abstract final class AppRadius {
  static const double card = 16;
  static const double cardSmall = 12;
  static const double button = 12;
  static const double chip = 10;
  static const double pill = 999;

  static final cardBorder = BorderRadius.circular(card);
  static final cardSmallBorder = BorderRadius.circular(cardSmall);
  static final buttonBorder = BorderRadius.circular(button);
  static final chipBorder = BorderRadius.circular(chip);
  static final pillBorder = BorderRadius.circular(pill);
}
