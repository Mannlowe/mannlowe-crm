import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../shared/providers/ref_extensions.dart';
import 'app_header.dart';

/// Horizontal page padding that also centres content on wide screens.
EdgeInsets pagePadding(BuildContext context, {double top = AppSpacing.sm, double bottom = AppSpacing.xxxl}) {
  final width = MediaQuery.sizeOf(context).width;
  final side = width > AppSpacing.maxContentWidth ? (width - AppSpacing.maxContentWidth) / 2 : AppSpacing.lg;
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}

/// Standard page: app bar with back arrow, body, optional pinned bottom bar
/// (primary action) and floating action button.
///
/// Use the default constructor for custom bodies (tab views, lists with their
/// own padding) and [AppScaffold.list] for a simple padded, scrolling column.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions,
    this.bottomBar,
    this.floatingActionButton,
    this.bottom,
  });

  /// Padded, scrolling column; pass [onRefresh] for pull-to-refresh.
  factory AppScaffold.list({
    Key? key,
    required String title,
    required List<Widget> children,
    String? subtitle,
    List<Widget>? actions,
    Widget? bottomBar,
    Widget? floatingActionButton,
    PreferredSizeWidget? bottom,
    Future<void> Function()? onRefresh,
    ScrollController? controller,
  }) =>
      AppScaffold(
        key: key,
        title: title,
        subtitle: subtitle,
        actions: actions,
        bottomBar: bottomBar,
        floatingActionButton: floatingActionButton,
        bottom: bottom,
        body: _PaddedList(onRefresh: onRefresh, controller: controller, children: children),
      );

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget body;

  /// Pinned under the body (e.g. a full-width "Submit" button). Keyboard- and safe-area aware.
  final Widget? bottomBar;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (subtitle != null) Text(subtitle!, style: AppTypography.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        actions: [...?actions, const SizedBox(width: 4)],
        bottom: bottom,
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(top: false, bottom: bottomBar == null, child: body),
      bottomNavigationBar: bottomBar == null
          ? null
          : Material(
              color: AppColors.surface,
              elevation: 8,
              shadowColor: const Color(0x14183B98),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
                  child: bottomBar,
                ),
              ),
            ),
    );
  }
}

class _PaddedList extends StatelessWidget {
  const _PaddedList({required this.children, this.onRefresh, this.controller});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      controller: controller,
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: pagePadding(context),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: children,
    );
    return onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// Root of a bottom-navigation tab: big header + scrolling content, with
/// pull-to-refresh wired to the local API.
class TabPage extends ConsumerWidget {
  const TabPage({
    super.key,
    required this.title,
    this.subtitle,
    this.children,
    this.slivers,
    this.headerActions = const [],
    this.floatingActionButton,
    this.onRefresh,
    this.controller,
  }) : assert(children != null || slivers != null, 'Provide children or slivers');

  final String title;
  final String? subtitle;

  /// Simple content: wrapped in one padded sliver list.
  final List<Widget>? children;

  /// Full control (e.g. `SliverList.builder` for long lists). Add your own padding.
  final List<Widget>? slivers;
  final List<Widget> headerActions;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = pagePadding(context);
    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: onRefresh ?? ref.refreshData,
          child: CustomScrollView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(padding.left, AppSpacing.sm, padding.right, 0),
                sliver: SliverToBoxAdapter(child: AppHeader(title: title, subtitle: subtitle, actions: headerActions)),
              ),
              if (children != null)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padding.left, 0, padding.right, AppSpacing.xxxl + 24),
                  sliver: SliverList(delegate: SliverChildListDelegate(children!)),
                )
              else
                ...slivers!,
            ],
          ),
        ),
      ),
    );
  }
}
