import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// FIMER Care logo: a cobalt tile with a bolt and the wordmark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.showWordmark = true, this.light = false});

  final double size;
  final bool showWordmark;

  /// White wordmark for use on the cobalt gradient.
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'FIMER Care',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: light ? null : AppColors.heroGradient,
              color: light ? Colors.white : null,
              borderRadius: BorderRadius.circular(size * 0.3),
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.28), blurRadius: size * 0.4, offset: Offset(0, size * 0.12))],
            ),
            child: Icon(Icons.bolt_rounded, color: light ? AppColors.primary : Colors.white, size: size * 0.62),
          ),
          if (showWordmark) ...[
            SizedBox(width: size * 0.24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('FIMER', style: AppTypography.title.copyWith(fontSize: size * 0.42, height: 1, letterSpacing: 1.2, color: light ? Colors.white : AppColors.primaryDark)),
                Text('Care', style: AppTypography.title.copyWith(fontSize: size * 0.34, height: 1.1, color: light ? Colors.white70 : AppColors.primary)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
