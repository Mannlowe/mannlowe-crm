import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/app_data.dart';

/// Schematic "map" of where engineers are. Positions come from the seed data
/// (mock only: no location service or map provider is used).
class MockWorkloadMap extends StatelessWidget {
  const MockWorkloadMap({super.key, required this.data});
  final AppData data;

  static Color _color(TechnicianAvailability a) => switch (a) {
        TechnicianAvailability.available => AppColors.success,
        TechnicianAvailability.busy => AppColors.warning,
        TechnicianAvailability.offDuty => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context) {
    final techs = data.technicians;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mock workload map', style: AppTypography.heading),
          Text('Demo positions – not real locations', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 190,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _MapPainter())),
                  for (final p in techs)
                    Positioned(
                      left: (p.mapX.clamp(0.04, 0.96)) * box.maxWidth - 16,
                      top: (p.mapY.clamp(0.08, 0.92)) * box.maxHeight - 16,
                      child: Semantics(
                        button: true,
                        label: '${data.userName(p.userId)}, ${p.availability.label}',
                        child: InkWell(
                          onTap: () => context.push(Routes.technician(p.userId)),
                          child: Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: _color(p.availability), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                            child: Text(
                              data.userName(p.userId).split(' ').map((w) => w.characters.first).take(2).join(),
                              style: AppTypography.label.copyWith(color: Colors.white, fontSize: 10),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            children: [
              for (final a in TechnicianAvailability.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: _color(a), shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(a.label, style: AppTypography.caption),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final background = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12));
    canvas.drawRRect(background, Paint()..color = AppColors.primarySoft);
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height * 0.62)
        ..quadraticBezierTo(size.width * 0.35, size.height * 0.4, size.width * 0.6, size.height * 0.6)
        ..quadraticBezierTo(size.width * 0.8, size.height * 0.78, size.width, size.height * 0.45),
      road,
    );
    canvas.drawLine(Offset(size.width * 0.3, 0), Offset(size.width * 0.42, size.height), road);
    canvas.drawLine(Offset(0, size.height * 0.22), Offset(size.width, size.height * 0.2), road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
