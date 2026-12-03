import 'package:fimer_care/core/extensions/formatters.dart';
import 'package:fimer_care/core/utils/clock.dart';
import 'package:fimer_care/features/audit_logs/domain/entities/audit_event.dart';
import 'package:fimer_care/features/chat/domain/entities/chat_message.dart';
import 'package:fimer_care/features/chat/domain/entities/conversation.dart';
import 'package:fimer_care/features/feedback/domain/entities/feedback.dart';
import 'package:fimer_care/features/notifications/domain/entities/app_notification.dart';
import 'package:fimer_care/features/rma/domain/entities/rma_request.dart';
import 'package:fimer_care/features/tickets/domain/entities/attachment.dart';
import 'package:fimer_care/features/video_support/domain/entities/call_request.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';

import 'seed_context.dart';
import 'seed_reference.dart';

/// Attachments, RMA, feedback, video calls, chat, notifications and audit.
abstract final class SeedEngagement {
  static void populate(SeedContext ctx) {
    _rma(ctx);
    _attachments(ctx);
    _feedback(ctx);
    _calls(ctx);
    _chats(ctx);
    _notifications(ctx);
    _audit(ctx);
  }

  // ------------------------------------------------------------------- RMA

  static void _rma(SeedContext ctx) {
    final db = ctx.db;
    // ticketIdx, partIdx, qty, reason, status, note, remarks
    const rows = <(int, int, int, String, RmaStatus, String?, String)>[
      (16, 4, 1, 'Control board fails self-test; replace under warranty', RmaStatus.requested, null, 'Serial label photographed on the unit.'),
      (17, 8, 1, 'Datalogger stick defective on arrival', RmaStatus.requested, null, ''),
      (18, 12, 1, 'BMS comm fault persists after firmware update', RmaStatus.approved, 'Approved – advance replacement dispatched', 'Site is waiting on the replacement controller.'),
      (19, 13, 1, 'Contactor shows welded contacts', RmaStatus.requested, null, 'Old contactor retained for inspection.'),
      (20, 3, 2, 'Fan bearings failed prematurely', RmaStatus.approved, 'Approved under warranty', ''),
      (11, 12, 1, 'Faulty BMS controller', RmaStatus.completed, 'Replacement installed and verified', ''),
      (14, 13, 1, 'Contactor dead on arrival', RmaStatus.shipped, 'Return label issued', ''),
      (8, 5, 1, 'DC switch arc damage', RmaStatus.rejected, 'Damage caused by site wiring – not covered by warranty', 'Burn marks on the terminals.'),
    ];
    var n = 0;
    for (final r in rows) {
      n++;
      final row = ctx.row(r.$1);
      final created = ctx.createdAt[r.$1]!;
      final span = ctx.lastEventAt[r.$1]!.difference(created).inMinutes;
      final at = created.add(Duration(minutes: span * 65 ~/ 100));
      final number = 'RMA-${n.toString().padLeft(4, '0')}';
      final part = db.parts.items[r.$2 - 1];
      db.rmas.add(RmaRequest(
        id: ctx.idOf('rma', n),
        number: number,
        ticketId: ctx.tid(r.$1),
        assetId: row.asset,
        partId: SeedReference.partId(r.$2),
        quantity: r.$3,
        reason: r.$4,
        remarks: r.$7,
        requestedBy: ctx.techId(row.tech),
        createdAt: at,
        status: r.$5,
        decidedBy: r.$5 == RmaStatus.requested ? null : 'u-s01',
        decisionNote: r.$6,
      ));
      ctx.event(r.$1, at, ActivityKind.rma, ctx.techId(row.tech), '$number requested for ${r.$3} × ${part.name}');
      if (r.$5 != RmaStatus.requested) {
        ctx.event(r.$1, at.add(const Duration(hours: 2)), ActivityKind.rma, 'u-s01',
            '$number ${r.$5 == RmaStatus.rejected ? 'rejected' : 'approved'}');
      }
    }
  }

  // ----------------------------------------------------------- attachments

