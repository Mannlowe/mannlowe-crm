import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Read-only or interactive 1-5 star rating.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.value, this.onChanged, this.size = 24});

  final double value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Rating ${value.toStringAsFixed(1)} out of 5',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            GestureDetector(
              onTap: onChanged == null ? null : () => onChanged!(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.all(onChanged == null ? 1 : 4),
                child: Icon(
                  value >= i ? Icons.star_rounded : (value >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
                  size: size,
                  color: value >= i - 0.5 ? AppColors.warning : AppColors.border,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
