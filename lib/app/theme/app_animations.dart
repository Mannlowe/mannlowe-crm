import 'package:flutter/material.dart';

/// Motion tokens. All durations collapse to zero when the platform asks for
/// reduced motion (see [AppAnimations.of]).
abstract final class AppAnimations {
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 220); // screen transitions 180-240ms
  static const slow = Duration(milliseconds: 600); // count-up / chart draw
  static const stagger = Duration(milliseconds: 60);

  static const curve = Curves.easeOutCubic;

  /// True when the user / OS requested reduced motion.
  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);

  /// Returns [d], or [Duration.zero] when reduced motion is on.
  static Duration of(BuildContext context, Duration d) => reduced(context) ? Duration.zero : d;

  /// Parallax factor: hero art moves at ~15% of scroll offset (spec: 0.1-0.2).
  static const parallaxFactor = 0.15;
}
