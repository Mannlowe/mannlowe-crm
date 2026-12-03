import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// Root widget: theme, router and global text-scale guard.
class FimerCareApp extends ConsumerWidget {
  const FimerCareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'FIMER Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
      builder: (context, child) {
        // Honour the user's text size, but keep layouts intact at extreme scales.
        final scaler = MediaQuery.textScalerOf(context).clamp(minScaleFactor: 0.9, maxScaleFactor: 1.5);
        return MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: scaler), child: child ?? const SizedBox.shrink());
      },
    );
  }
}
