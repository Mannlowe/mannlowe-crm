import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/app_data.dart';
import '../../domain/entities/ticket.dart';

/// A named preset shown as a chip above a ticket list.
class TicketQuickFilter {
  const TicketQuickFilter(this.label, this.test);
  final String label;
  final bool Function(Ticket ticket, AppData data) test;

  static const all = TicketQuickFilter('All', _always);

  /// Repair work under way (travel started up to completed, not yet closed).
  static bool inProgressStage(Ticket t) => switch (t.status) {
        TicketStatus.enRoute || TicketStatus.onSite || TicketStatus.inspection || TicketStatus.inProgress || TicketStatus.testing => true,
        _ => false,
      };

  /// Client categories (KT 7.6) plus estimates waiting for a decision.
  static final client = [
    all,
    TicketQuickFilter('Open', (t, d) => t.status == TicketStatus.open),
    TicketQuickFilter('Assigned', (t, d) => const {TicketStatus.assigned, TicketStatus.accepted, TicketStatus.scheduled}.contains(t.status)),
    TicketQuickFilter('In progress', (t, d) => t.status.isFieldActive || t.status == TicketStatus.pendingClosure),
    TicketQuickFilter('Closed', (t, d) => t.status == TicketStatus.closed),
    TicketQuickFilter('Cancelled', (t, d) => t.status == TicketStatus.cancelled),
    TicketQuickFilter('Needs approval', (t, d) => d.estimatesOf(t.id).any((e) => e.status == ApprovalStatus.pending)),
  ];

  /// Operations filters (KT 9.14) plus the queues managers and supervisors act on.
  static final operations = [
    all,
    TicketQuickFilter('Open', (t, d) => t.status == TicketStatus.open),
    TicketQuickFilter('Assigned', (t, d) => t.status == TicketStatus.assigned || t.status == TicketStatus.accepted),
    TicketQuickFilter('Scheduled', (t, d) => t.status == TicketStatus.scheduled),
    TicketQuickFilter('In progress', (t, d) => inProgressStage(t) || t.status == TicketStatus.repairCompleted),
    TicketQuickFilter('Waiting parts', (t, d) => t.status == TicketStatus.waitingParts),
    TicketQuickFilter('Closed', (t, d) => t.status == TicketStatus.closed),
    TicketQuickFilter('Unassigned', (t, d) => t.status == TicketStatus.open && d.currentAssignment(t.id) == null),
    TicketQuickFilter('Pending closure', (t, d) => t.status == TicketStatus.pendingClosure),
    TicketQuickFilter('Escalated', (t, d) => t.escalated && t.status.isActive),
  ];

  /// Technician categories (KT 8.4).
  static final technician = [
    all,
    TicketQuickFilter('New assignment', (t, d) => d.currentAssignment(t.id)?.status == AssignmentStatus.pending),
    TicketQuickFilter('Accepted', (t, d) => t.status == TicketStatus.accepted),
    TicketQuickFilter('Scheduled', (t, d) => t.status == TicketStatus.scheduled),
    TicketQuickFilter('In progress', (t, d) => inProgressStage(t)),
    TicketQuickFilter('Waiting for parts', (t, d) => t.status == TicketStatus.waitingParts),
    TicketQuickFilter('Completed', (t, d) => t.status == TicketStatus.repairCompleted || t.status == TicketStatus.pendingClosure),
    TicketQuickFilter('Closed', (t, d) => t.status == TicketStatus.closed),
  ];

  static bool _always(Ticket t, AppData d) => true;
}

/// Sort orders of a ticket list (KT 7.6 "sort by date").
enum TicketSort {
  recentlyUpdated('Recently updated'),
  newest('Newest first'),
  oldest('Oldest first'),
  dueSoon('SLA due soonest');

  const TicketSort(this.label);
  final String label;

  List<Ticket> apply(List<Ticket> tickets) => [...tickets]..sort((a, b) => switch (this) {
        recentlyUpdated => b.updatedAt.compareTo(a.updatedAt),
        newest => b.createdAt.compareTo(a.createdAt),
        oldest => a.createdAt.compareTo(b.createdAt),
        dueSoon => a.slaDueAt.compareTo(b.slaDueAt),
      });
}

/// Advanced filters from the "Filters" sheet (priority, engineer, region, age).
class TicketFilters {
  const TicketFilters({this.priorities = const {}, this.technicianId, this.region, this.createdWithin});

  final Set<TicketPriority> priorities;
  final String? technicianId;
  final String? region;

  /// Only tickets created within this window (null = any time).
  final Duration? createdWithin;

  bool get isActive => priorities.isNotEmpty || technicianId != null || region != null || createdWithin != null;
  int get activeCount => (priorities.isNotEmpty ? 1 : 0) + (technicianId != null ? 1 : 0) + (region != null ? 1 : 0) + (createdWithin != null ? 1 : 0);

  TicketFilters copyWith({Set<TicketPriority>? priorities, Object? technicianId = _keep, Object? region = _keep, Object? createdWithin = _keep}) => TicketFilters(
        priorities: priorities ?? this.priorities,
        technicianId: identical(technicianId, _keep) ? this.technicianId : technicianId as String?,
        region: identical(region, _keep) ? this.region : region as String?,
        createdWithin: identical(createdWithin, _keep) ? this.createdWithin : createdWithin as Duration?,
      );

  static const _keep = Object();

  bool matches(Ticket t, AppData d) {
    if (priorities.isNotEmpty && !priorities.contains(t.priority)) return false;
    if (technicianId != null && d.currentAssignment(t.id)?.technicianId != technicianId) return false;
    if (region != null && d.org(t.orgId)?.region != region) return false;
    if (createdWithin != null && d.now.difference(t.createdAt) > createdWithin!) return false;
    return true;
  }
}

/// Free-text search over ticket number, title, customer, customer mobile, product
/// (name / model / serial), category, status and engineer. Every word must match.
bool ticketMatchesQuery(Ticket t, AppData d, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final org = d.org(t.orgId);
  final asset = d.asset(t.assetId);
  final creator = d.user(t.createdBy);
  final haystack = [
    t.number,
    t.title,
    t.status.label,
    t.priority.label,
    d.categoryName(t.categoryId),
    org?.name,
    org?.contactName,
    org?.contactPhone,
    t.contactName,
    t.contactPhone,
    creator?.name,
    creator?.phone,
    asset?.name,
    asset?.model,
    asset?.serialNumber,
    d.assignedTechnician(t.id)?.name,
  ].whereType<String>().join(' ').toLowerCase();
  // Phone numbers: also match without spaces / punctuation.
  final digits = haystack.replaceAll(RegExp(r'[^0-9a-z ]'), '');
  return words.every((w) => haystack.contains(w) || digits.contains(w.replaceAll(RegExp(r'[^0-9a-z]'), '')));
}
