import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';

/// Subtle entrance: fade + short upward slide (spec: 180-240 ms, staggered cards).
///
/// Runs once when the widget is first inserted - rebuilds with fresh data do not
/// replay it (give list items stable keys). Collapses to a plain child when the
/// platform asks for reduced motion.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 12,
    this.duration = AppAnimations.medium,
  });

  final Widget child;

  /// Position in a list; each step adds [AppAnimations.stagger] of delay (capped at 8).
  final int index;
  final double offset;
  final Duration duration;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  Animation<double>? _curve;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppAnimations.reduced(context)) {
      _controller.value = 1;
      return;
    }
    final delay = AppAnimations.stagger * widget.index.clamp(0, 8);
    final total = delay + widget.duration;
    _controller.duration = total;
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(delay.inMilliseconds / total.inMilliseconds, 1, curve: AppAnimations.curve),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = _curve;
    if (curve == null) return widget.child;
    return AnimatedBuilder(
      animation: curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: curve.value,
        child: Transform.translate(offset: Offset(0, (1 - curve.value) * widget.offset), child: child),
      ),
    );
  }
}

/// Wraps each child of a column-like list in a staggered [FadeSlideIn].
List<Widget> staggered(Iterable<Widget> children, {int startAt = 0}) {
  var i = startAt;
  return [for (final c in children) FadeSlideIn(index: i++, child: c)];
}

/// Number that counts up from zero (and between values) - dashboard metrics.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.format, this.style, this.duration = AppAnimations.slow});

  final num value;

  /// Formats the animated value, e.g. `(v) => v.round().inrCompact`. Defaults to a whole number.
  final String Function(num value)? format;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final fmt = format ?? (v) => v.round().toString();
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: AppAnimations.of(context, duration),
      curve: AppAnimations.curve,
      builder: (context, v, _) => Text(fmt(v), style: style),
    );
  }
}

/// Hero banner whose artwork drifts at ~15% of the scroll speed (spec: 0.1-0.2).
/// Use on dashboards only - never behind forms.
class ParallaxHero extends StatefulWidget {
  const ParallaxHero({super.key, required this.child, this.height = 168, this.gradient = AppColors.heroGradient});

  final Widget child;
  final double height;
  final Gradient gradient;

  @override
  State<ParallaxHero> createState() => _ParallaxHeroState();
}

class _ParallaxHeroState extends State<ParallaxHero> {
  final ValueNotifier<double> _shift = ValueNotifier(0);
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_onScroll);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_onScroll);
  }

  void _onScroll() {
    if (AppAnimations.reduced(context)) return;
    _shift.value = (_position?.pixels ?? 0).clamp(0, 400) * AppAnimations.parallaxFactor;
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    _shift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.cardBorder,
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(gradient: widget.gradient),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ValueListenableBuilder<double>(
              valueListenable: _shift,
              builder: (context, dy, _) => Transform.translate(offset: Offset(0, dy), child: const _HeroArt()),
            ),
            Padding(padding: const EdgeInsets.all(20), child: widget.child),
          ],
        ),
      ),
    );
  }
}

class _HeroArt extends StatelessWidget {
  const _HeroArt();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(right: -40, top: -50, child: _Disc(180, Colors.white.withValues(alpha: 0.08))),
        Positioned(right: 40, bottom: -70, child: _Disc(150, Colors.white.withValues(alpha: 0.06))),
        Positioned(left: -30, bottom: -60, child: _Disc(120, AppColors.accent.withValues(alpha: 0.25))),
      ],
    );
  }
}

class _Disc extends StatelessWidget {
  const _Disc(this.size, this.color);
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}
