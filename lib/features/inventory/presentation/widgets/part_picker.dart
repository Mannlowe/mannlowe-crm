import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/spare_part.dart';

/// Stock line for a part, used in the catalogue and the pickers.
class PartTile extends StatelessWidget {
  const PartTile({super.key, required this.part, this.onTap, this.selected = false, this.showPrice = true});

  final SparePart part;
  final VoidCallback? onTap;
  final bool selected;
  final bool showPrice;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.all(AppSpacing.md),
          borderColor: selected ? AppColors.primary : AppColors.border,
          color: selected ? AppColors.primarySoft : AppColors.surface,
          child: Row(
            children: [
              const IconWell(Icons.memory_rounded),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(part.name, style: AppTypography.bodyStrong),
                    Text('${part.sku} · ${part.category}', style: AppTypography.caption),
                    if (showPrice) Text(part.unitPricePaise.inr, style: AppTypography.caption),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${part.stock} ${part.unit}', style: AppTypography.bodyStrong),
                  if (part.outOfStock)
                    const StatusBadge('Out of stock', tone: BadgeTone.danger, dense: true)
                  else if (part.lowStock)
                    const StatusBadge('Low', tone: BadgeTone.warning, dense: true),
                ],
              ),
            ],
          ),
        ),
      );
}