  static void _attachments(SeedContext ctx) {
    final db = ctx.db;
    var n = 0;
    void add(AttachmentOwner owner, String ownerId, String? ticketId, AttachmentKind kind, String name, int kb, String by, DateTime at) {
      db.attachments.add(Attachment(
        id: ctx.idOf('att', ++n),
        ownerType: owner,
        ownerId: ownerId,
        ticketId: ticketId,
        kind: kind,
        name: name,
        sizeKb: kb,
        uploadedBy: by,
        at: at,
        seed: n * 13 % 97,
      ));
    }

    const names = ['display_error.jpg', 'nameplate.jpg', 'site_overview.jpg', 'alarm_screen.png'];
    // Supporting images the client attached when raising the ticket.
    for (final idx in [16, 17, 18, 19, 20, 21, 22, 24, 26, 27, 28, 29, 30]) {
      final row = ctx.row(idx);
      final count = idx.isEven ? 2 : 1;
      for (var k = 0; k < count; k++) {
        add(AttachmentOwner.ticket, ctx.tid(idx), ctx.tid(idx), AttachmentKind.image, names[(idx + k) % names.length], 420 + idx * 37 + k * 90,
            ctx.clientOf(row.org), ctx.createdAt[idx]!.add(Duration(minutes: 2 + k)));
      }
    }
    // Faulty-part photos on RMA requests.
    for (final r in db.rmas.items.take(5)) {
      add(AttachmentOwner.rma, r.id, r.ticketId, AttachmentKind.image, 'faulty_part_${r.number}.jpg', 780, r.requestedBy, r.createdAt);
    }
    // Signed service reports on early closed tickets.
    for (var idx = 1; idx <= 8; idx++) {
      final tech = ctx.techId(ctx.row(idx).tech);
      add(AttachmentOwner.closure, ctx.tid(idx), ctx.tid(idx), AttachmentKind.report, 'Service-report-${ctx.numbers[idx]}.pdf', 210 + idx * 15, tech,
          ctx.closedAt[idx]!.subtract(const Duration(hours: 1)));
    }
  }

  // -------------------------------------------------------------- feedback

  static void _feedback(SeedContext ctx) {
    final db = ctx.db;
    const ratings = [
      (5, 5, 4, 5, 'Quick diagnosis and a clean repair. Thank you!'),
      (4, 4, 4, 4, 'Good work, though the visit started later than planned.'),
      (5, 5, 5, 5, 'Very professional and explained everything.'),
      (4, 5, 3, 4, 'Fixed the issue, response was a bit slow.'),
      (5, 4, 5, 5, ''),
      (3, 4, 3, 3, 'Needed a second visit for the same issue.'),
      (5, 5, 5, 5, 'Excellent service, would recommend.'),
      (4, 4, 5, 4, 'Prompt response for a critical fault.'),
      (4, 3, 4, 4, 'Parts took a while but communication was good.'),
      (5, 5, 4, 5, 'Courteous engineer, site left clean.'),
    ];
    for (var idx = 1; idx <= ratings.length; idx++) {
      final r = ratings[idx - 1];
      final row = ctx.row(idx);
      final at = ctx.closedAt[idx]!.add(Duration(hours: 4, minutes: idx * 7));
      final fb = Feedback(
        id: ctx.idOf('fbk', idx),
        ticketId: ctx.tid(idx),
        orgId: ctx.orgId(row.org),
        userId: ctx.clientOf(row.org),
        technicianId: ctx.techId(row.tech),
        behaviour: r.$1,
        resolution: r.$2,
        responseTime: r.$3,
        overall: r.$4,
        comment: r.$5,
        createdAt: at,
      );
      db.feedback.add(fb);
      ctx.event(idx, at, ActivityKind.feedback, fb.userId, 'Customer feedback submitted (${fb.average.toStringAsFixed(1)} / 5)');
    }
  }

  // ----------------------------------------------------------------- calls

  static void _calls(SeedContext ctx) {
    final db = ctx.db;
    final epoch = kDemoEpoch;
    // ticketIdx, host (tech no, 0 = none), status, preferred, durationSeconds, note
    final rows = <(int, int, CallStatus, DateTime, int?, String)>[
      (18, 4, CallStatus.completed, epoch.subtract(const Duration(minutes: 100)), 252, 'Show the BMS error screen to the engineer.'),
      (20, 2, CallStatus.scheduled, epoch.add(const Duration(hours: 6)), null, 'Walk through the thermal alarm on the cold-room plant.'),
      (21, 0, CallStatus.requested, DateTime(epoch.year, epoch.month, epoch.day + 1, 11), null, 'String yield looks low – want a second opinion.'),
      (16, 1, CallStatus.completed, epoch.subtract(const Duration(hours: 30)), 540, 'Confirm the start-up behaviour after restart.'),
      (25, 0, CallStatus.cancelled, epoch.subtract(const Duration(hours: 4)), null, 'No longer needed – issue self-resolved.'),
    ];
    var n = 0;
    for (final r in rows) {
      n++;
      final meeting = 'FCM-${n.toString().padLeft(4, '0')}';
      final row = ctx.row(r.$1);
      final client = ctx.clientOf(row.org);
      final created = r.$4.subtract(const Duration(hours: 3));
      db.callRequests.add(CallRequest(
        id: ctx.idOf('cal', n),
        meetingId: meeting,
        ticketId: ctx.tid(r.$1),
        requestedBy: client,
        hostId: r.$2 == 0 ? null : ctx.techId(r.$2),
        preferredAt: r.$4,
        status: r.$3,
        createdAt: created,
        note: r.$6,
        durationSeconds: r.$5,
      ));
      ctx.event(r.$1, created, ActivityKind.call, client, 'Video call $meeting requested for ${r.$4.dateTimeLabel}');
      if (r.$3 == CallStatus.completed) {
        final mins = (r.$5! / 60).ceil();
        ctx.event(r.$1, r.$4.add(Duration(seconds: r.$5!)), ActivityKind.call, ctx.techId(r.$2), 'Video call $meeting ended ($mins min)');
      }
    }
  }

