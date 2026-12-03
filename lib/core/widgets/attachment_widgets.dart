import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../features/tickets/domain/entities/attachment.dart';
import '../../features/tickets/domain/usecases/save_attachments.dart';
import '../../shared/enums/workflow_enums.dart';
import '../../shared/providers/app_providers.dart';
import 'buttons.dart';

/// Deterministic stand-in for a photo: sky gradient, sun and a perspective grid of
/// solar panels. Same [seed] -> same picture, so mock data looks stable.
class MockImage extends StatelessWidget {
  const MockImage({super.key, required this.seed, this.aspectRatio = 1, this.radius = 12, this.child});

  final int seed;
  final double aspectRatio;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _PhotoPainter(seed)),
            ?child,
          ],
        ),
      ),
    );
  }
}

class _PhotoPainter extends CustomPainter {
  _PhotoPainter(this.seed);
  final int seed;

  static const _skies = [
    (Color(0xFF8FB4FF), Color(0xFFEAF1FF)),
    (Color(0xFF6E8FD6), Color(0xFFD9E3F7)),
    (Color(0xFFF2B27A), Color(0xFFFCEBD5)),
    (Color(0xFF7FC4B4), Color(0xFFE2F4EF)),
    (Color(0xFFA392D8), Color(0xFFECE8F8)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final (top, bottom) = _skies[seed.abs() % _skies.length];
    canvas.drawRect(Offset.zero & size, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(Offset.zero & size));
    // sun
    canvas.drawCircle(Offset(size.width * (0.2 + rnd.nextDouble() * 0.6), size.height * 0.22), size.shortestSide * 0.09, Paint()..color = Colors.white.withValues(alpha: 0.85));
    // ground
    final horizon = size.height * 0.52;
    canvas.drawRect(Rect.fromLTWH(0, horizon, size.width, size.height - horizon), Paint()..color = const Color(0xFF2A3B63).withValues(alpha: 0.9));
    // panels in perspective
    final panel = Paint()..color = const Color(0xFF3F63C9);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    const rows = 4;
    for (var r = 0; r < rows; r++) {
      final y0 = horizon + (size.height - horizon) * (r / rows) * 0.92 + 4;
      final y1 = horizon + (size.height - horizon) * ((r + 0.8) / rows) * 0.92 + 4;
      final inset0 = size.width * (0.28 - r * 0.07);
      final inset1 = size.width * (0.24 - r * 0.07 - 0.02);
      final path = Path()
        ..moveTo(inset0, y0)
        ..lineTo(size.width - inset0, y0)
        ..lineTo(size.width - inset1.clamp(2, size.width), y1)
        ..lineTo(inset1.clamp(2, size.width), y1)
        ..close();
      canvas.drawPath(path, panel);
      for (var c = 1; c < 5; c++) {
        final t = c / 5;
        canvas.drawLine(Offset(inset0 + (size.width - 2 * inset0) * t, y0), Offset(inset1.clamp(2, size.width) + (size.width - 2 * inset1.clamp(2, size.width)) * t, y1), line);
      }
    }
  }

  @override
  bool shouldRepaint(_PhotoPainter old) => old.seed != seed;
}

/// What an [AttachmentGrid] shows - built from a stored attachment or a not-yet-saved draft.
class AttachmentView {
  const AttachmentView({required this.name, required this.seed, this.kind = AttachmentKind.image, this.sizeLabel, this.id});

  factory AttachmentView.fromAttachment(Attachment a) => AttachmentView(id: a.id, name: a.name, seed: a.seed, kind: a.kind, sizeLabel: a.sizeLabel);

  factory AttachmentView.fromDraft(AttachmentDraft d) => AttachmentView(
        name: d.name,
        seed: d.name.hashCode.abs() % 97,
        kind: d.kind,
        sizeLabel: d.sizeKb >= 1024 ? '${(d.sizeKb / 1024).toStringAsFixed(1)} MB' : '${d.sizeKb} KB',
      );

  final String? id;
  final String name;
  final int seed;
  final AttachmentKind kind;
  final String? sizeLabel;
}

/// Thumbnails of attachments with optional remove (x) and an "add" tile.
class AttachmentGrid extends StatelessWidget {
  const AttachmentGrid({super.key, required this.items, this.onTap, this.onRemove, this.onAdd, this.addLabel = 'Add photo', this.columns = 3});

