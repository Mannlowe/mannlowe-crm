import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// Full-screen image (chat, ticket or RMA attachment) with pinch to zoom.
class ImageViewerScreen extends ConsumerWidget {
  const ImageViewerScreen({super.key, required this.attachmentId});
  final String attachmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final a = d.attachment(attachmentId);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(a?.name ?? 'Photo', style: AppTypography.bodyStrong.copyWith(color: Colors.white)),
      ),
      body: a == null
          ? const Center(child: Text('Image not found', style: TextStyle(color: Colors.white70)))
          : Column(
              children: [
                Expanded(
                  child: InteractiveViewer(
                    maxScale: 4,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: MockImage(seed: a.seed, aspectRatio: 4 / 3),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      '${d.userName(a.uploadedBy)} · ${a.at.dateTimeLabel} · ${a.sizeLabel}\nDemo placeholder image',
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(color: Colors.white70),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