  // ----------------------------------------------------------------- chats

  static void _chats(SeedContext ctx) {
    final db = ctx.db;
    final epoch = kDemoEpoch;
    const ticketIdxs = [14, 16, 17, 18, 19, 20, 21, 22, 24, 26, 28];
    var msg = 0;

    for (var c = 0; c < ticketIdxs.length; c++) {
      final tIdx = ticketIdxs[c];
      final row = ctx.row(tIdx);
      final client = ctx.clientOf(row.org);
      final tech = row.tech == 0 ? null : ctx.techId(row.tech);
      final manager = tIdx % 3 == 0 ? 'u-s01' : ctx.managerForTicket(tIdx);
      final convId = ctx.idOf('cnv', c + 1);
      final participants = <String>{client, ?tech, manager}.toList();
      db.conversations.add(Conversation(
        id: convId,
        title: '${ctx.numbers[tIdx]} – ${row.title}',
        participantIds: participants,
        createdBy: manager,
        ticketId: ctx.tid(tIdx),
      ));
      final lines = <(String, String)>[
        (client, 'Hi, could I get an update on ${ctx.numbers[tIdx]}?'),
        if (tech != null) (tech, 'Looking into it now – I will share findings shortly.') else (manager, 'We are assigning a technician and will confirm shortly.'),
        (manager, 'Please keep us posted on any parts requirement.'),
        (client, 'Thanks, appreciated.'),
      ];
      final unreadTail = c.isOdd; // last message not yet read by the others
      for (var k = 0; k < lines.length; k++) {
        final sender = lines[k].$1;
        final isLast = k == lines.length - 1;
        db.messages.add(ChatMessage(
          id: ctx.idOf('msg', ++msg),
          conversationId: convId,
          senderId: sender,
          text: lines[k].$2,
          sentAt: epoch.subtract(Duration(minutes: 600 - c * 20 - k * 35)),
          readBy: unreadTail && isLast ? [sender] : participants,
        ));
      }
      if (tIdx == 20) {
        // Client shares a photo of the thermal alarm.
        final attId = ctx.idOf('att', db.attachments.length + 1);
        db.attachments.add(Attachment(
          id: attId,
          ownerType: AttachmentOwner.message,
          ownerId: ctx.idOf('msg', msg + 1),
          ticketId: ctx.tid(tIdx),
          kind: AttachmentKind.image,
          name: 'cold_room_display.jpg',
          sizeKb: 912,
          uploadedBy: client,
          at: epoch.subtract(const Duration(minutes: 140)),
          seed: 41,
        ));
        db.messages.add(ChatMessage(
          id: ctx.idOf('msg', ++msg),
          conversationId: convId,
          senderId: client,
          text: 'This is what the display shows right now.',
          sentAt: epoch.subtract(const Duration(minutes: 140)),
          readBy: participants,
          attachmentId: attId,
        ));
      }
      if (tIdx == 18) {
        db.messages.add(ChatMessage(
          id: ctx.idOf('msg', ++msg),
          conversationId: convId,
          senderId: 'system',
          text: 'Video support call ended · 04:12',
          sentAt: epoch.subtract(const Duration(minutes: 90)),
          readBy: participants,
          isSystem: true,
        ));
      }
    }

    // A team conversation that is not tied to a ticket.
    const team = ['u-m01', 'u-s01', 'u-t01', 'u-t02', 'u-t07'];
    const teamId = 'cnv-012';
    db.conversations.add(const Conversation(
      id: teamId,
      title: 'West region coordination',
      participantIds: team,
      createdBy: 'u-m01',
    ));
    const teamLines = [
      ('u-m01', 'Reminder: submit travel expenses before Friday so they are included in this cycle.'),
      ('u-t02', 'Will do. Cold-room plant visit is taking longer than planned.'),
      ('u-s01', 'Flag any parts you need early – IGBT and battery stock is low.'),
    ];
    for (var k = 0; k < teamLines.length; k++) {
      db.messages.add(ChatMessage(
        id: ctx.idOf('msg', ++msg),
        conversationId: teamId,
        senderId: teamLines[k].$1,
        text: teamLines[k].$2,
        sentAt: epoch.subtract(Duration(hours: 8 - k * 2)),
        readBy: k == teamLines.length - 1 ? [teamLines[k].$1] : team,
      ));
    }
  }

