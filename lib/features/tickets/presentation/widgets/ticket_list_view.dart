import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/models/app_data.dart';
import '../../domain/entities/ticket.dart';
import 'ticket_search.dart';

/// Searchable, filterable list of ticket cards. Used by every role's ticket tab.
///
///  * search: number, customer, customer mobile, product, status, engineer...
///  * quick filter chips: pass [quickFilters] (see [TicketQuickFilter]).
///  * "Filters" sheet: priority, engineer, region, created within.
///
/// Put it inside a `TabPage(children: [...])` or `AppScaffold.list(children: [...])`.
class TicketListView extends StatefulWidget {
  const TicketListView({
    super.key,
    required this.tickets,
    required this.data,
    this.quickFilters = const [TicketQuickFilter.all],
    this.initialQuickFilter = 0,
    this.showClient = false,
    this.showTechnician = true,
    this.advancedFilters = true,
    this.onTap,
    this.emptyTitle = 'No tickets found',
    this.emptyMessage,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.cardTrailing,
  });

  final List<Ticket> tickets;
  final AppData data;
  final List<TicketQuickFilter> quickFilters;
  final int initialQuickFilter;
  final bool showClient;
  final bool showTechnician;

  /// Show the "Filters" button (priority / engineer / region / created within).
  final bool advancedFilters;

  /// Defaults to opening the ticket details screen.
  final void Function(Ticket ticket)? onTap;

  /// Shown when the list is empty *without* any search or filter applied.
  final String emptyTitle;
  final String? emptyMessage;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  /// Optional extra widget under each card (e.g. approve / reject buttons).
  final Widget? Function(Ticket ticket)? cardTrailing;

  @override
  State<TicketListView> createState() => _TicketListViewState();
}

class _TicketListViewState extends State<TicketListView> {
  String _query = '';
  TicketSort _sort = TicketSort.recentlyUpdated;
  late int _quick = widget.initialQuickFilter.clamp(0, widget.quickFilters.length - 1);
  TicketFilters _filters = const TicketFilters();

  Future<void> _openFilters() async {
    final result = await FormSheet.show<TicketFilters>(
      context,
      title: 'Filter tickets',
      builder: (_) => _FilterForm(initial: _filters, data: widget.data),
    );
    if (result != null) setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final quick = widget.quickFilters[_quick];
    final scoped = _sort.apply(widget.tickets.where((t) => quick.test(t, d) && _filters.matches(t, d) && ticketMatchesQuery(t, d, _query)).toList());
    final narrowed = _query.isNotEmpty || _filters.isActive || _quick != 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: SearchField(hint: 'Search number, customer, mobile, product…', onChanged: (v) => setState(() => _query = v))),
            if (widget.advancedFilters) ...[
              const SizedBox(width: AppSpacing.sm),
              Badge(
                isLabelVisible: _filters.isActive,
                label: Text('${_filters.activeCount}'),
                backgroundColor: AppColors.primary,
                child: AppIconButton(icon: Icons.tune_rounded, tooltip: 'Filters', onPressed: _openFilters),
              ),
            ],
          ],
        ),
        if (widget.quickFilters.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          FilterChipRow<int>(
            options: [for (var i = 0; i < widget.quickFilters.length; i++) i],
            selected: _quick,
            onSelected: (i) => setState(() => _quick = i),
            labelOf: (i) => widget.quickFilters[i].label,
            countOf: (i) => widget.tickets.where((t) => widget.quickFilters[i].test(t, d)).length,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (scoped.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 2),
            child: Row(
              children: [
                Expanded(child: Text('${scoped.length} ${scoped.length == 1 ? 'ticket' : 'tickets'}', style: AppTypography.caption)),
                PopupMenuButton<TicketSort>(
                  tooltip: 'Sort',
                  initialValue: _sort,
                  onSelected: (v) => setState(() => _sort = v),
                  itemBuilder: (_) => [for (final s in TicketSort.values) PopupMenuItem(value: s, child: Text(s.label))],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.sort_rounded, size: 16, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(_sort.label, style: AppTypography.label.copyWith(color: AppColors.primary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (scoped.isEmpty)
          narrowed
              ? EmptyStateWidget(
                  icon: Icons.search_off_rounded,
                  title: 'No matching tickets',
                  message: 'Try a different search or clear the filters.',
                  actionLabel: 'Clear filters',
                  onAction: () => setState(() {
                    _query = '';
                    _quick = 0;
                    _filters = const TicketFilters();
                  }),
                  compact: true,
                )
              : EmptyStateWidget(
                  icon: Icons.confirmation_number_outlined,
                  title: widget.emptyTitle,
                  message: widget.emptyMessage,
                  actionLabel: widget.emptyActionLabel,
                  onAction: widget.onEmptyAction,
                  compact: true,
                )
        else
          for (var i = 0; i < scoped.length; i++)
            Padding(
              key: ValueKey(scoped[i].id),
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(
                ticket: scoped[i],
                data: d,
                index: i,
                showClient: widget.showClient,
                showTechnician: widget.showTechnician,
                trailing: widget.cardTrailing?.call(scoped[i]),
                onTap: () => widget.onTap != null ? widget.onTap!(scoped[i]) : context.push(Routes.ticket(scoped[i].id)),
              ),
            ),
      ],
    );
  }
}

class _FilterForm extends StatefulWidget {
  const _FilterForm({required this.initial, required this.data});
  final TicketFilters initial;
  final AppData data;

  @override
  State<_FilterForm> createState() => _FilterFormState();
}

class _FilterFormState extends State<_FilterForm> {
  late TicketFilters _f = widget.initial;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final regions = d.orgs.map((o) => o.region).toSet().toList()..sort();
    final techs = d.technicianUsers..sort((a, b) => a.name.compareTo(b.name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Priority', style: AppTypography.bodyStrong),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final p in TicketPriority.values)
              FilterChip(
                label: Text(p.label),
                selected: _f.priorities.contains(p),
                onSelected: (on) {
                  final next = {..._f.priorities};
                  on ? next.add(p) : next.remove(p);
                  setState(() => _f = _f.copyWith(priorities: next));
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppDropdown<String?>(
          label: 'Engineer',
          hint: 'Any engineer',
          value: _f.technicianId,
          options: [for (final t in techs) DropdownOption<String?>(t.id, t.name)],
          onChanged: (v) => setState(() => _f = _f.copyWith(technicianId: v)),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppDropdown<String?>(
          label: 'Region',
          hint: 'Any region',
          value: _f.region,
          options: [for (final r in regions) DropdownOption<String?>(r, r)],
          onChanged: (v) => setState(() => _f = _f.copyWith(region: v)),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text('Created', style: AppTypography.bodyStrong),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final (label, span) in <(String, Duration?)>[('Any time', null), ('Last 7 days', const Duration(days: 7)), ('Last 30 days', const Duration(days: 30))])
              ChoiceChip(
                label: Text(label),
                selected: _f.createdWithin == span,
                onSelected: (_) => setState(() => _f = _f.copyWith(createdWithin: span)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(label: 'Apply filters', onPressed: () => Navigator.of(context).pop(_f)),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(label: 'Reset', onPressed: () => Navigator.of(context).pop(const TicketFilters())),
      ],
    );
  }
}