  final List<AttachmentView> items;
  final ValueChanged<AttachmentView>? onTap;
  final ValueChanged<AttachmentView>? onRemove;
  final VoidCallback? onAdd;
  final String addLabel;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final count = items.length + (onAdd == null ? 0 : 1);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: AppSpacing.sm, mainAxisSpacing: AppSpacing.sm),
      itemCount: count,
      itemBuilder: (context, i) {
        if (i == items.length) return _AddTile(label: addLabel, onTap: onAdd!);
        final item = items[i];
        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: onTap == null ? null : () => onTap!(item),
              child: item.kind == AttachmentKind.image
                  ? Hero(tag: 'att-${item.id ?? item.name}', child: MockImage(seed: item.seed))
                  : _DocTile(item),
            ),
            if (onRemove != null)
              Positioned(
                top: 4,
                right: 4,
                child: Semantics(
                  button: true,
                  label: 'Remove ${item.name}',
                  child: GestureDetector(
                    onTap: () => onRemove!(item),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded, size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile(this.item);
  final AttachmentView item;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: AppRadius.cardSmallBorder),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.description_outlined, color: AppColors.primary),
            const SizedBox(height: 4),
            Text(item.name, style: AppTypography.caption.copyWith(fontSize: 10.5), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
          ],
        ),
      );
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardSmallBorder,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardSmallBorder,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
            color: AppColors.primarySoft.withValues(alpha: 0.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
              const SizedBox(height: 4),
              Text(label, style: AppTypography.label.copyWith(color: AppColors.primary), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

/// Mock camera / gallery / document picker. Nothing is read from the device;
/// it produces file-name + size drafts. "Simulate upload failure" demonstrates
/// the failure + retry state (spec section 12).
///
/// Resolves the picked [AttachmentDraft]s (empty list never returned; null = dismissed).
class AttachmentPickerSheet extends ConsumerStatefulWidget {
  const AttachmentPickerSheet({super.key, this.allowDocuments = false, this.title = 'Add attachment'});

  final bool allowDocuments;
  final String title;

  static Future<List<AttachmentDraft>?> show(BuildContext context, {bool allowDocuments = false, String title = 'Add attachment'}) {
    return showModalBottomSheet<List<AttachmentDraft>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => AttachmentPickerSheet(allowDocuments: allowDocuments, title: title),
    );
  }

  @override
  ConsumerState<AttachmentPickerSheet> createState() => _AttachmentPickerSheetState();
}

class _AttachmentPickerSheetState extends ConsumerState<AttachmentPickerSheet> {
  bool _simulateFailure = false;
  bool _uploading = false;
  String? _error;
  _Source? _lastSource;

  Future<void> _pick(_Source source) async {
    setState(() {
      _uploading = true;
      _error = null;
      _lastSource = source;
    });
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    if (_simulateFailure) {
      setState(() {
        _uploading = false;
        _error = 'Upload failed (simulated). Check the connection and retry.';
      });
      return;
    }
    final now = ref.read(clockProvider).now();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(now);
    final rnd = math.Random(now.millisecondsSinceEpoch);
    final draft = switch (source) {
      _Source.camera => AttachmentDraft(name: 'IMG_$stamp.jpg', sizeKb: 520 + rnd.nextInt(1200)),
      _Source.gallery => AttachmentDraft(name: 'PHOTO_${stamp.substring(9)}_${rnd.nextInt(90) + 10}.jpg', sizeKb: 480 + rnd.nextInt(1400)),
      _Source.document => AttachmentDraft(name: 'REPORT_$stamp.pdf', kind: AttachmentKind.document, sizeKb: 140 + rnd.nextInt(600)),
    };
    Navigator.of(context).pop([draft]);
  }

  void _retry() {
    // A retry after a simulated failure succeeds (the "connection" recovered).
    setState(() => _simulateFailure = false);
    _pick(_lastSource ?? _Source.camera);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: AppTypography.title),
          const SizedBox(height: 2),
          Text('Demo picker - no file is read from your device.', style: AppTypography.caption.copyWith(fontSize: 12.5)),
          const SizedBox(height: AppSpacing.lg),
          if (_uploading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Row(children: [SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)), SizedBox(width: 14), Text('Uploading…', style: AppTypography.body)]),
            )
          else ...[
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: AppRadius.cardSmallBorder),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_rounded, color: AppColors.error, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_error!, style: AppTypography.body.copyWith(color: AppColors.error, fontSize: 13))),
                    TextButton(onPressed: _retry, child: const Text('Retry')),
                  ],
                ),
              ),
            _SourceTile(icon: Icons.photo_camera_outlined, label: 'Take photo', onTap: () => _pick(_Source.camera)),
            _SourceTile(icon: Icons.photo_library_outlined, label: 'Choose from gallery', onTap: () => _pick(_Source.gallery)),
            if (widget.allowDocuments) _SourceTile(icon: Icons.description_outlined, label: 'Attach document (PDF)', onTap: () => _pick(_Source.document)),
            const Divider(height: AppSpacing.xl),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _simulateFailure,
              onChanged: (v) => setState(() => _simulateFailure = v),
              title: const Text('Simulate upload failure', style: AppTypography.body),
              subtitle: Text('Try the failure and retry state', style: AppTypography.caption.copyWith(fontSize: 12)),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(label: 'Cancel', onPressed: _uploading ? null : () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}

enum _Source { camera, gallery, document }

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: AppRadius.cardSmallBorder),
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(label, style: AppTypography.bodyStrong),
        onTap: onTap,
      );
}