  // --------------------------------------------------------- notifications

  static void _notifications(SeedContext ctx) {
    final db = ctx.db;
    final epoch = kDemoEpoch;
    var n = 0;
    void add(String user, NotificationType type, String title, String body, DateTime at, {String? ticket}) {
      n++;
      db.notifications.add(AppNotification(
        id: ctx.idOf('ntf', n),
        userId: user,
        type: type,
        title: title,
        body: body,
        createdAt: at,
        read: n % 3 == 0,
        ticketId: ticket,
      ));
    }

    for (var idx = 16; idx <= 30; idx++) {
      final r = ctx.row(idx);
      final tid = ctx.tid(idx);
      final at = ctx.lastEventAt[idx]!;
      final client = ctx.clientOf(r.org);
      add(client, NotificationType.ticket, 'Ticket ${ctx.numbers[idx]} update', '${r.title} is now ${r.status.label.toLowerCase()}.', at, ticket: tid);
      if (r.tech != 0 && r.status != TicketStatus.cancelled) {
        add(ctx.techId(r.tech), NotificationType.assignment, 'Job ${ctx.numbers[idx]}', '${r.title} – status ${r.status.label.toLowerCase()}.', at, ticket: tid);
      }
      if (r.status == TicketStatus.pendingClosure) {
        add(ctx.managerForTicket(idx), NotificationType.approval, 'Closure awaiting approval', '${ctx.numbers[idx]} – ${r.title}', at, ticket: tid);
      }
      if (r.status == TicketStatus.open) {
        add('u-s01', NotificationType.ticket, 'New unassigned ticket', '${ctx.numbers[idx]} – ${r.title}', at, ticket: tid);
      }
    }
    for (final e in db.estimates.items.where((e) => e.status == ApprovalStatus.pending)) {
      final idx = int.parse(e.ticketId.split('-').last);
      add(ctx.clientOf(ctx.row(idx).org), NotificationType.approval, 'Estimate awaiting your approval',
          '${ctx.numbers[idx]}: ${e.totalPaise.inr}', e.createdAt, ticket: e.ticketId);
    }
    for (final x in db.expenses.items.where((x) => x.status == ApprovalStatus.pending)) {
      add(ctx.managerForTicket(int.parse(x.ticketId.split('-').last)), NotificationType.approval, 'Expense awaiting approval',
          '${ctx.nameOf(x.technicianId)}: ${x.amountPaise.inr} (${x.category.label})', x.at, ticket: x.ticketId);
    }
    for (final r in db.rmas.items.where((r) => r.status == RmaStatus.requested)) {
      add('u-s01', NotificationType.approval, 'RMA awaiting approval', '${r.number} – ${r.quantity} part(s)', r.createdAt, ticket: r.ticketId);
    }
    for (var i = 12; i <= 15; i++) {
      final inv = db.invoices.items.firstWhere((x) => x.id == ctx.idOf('inv', i));
      final idx = int.parse(inv.ticketId.split('-').last);
      add(ctx.clientOf(ctx.row(idx).org), NotificationType.payment, 'Invoice ${inv.number} issued', 'Amount due ${inv.totalPaise.inr}.', inv.issuedAt, ticket: inv.ticketId);
    }
    for (var idx = 11; idx <= 15; idx++) {
      add(ctx.clientOf(ctx.row(idx).org), NotificationType.ticket, 'How did we do?', 'Share feedback on ${ctx.numbers[idx]}.',
          ctx.closedAt[idx]!.add(const Duration(hours: 4)), ticket: ctx.tid(idx));
    }
    for (final p in db.parts.items.where((p) => p.lowStock)) {
      for (final u in ['u-m01', 'u-a01']) {
        add(u, NotificationType.inventory, 'Low stock: ${p.sku}', '${p.name} – ${p.stock} left (reorder at ${p.reorderLevel}).', epoch.subtract(const Duration(hours: 6)));
      }
    }
    for (final idx in [19, 20]) {
      add('u-a01', NotificationType.inventory, 'Spare part added to ${ctx.numbers[idx]}', '${ctx.nameOf(ctx.techId(ctx.row(idx).tech))} used spare parts on this job.',
          ctx.lastEventAt[idx]!.subtract(const Duration(minutes: 30)), ticket: ctx.tid(idx));
    }
    for (final c in db.conversations.items.take(4)) {
      final last = db.messages.items.lastWhere((m) => m.conversationId == c.id);
      for (final u in c.participantIds.where((u) => u != last.senderId)) {
        add(u, NotificationType.chat, '${ctx.nameOf(last.senderId)} in ${c.title}', last.text, last.sentAt, ticket: c.ticketId);
      }
    }
  }

