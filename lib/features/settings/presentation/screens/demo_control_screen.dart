import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_info.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// Prototype controls: reset the sample data and simulate the error cases
/// the real app must handle (KT 24).
class DemoControlScreen extends ConsumerStatefulWidget {
  const DemoControlScreen({super.key});

  @override
  ConsumerState<DemoControlScreen> createState() => _DemoControlScreenState();
}

class _DemoControlScreenState extends ConsumerState<DemoControlScreen> {
  /// Suggested seed volumes (spec 8.2).
  static const _suggested = {
    'users': 20,
    'organizations': 8,
    'equipment': 15,
    'tickets': 30,
    'assignments': 20,
    'visits': 15,
    'work-logs': 60,
    'invoices': 15,
    'payments': 25,
    'parts': 20,
    'rma': 8,
    'conversations': 12,
    'notifications': 40,
  };

  Map<String, int>? _counts;
  int _reload = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCounts());
  }

  Future<void> _loadCounts() async {
    final run = ++_reload;
    try {
      final counts = await ref.services.demo.recordCounts();
      if (mounted && run == _reload) setState(() => _counts = counts);
    } catch (_) {
      if (mounted) setState(() => _counts = const {});
    }
  }

  Future<void> _reset() async {
    final ok = await ConfirmationBottomSheet.show(
      context,
      title: 'Reset demo data?',
      message: 'Everything you created or changed is replaced by the original sample data. You stay signed in.',
      confirmLabel: 'Reset data',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final done = await ref.actions.run(context, (s, _) => s.demo.resetDemoData(), success: 'Demo data restored');
    if (done) await _loadCounts();
  }

  void _updateDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.system_update_rounded, color: AppColors.primary),
        title: const Text('Update available'),
        content: const Text('A newer version of FIMER Care is ready. (Preview only: there is no app store link in the prototype.)'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Later')),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              AppSnack.show(context, 'Demo: you are on version $kAppVersion');
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.data;
    if (!ref.can(Permission.configureSettings)) {
      return const AppScaffold(title: 'Demo data', body: PermissionDeniedState(message: 'Only administrators control the demo data.'));
    }
    final counts = _counts;
    return AppScaffold.list(
      title: 'Demo data',
      children: [
        Align(alignment: Alignment.centerLeft, child: StatusBadge.demo()),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(label: 'Reset demo data', icon: Icons.restart_alt_rounded, destructive: true, onPressed: _reset),
        const SectionHeader('Simulate errors'),
        ActionTile(
          icon: Icons.cloud_off_outlined,
          title: 'Fail the next save',
          subtitle: 'The server answers 500 once; retrying works.',
          onTap: () => ref.actions.run(context, (s, _) => s.demo.failNextSave(), success: 'The next save will fail once'),
        ),
        const SizedBox(height: AppSpacing.sm),
        ActionTile(
          icon: Icons.timer_off_outlined,
          title: 'Expire sessions',
          subtitle: 'The next request signs you out with a notice.',
          onTap: () => ref.actions.run(context, (s, _) => s.demo.expireSessions()),
        ),
        const SizedBox(height: AppSpacing.sm),
        ActionTile(icon: Icons.system_update_outlined, title: 'Preview update prompt', onTap: _updateDialog),
        const SectionHeader('Seeded records'),
        if (counts == null)
          const SkeletonCard(lines: 6)
        else
          AppCard(
            child: Column(
              children: [
                for (final e in _suggested.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Icon(
                          (counts[e.key] ?? 0) >= e.value ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                          size: 18,
                          color: (counts[e.key] ?? 0) >= e.value ? AppColors.success : AppColors.warning,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(e.key, style: AppTypography.body)),
                        Text('${counts[e.key] ?? 0}', style: AppTypography.bodyStrong),
                        Text('  / ${e.value}', style: AppTypography.caption),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
