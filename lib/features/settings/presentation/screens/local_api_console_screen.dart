import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/fixtures/mock_collections.dart';
import '../../../../shared/providers/providers.dart';

/// Developer view of the in-app backend: address, a request tester and the
/// live request log.
class LocalApiConsoleScreen extends ConsumerStatefulWidget {
  const LocalApiConsoleScreen({super.key});

  @override
  ConsumerState<LocalApiConsoleScreen> createState() => _LocalApiConsoleScreenState();
}

class _LocalApiConsoleScreenState extends ConsumerState<LocalApiConsoleScreen> {
  String _collection = 'tickets';
  String? _response;
  String? _status;

  Future<void> _send() async {
    final api = ref.read(apiClientProvider);
    final watch = Stopwatch()..start();
    try {
      final rows = await api.getList(_collection);
      final preview = const JsonEncoder.withIndent('  ').convert(rows.take(2).toList());
      if (mounted) {
        setState(() {
          _status = '200 OK · ${rows.length} records · ${watch.elapsedMilliseconds} ms';
          _response = preview;
        });
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() {
          _status = 'Request failed';
          _response = failure.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.data;
    if (!ref.can(Permission.configureSettings)) {
      return const AppScaffold(title: 'Local API console', body: PermissionDeniedState(message: 'Only administrators open the console.'));
    }
    final backend = ref.watch(localBackendProvider);
    final names = [for (final c in mockCollections) c.name]..sort();

    return AppScaffold.list(
      title: 'Local API console',
      children: [
        AppCard(
          child: Column(
            children: [
              InfoRow('Base URL', '${backend.baseUri}'),
              InfoRow('Transport', backend.transport),
              const InfoRow('Data source', 'assets/mock/*.json'),
            ],
          ),
        ),
        const SectionHeader('Try a request'),
        AppDropdown<String>(
          label: 'GET /api/v1/…',
          value: _collection,
          options: [for (final n in names) DropdownOption(n, n)],
          onChanged: (v) => setState(() => _collection = v ?? 'tickets'),
        ),
        const SizedBox(height: AppSpacing.sm),
        PrimaryButton(label: 'Send', icon: Icons.send_rounded, onPressed: _send),
        if (_status != null) ...[
          const SizedBox(height: AppSpacing.md),
          AppCard(
            color: AppColors.textMain,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(_status!, style: AppTypography.label.copyWith(color: Colors.white))),
                    IconButton(
                      tooltip: 'Copy response',
                      icon: const Icon(Icons.copy_rounded, size: 18, color: Colors.white70),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _response ?? ''));
                        AppSnack.show(context, 'Response copied');
                      },
                    ),
                  ],
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(_response ?? '', style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.white70)),
                ),
              ],
            ),
          ),
        ],
        const SectionHeader('Recent requests'),
        ListenableBuilder(
          listenable: backend.log,
          builder: (context, _) {
            final entries = backend.log.entries.take(25).toList();
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${backend.log.total} requests served', style: AppTypography.caption),
                  const SizedBox(height: AppSpacing.sm),
                  for (final e in entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          SizedBox(width: 48, child: Text(e.method, style: AppTypography.label)),
                          Expanded(child: Text(e.path.replaceFirst('/api/v1/', ''), style: AppTypography.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          Text('${e.status}', style: AppTypography.label.copyWith(color: e.status < 400 ? AppColors.success : AppColors.error)),
                          SizedBox(width: 52, child: Text('${e.millis} ms', style: AppTypography.caption, textAlign: TextAlign.end)),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