  // ----------------------------------------------------------------- audit

  static void _audit(SeedContext ctx) {
    final db = ctx.db;
    final epoch = kDemoEpoch;
    final rows = <AuditEvent>[];
    String roleOf(String actor) => actor == 'system' ? 'system' : SeedReference.userRole(db, actor).name;

    String actionFor(ActivityKind kind, String message) => switch (kind) {
          ActivityKind.created => 'ticket.created',
          ActivityKind.assignment => message.contains('declined')
              ? 'assignment.rejected'
              : message.contains('accepted')
                  ? 'assignment.accepted'
                  : 'assignment.created',
          ActivityKind.scheduling => 'visit.scheduled',
          ActivityKind.statusChange || ActivityKind.work || ActivityKind.closure => 'ticket.status_changed',
          _ => 'ticket.${kind.name}',
        };

    for (final a in db.activity.items) {
      rows.add(AuditEvent(
        id: '',
        actorId: a.actorId,
        actorName: ctx.nameOf(a.actorId),
        actorRole: roleOf(a.actorId),
        action: actionFor(a.kind, a.message),
        entityType: 'ticket',
        entityId: a.ticketId,
        at: a.at,
        newValue: a.message,
      ));
    }

    // ---- configuration / admin changes (with before -> after values)
    final admin = <(String, String, String, String?, String?, String?)>[
      ('user.created', 'user', 'u-t07', null, 'Technician', 'New field technician onboarded'),
      ('user.role_changed', 'user', 'u-m02', 'Manager', 'Manager, Admin Supervisor', 'Covers supervisor duties for the South zone'),
      ('user.role_changed', 'user', 'u-a02', 'Admin', 'Admin, Manager', null),
      ('org.created', 'organization', 'org-08', null, 'Pioneer Steel Works', null),
      ('settings.sla_updated', 'settings', 'sla-policy', 'Critical: 24 h', 'Critical: 12 h', 'Tightened after Q2 review'),
      ('settings.billing_updated', 'settings', 'billing', 'Visit charge ₹400.00', 'Visit charge ₹500.00', null),
      ('permissions.updated', 'role', 'supervisor', 'Approve RMA: off', 'Approve RMA: on', null),
      ('inventory.sku_added', 'part', 'prt-020', null, 'CT-METER', null),
      ('category.created', 'category', 'cat-install', null, 'Installation & commissioning', null),
      ('settings.workflow_updated', 'settings', 'workflow', 'Require closure images: off', 'Require closure images: on', null),
      ('user.reactivated', 'user', 'u-t07', 'Inactive', 'Active', 'Returned from leave'),
    ];
    for (var i = 0; i < admin.length; i++) {
      final r = admin[i];
      rows.add(AuditEvent(
        id: '',
        actorId: 'u-a01',
        actorName: ctx.nameOf('u-a01'),
        actorRole: 'admin',
        action: r.$1,
        entityType: r.$2,
        entityId: r.$3,
        at: epoch.subtract(Duration(days: 40 - i * 3)),
        previousValue: r.$4,
        newValue: r.$5,
        remarks: r.$6,
      ));
    }

    rows.sort((a, b) => a.at.compareTo(b.at));
    var n = 0;
    for (final r in rows) {
      n++;
      db.audit.add(AuditEvent(
        id: 'aud-${n.toString().padLeft(3, '0')}',
        actorId: r.actorId,
        actorName: r.actorName,
        actorRole: r.actorRole,
        action: r.action,
        entityType: r.entityType,
        entityId: r.entityId,
        at: r.at,
        previousValue: r.previousValue,
        newValue: r.newValue,
        remarks: r.remarks,
      ));
    }
  }
}
