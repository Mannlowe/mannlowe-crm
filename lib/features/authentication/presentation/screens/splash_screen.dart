import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';

/// Short branded intro, then hands over to the router (sign-in or the role home).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final wait = AppAnimations.reduced(context) ? const Duration(milliseconds: 150) : const Duration(milliseconds: 1300);
    _timer = Timer(wait, () {
      if (mounted) context.go(Routes.login);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppAnimations.of(context, const Duration(milliseconds: 700)),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(opacity: t, child: Transform.scale(scale: 0.92 + 0.08 * t, child: child)),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandMark(size: 72, light: true),
                SizedBox(height: 20),
                Text('Field service, always on track.', style: TextStyle(color: Colors.white70, fontSize: 14, fontFamily: AppTypography.fontFamily)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
