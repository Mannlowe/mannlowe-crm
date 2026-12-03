# FIMER Care – UI Guide (for screen authors)

Everything a screen needs already exists. A screen **reads** the shared data
snapshot, **calls a use case** through `ref.actions.run`, and **navigates** with
`Routes`. It never talks to the API, mutates data, or contains business rules.

```
Screen ──watch──▶ ref.data (AppData snapshot, role-scoped selectors)
Screen ──tap────▶ ref.actions.run(context, (s, actor) => s.<useCase>(...))
                    └─▶ use case (rules, timeline, audit, notifications)
                          └─▶ repository ─▶ HTTP ─▶ in-app local API ─▶ JSON store
                                └─ write succeeds ─▶ data revision bumps ─▶ ref.data reloads ─▶ every screen updates
```

## 1. Imports you will use

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';        // Routes.ticket(id), Routes.newTicket ...
import '../../../../app/theme/app_colors.dart';     // + app_spacing, app_typography, app_radius
import '../../../../core/extensions/formatters.dart'; // 123456.inr, date.dateTimeLabel, date.relativeTo(now)
import '../../../../core/widgets/widgets.dart';     // the whole widget kit
import '../../../../shared/providers/providers.dart'; // ref.data / ref.session / ref.actions / ref.can
```

(Depth `../../../../` is for `lib/features/<feature>/presentation/screens/x.dart`.)

**Name clash:** the `Feedback` entity collides with Flutter's `Feedback` widget. Use
`import 'package:flutter/material.dart' hide Feedback;` in files that need the entity.

## 2. Reading data

Screens are `ConsumerWidget`s (or `ConsumerStatefulWidget`). Inside `build`:

```dart
final d = ref.data;        // AppData: the snapshot (watched – rebuilds after every write)
final s = ref.session;     // Session { user, activeRole }
ref.can(Permission.x);     // UI-level permission check for the active role
```

`ref.data` is only valid below the router's `AppDataGate`, which every route has.
**Never mutate `AppData` or its lists.** Never cache it in `initState`.

Key `AppData` members (read `lib/shared/models/app_data.dart` – every selector is documented):

* lookups: `d.user(id) org(id) asset(id) ticket(id) part(id) invoice(id) category(id) profile(userId)`,
  `d.userName(id) orgName(id) categoryName(id)`
* role scoping: `d.ticketsFor(s)`, `invoicesFor(s)`, `paymentsFor(s)`, `estimatesFor(s)`, `assetsFor(s)`,
  `expensesFor(s)`, `rmasFor(s)`, `callsFor(s)`, `feedbackFor(s)`, `visitsFor(s)`, `orgsFor(s)`,
  `conversationsFor(s)`, `canSeeOrg(s, orgId)`
* a ticket's world: `timelineOf(id) assignmentsOf(id) currentAssignment(id) assignedTechnician(id)
  pendingAssignmentFor(ticketId, techId) visitsOf liveVisit workLogsOf evidenceOf usagesOf rmasOf expensesOf
  estimatesOf latestEstimate attachmentsOf callsOf paymentsOfTicket closureOf feedbackOf invoiceOf`
* money: `d.outstanding(invoice)`, `paidAmount`, `invoiceStatus`, `isOverdue`, `advanceCredit(ticketId)`,
  `paymentsForInvoice`, `refundsOfPayment`, `financeSummary(invoices)` → `FinanceSummary`, `d.ledger`
* work queues: `pendingClosuresFor(s) pendingRmasFor(s) pendingExpensesFor(s) pendingEstimatesFor(s)
  alertTicketsFor(s) pendingAssignmentsFor(techId) unassignedTickets(tickets)`
* people: `technicianUsers`, `teamOf(leadId)`, `availabilityOf(techId)`, `activeJobCount(techId)`,
  `ratingOf(techId)`, `orgsManagedBy(userId)`
* chat/notifications: `messagesOf(convId) lastMessage unreadCount(convId, userId) totalUnreadChat(s)
  unreadNotifications`, `d.notifications` (already only the signed-in user's)
* stats: `d.statsOf(tickets)` → `TicketStats` (`open active closed inField waitingParts pendingClosure escalated
  breached atRisk byStatus byPriority slaCompliance ...`)
* settings: `d.categories d.slaPolicies d.billing d.workflow d.rolePermissions`, `d.users d.orgs d.assets d.parts d.audit`
* `d.now` – the demo clock when the snapshot was taken. Use it instead of `DateTime.now()`.

Dashboards must **derive every number from `d`** – no hard-coded values.

## 3. Changing data – use cases via `ref.actions`

```dart
final ok = await ref.actions.run(
  context,
  (s, actor) => s.respondToAssignment.accept(actor: actor, assignmentId: a.id),
  success: 'Job accepted',          // optional snackbar on success
);
if (ok && context.mounted) context.pop();
```

* `run` supplies the services `s` (`AppServices`) and the signed-in `actor` (`Session`), turns every
  `AppFailure` into a red snackbar (messages are already human-readable), and returns true/false.
* `ref.actions.call<T>(...)` is the same but returns the use case's result (null on failure).
* Use cases enforce **all** rules (transition gate, ownership, validation). The UI should still pre-check
  obvious things (disable a button, show a hint) but must not duplicate the rules.
* Available use cases: see `lib/app/app_services.dart` (every `late final X name;` is callable as
  `s.name(...)`) and the signatures in `lib/features/*/domain/usecases/`. The important ones:

```
createTicket({actor, orgId, assetId, categoryId, priority, title, description, attachments: List<AttachmentDraft>})
checkTicketRequest({assetId, categoryId}) → TicketPreflight {duplicateOf, warrantyExpired, warrantyUntil}
escalateTicket({actor, ticketId, reason})      cancelTicket({actor, ticketId, reason})
updateTicketStatus({actor, ticketId, to, message})
assignTechnician({actor, ticketId, technicianId})
respondToAssignment.accept({actor, assignmentId}) / .reject({actor, assignmentId, reason})
scheduleVisit({actor, ticketId, start, end, note})
fieldProgress.startTravel / confirmArrival / startService / resumeWork / completeRepair({actor, ticketId}),
  fieldProgress.waitForParts({actor, ticketId, reason})
addWorkLog({actor, ticketId, kind: WorkLogKind, text})   addEvidence({actor, ticketId, phase, caption})
submitExpense({actor, ticketId, category, amountPaise, note})   decideExpense({actor, expense, approve})
addPartToJob({actor, ticketId, partId, quantity, remarks})      adjustPart({actor, partId, stock, reorderLevel, unitPricePaise})
raiseRma({actor, ticketId, partId, quantity, reason, remarks, attachments})
decideRma({actor, rma, approve, note})    advanceRma({actor, rma})
createEstimate({actor, ticketId, labourHours, partsPaise, additionalPaise, discountPaise, note})
updateEstimate({actor, estimate, labourHours, partsPaise, additionalPaise, discountPaise, note})
decideEstimate({actor, estimate, approve, note})
submitClosureReport({actor, ticketId, summary, rootCause, resolution, workPerformed, remarks, labourHours, completedAt})
decideClosure.approve({actor, ticketId}) / .reject({actor, ticketId, note})
recordPayment({actor, invoiceId, amountPaise, method, outcome: PaymentOutcome})
recordAdvancePayment({actor, ticketId, amountPaise, method, outcome})
resolvePendingPayment({actor, txn, received})   refundPayment({actor, original, amountPaise, reason})
submitFeedback({actor, ticketId, behaviour, resolution, responseTime, overall, comment})
requestCall({actor, ticketId, preferredAt, note})  scheduleCall({actor, request, hostId, at})
finishCall.complete({actor, request, durationSeconds}) / .cancel(...)
sendMessage({actor, conversation, text, attachment: AttachmentDraft?})   markConversationRead({conversationId, userId})
startConversation({actor, title, participantIds, ticketId})  inviteToConversation({actor, conversation, userIds})
deleteConversation({actor, conversation})   markNotificationsRead.one(...) / .all(...)
updateProfile({actor, name, phone, address})   manageUsers.create(...) / .update(...)
demo.resetDemoData()  demo.expireSessions()  demo.recordCounts()
```

  Some parameter names above are abbreviated – the use-case source is authoritative. For direct reads that are
  not in `AppData` (e.g. `checkTicketRequest`), call `ref.services.<x>` (read-only access to services).

**Money is integer paise** everywhere: `amountPaise`. Show with `paise.inr` (₹1,234.56) or `inrCompact`.
Convert user input with the top-level `parseRupeesToPaise(String)` (`lib/core/utils/validators.dart`; `Validators.amount` validates a rupee field).
Every simulated transaction must visibly say **DEMO** (`StatusBadge.demo()`; `PaymentSummaryCard`/`PaymentTile` already do).

## 4. Navigation

```dart
context.push(Routes.ticket(id));      // details / forms above the tabs (back arrow returns)
context.go(Routes.clientTickets);     // switch bottom tab
context.pop();                        // after a successful form
```

All paths live in `lib/app/router/routes.dart`; the router (`app_router.dart`) already maps every route to the
screen class named in the manifest below, with the constructor arguments you see in your stub file.
**Keep the class name and constructor signature of your stub** – the router builds it.
Role guards: `RoleRoutes.canAccess` (e.g. `/job/...` is technician-only). Inside a screen use
`AccessGate(allowed: ref.can(Permission.x), child: ...)` or `PermissionDeniedState` for in-screen checks.

## 5. Widget kit (`core/widgets/widgets.dart`)

| Need | Widget |
| --- | --- |
| tab root page (header, bell, account switcher, pull-to-refresh) | `TabPage(title, subtitle, children / slivers, floatingActionButton)` |
| pushed page | `AppScaffold.list(title, children, bottomBar:, actions:)` (scrolling, padded) or `AppScaffold(title, body:)` |
| card / sections | `AppCard`, `SectionHeader(title, actionLabel, onAction)`, `InfoRow(label, value)`, `IconWell`, `ProgressBar` |
| tiles | `ActionTile` (icon, title, subtitle, trailing, onTap), `QuickActionRow` + `QuickActionButton` |
| status | `StatusBadge.ticket/priority/sla/payment/approval/assignment/rma/visit/call/availability/demo`, `StatusBadge(label, tone:)` |
| KPIs | `MetricGrid(children: [MetricCard(label, value, format, icon, tone, onTap)])` (count-up) |
| hero banner | `ParallaxHero` – dashboards only |
| lists | `TicketCard`, `InvoiceCard`, `PaymentTile`, `NotificationTile`, `ConversationTile`, `ChatMessageBubble`, `TimelineWidget` |
| ticket list with search + filters | `TicketListView` (`features/tickets/presentation/widgets/ticket_list_view.dart`) + `TicketQuickFilter` |
| money | `PaymentSummaryCard.forInvoice`, `ChargeBreakdownCard`, `methodIcon` |
| people | `UserAvatar`, `AvatarStack`, `RatingStars(value, onChanged)` |
| inputs | `AppTextField`, `AppDropdown<T>(options: [DropdownOption(value, label)])`, `SearchField`, `FilterChipRow<T>`, `DateTimeField`, `rupeeInputFormatters` |
| buttons | `PrimaryButton`, `SecondaryButton` (both: `destructive:`, `icon:`, async-safe), `AppIconButton` |
| sheets | `ConfirmationBottomSheet.show(...)` → bool, `ReasonBottomSheet.show(...)` → String? (required reason), `FormSheet.show(...)` |
| attachments | `AttachmentGrid(items: [AttachmentView.fromAttachment(a)], onAdd, onRemove, onTap)`, `AttachmentPickerSheet.show(context)` → `List<AttachmentDraft>?` (mock picker with failure + retry), `MockImage(seed)` |
| charts | `DonutChartCard`, `BarChartCard`, `LineChartCard` (fl_chart) |
| states | `EmptyStateWidget`, `ErrorStateWidget`, `PermissionDeniedState`, `LoadingSkeleton`, `SkeletonList`, `SkeletonCard` |
| motion | `FadeSlideIn(index:)`, `staggered(children)`, `CountUp`, all collapse under reduced motion |
| feedback | `AppSnack.show/error(context, msg)` |

Read the widget source for exact parameters – they are short and documented.

### Forms (the pattern)

```dart
final _form = GlobalKey<FormState>();
... AppTextField(controller: _c, label: 'Reason', validator: (v) => Validators.required(v, 'Reason'))
PrimaryButton(label: 'Submit', onPressed: () async {
  if (!_form.currentState!.validate()) return;          // required-field validation
  final ok = await ref.actions.run(context, (s, a) => s.someUseCase(...), success: 'Saved');
  if (ok && mounted) context.pop();
});
```

`PrimaryButton` / `SecondaryButton` accept an async `onPressed`, show a spinner and ignore taps until the
future finishes – that **is** the duplicate-submission guard; do not add another.

## 6. Style rules

* Colours only from `AppColors`, spacing from `AppSpacing` (4/8/12/16/20/24/32), radius from `AppRadius`,
  text from `AppTypography` (Inter). No new hex colours, no new fonts.
* Light cobalt/white look; cards with thin borders; one primary button per screen; buttons 48–52 px.
* Long text: always `maxLines` + `overflow: TextOverflow.ellipsis` where space is limited; never let a `Row`
  overflow (use `Expanded`/`Flexible`). Test at 390×844 and with text scale 1.3.
* Every list has an **empty state**; every form validates and shows errors inline; destructive actions use
  `ConfirmationBottomSheet`/`ReasonBottomSheet`.
* Motion: use `FadeSlideIn(index:)` for list entrance, `AnimatedSwitcher`/`AnimatedContainer` for state changes.
  Nothing may loop forever. Parallax only in `ParallaxHero` on dashboards.
* Accessibility: tooltips on icon buttons, `Semantics` labels on custom tappables, ≥44 px touch targets.
* Role honesty: show only actions the active role may perform (`ref.can(...)` + the real state of the ticket,
  e.g. `ticket.status.allowedNext`, `ticket.status.isTerminal`).
* The ticket is the central object: link to `Routes.ticket(id)` from anything that references a ticket.

## 7. Testing your screen (without the app router)

`test/support/screen_harness.dart` renders one screen against the real local API + JSON seed, signed in as a
demo user. Navigations to other routes land on a placeholder showing `NAV:<location>`.

```dart
testWidgets('lists my tickets', (tester) async {
  final h = await ScreenHarness.pump(tester, role: UserRole.client, screen: const AppDataGate(child: ClientTicketsScreen()));
  expect(find.text('FC-1023'), findsOneWidget);
  await tester.tap(find.text('FC-1023'));
  await h.settle();
  expect(h.lastNav, '/ticket/tkt-023');
});
```

* Visual check: `await h.screenshot('<dir>/name.png')` then open the PNG (see `test/screenshots/screen_capture_test.dart`).
* Layout overflows fail widget tests – good; fix them.
* Run only your own tests: `flutter test test/widget/<your_file>_test.dart`, and analyse only your files:
  `dart analyze lib/features/<feature>/presentation test/widget/<your_file>_test.dart`.
* Do **not** edit shared code (`lib/core/**`, `lib/shared/**`, `lib/app/**`, other people's screens). If you need a
  helper, put it in your own `features/<feature>/presentation/widgets/` file.

## 8. Demo accounts (password `Demo@123`)

| Role | Users |
| --- | --- |
| Client | `ananya.rao@client.example` (org-01 SunGrid, u-c01) … `kavya.menon@client.example` (u-c07) |
| Manager | `priya.menon@fimer-care.example` (u-m01), `karan.malhotra@…` (u-m02, also supervisor) |
| Admin | `rahul.verma@…` (u-a01), `divya.sethi@…` (u-a02, also manager) |
| Supervisor | `neha.gupta@…` (u-s01), `sanjay.kulkarni@…` (u-s02) |
| Technician | `amit.desai@…` (u-t01) … `deepak.rao@…` (u-t07) |

Seed highlights (30 tickets, see `tool/mock_seed/`): FC-1001..1015 closed with invoices; 1016/1017 pending closure;
1018 waiting for parts; 1019 repair completed with a ₹3,000 advance; 1020 in progress (critical, SLA breached);
1021 on site; 1022 en route; 1023 scheduled tomorrow 14:00; 1024 accepted (estimate pending); 1025/1026 assigned;
1027 open after a decline; 1028 open + escalated; 1029 open (duplicate-request demo for asset a01 + maintenance);
1030 cancelled with a refunded advance. Org-08 / asset a15 is out of warranty.

## 9. Working agreement (when several people build screens in parallel)

1. **Own only your files.** Edit the screen files assigned to you, new files under
   `lib/features/<feature>/presentation/{widgets,providers}/` for your own screens, and your own tests
   (`test/widget/<area>_screens_test.dart`, `test/screenshots/<area>_capture_test.dart`).
   Never edit `lib/core/**`, `lib/shared/**`, `lib/app/**`, `docs/**`, `pubspec.yaml`, test support files,
   or another person's screens. If shared code lacks something, work around it locally and mention it in your report.
2. **Keep every stub's class name and constructor** – the router already imports and builds them.
3. **Use absolute paths** in shell commands (`/home/piyush/Documents/fimmer/...`).
4. Other people are editing other files at the same moment: analyse **only your files**
   (`dart analyze <file> <file> ...`), ignore errors in files you do not own, never run `dart format` on directories,
   never run the whole `flutter test` suite – run `flutter test test/widget/<your_file>_test.dart`.
5. Quality bar: no analyzer warnings or infos in your files; no hard-coded demo numbers; every list has an empty
   state; every form validates; every async action goes through `ref.actions.run`; no layout overflow at 390×844 and
   320×640; text readable at scale 1.3.
6. Verify visually: write a capture test (skipped unless `CAPTURE` is set, see
   `test/screenshots/screen_capture_test.dart`), render each screen for the relevant demo roles, **open the PNGs with
   the Read tool**, and fix anything ugly, cramped, clipped or inconsistent with the reference screens.
7. Tests: for each screen at least "renders seeded content", one key interaction (tap → `h.lastNav`, or a form
   submit that changes data and shows the new state), and the empty/guard state where one exists.
8. Final report (max ~250 words): screens finished, tests written and passing, anything not done or deliberately
   simplified, and any bug/gap you found in shared code (with file + line).
9. **New files.** Name them after your screen(s) (e.g. `ticket_details_sections.dart`), `ls` the directory first so
   you never overwrite a file you did not create. Your widgets/providers are private to your area: do **not** import
   another builder's new files (they may not exist yet and may change). You may import `core/**`, `shared/**`,
   `app/**` and the finished shared widgets `features/tickets/presentation/widgets/{ticket_list_view,ticket_search}.dart`.
   Two builders needing the same tile each write their own small private version – duplication is fine for now.
10. **No new routes, no new shared providers.** Sub-flows are bottom sheets (`FormSheet`, `ReasonBottomSheet`,
    `ConfirmationBottomSheet`), dialogs or in-screen state. If a screen truly needs a route that does not exist,
    say so in your report.
11. **Shared machine (8 cores, many builders at once).** Run `nice -n 10 flutter test <one file>` /
    `nice -n 10 dart analyze <your files>` one at a time, in the foreground, with `timeout 900`. No background jobs,
    no `--watch`, no `flutter pub get/upgrade` (pubspec is frozen – report a missing package instead).
12. **Temp output** (screenshots, notes) goes to the scratchpad directory you were given, never into the project.
13. If a use case throws for an action your UI offered, that is a UI gating bug – fix the gating in your screen
    (do not swallow the error). If the use case itself looks wrong, report it instead of editing it.
14. Seeds are fixed. Tests may reference seeded ids (`tkt-023`, `u-t01` …); screens must never hard-code them.

## 10. Design bar and definition of done

**Design bar.** Calm, modern, light cobalt/white field-service product: clear hierarchy, generous whitespace, one
primary action per screen, tonal status badges, role-honest actions (offer only what the active role may do in the
ticket's *real* state), skeleton / empty / error / permission-denied states, subtle motion (`FadeSlideIn`, `CountUp`,
`AnimatedSwitcher`) that collapses under reduced motion. It must look finished – not like scaffolding. Match the
reference screens (`client_home_screen.dart`, `client_tickets_screen.dart`, `ticket_list_view.dart`; auth screens
for forms). Money is integer paise (`.inr`); all dates derive from `d.now`; every number derives from `ref.data`.

**Read first.** This guide → the reference screens → your stub files (they fix the class name + constructor the router
uses) → `lib/app/router/routes.dart` (what you may navigate to; the route names quoted in your brief are
approximate, the file is authoritative) → `lib/shared/models/app_data.dart` → `lib/app/app_services.dart` and the
use-case sources you call → the spec sections named in your brief (`docs/FUNCTIONAL_SPEC.md`; §7 lifecycle rules,
§10.3 widgets, §11 motion, §12 states, §13 checklist apply to everybody).

**Done means (verify each):**
1. every assigned stub replaced (class + constructor unchanged), no `StubScreen` left in your files;
2. `nice -n 10 dart analyze <your files>` → "No issues found" (errors, warnings *and* infos);
3. your widget tests (`test/widget/<tag>_*_test.dart`) pass. Per screen: seeded content renders; one key
   interaction; the empty/guard state where one exists; forms → validation error + a successful submit that
   changes data and is visible afterwards;
4. visual check: a capture test `test/screenshots/<tag>_capture_test.dart` (skipped unless `CAPTURE` is set; uses
   `ScreenHarness`; for long pages pass `size: Size(390, 1600)`) writes PNGs to
   `<scratchpad>/shots/<tag>/`; **open them with Read** and fix anything cramped, clipped or ugly; do one 320×640
   pass of your busiest screens (no overflow) and one text-scale-1.3 check;
5. final report ≤ 250 words: screens done, tests (count + pass), deliberate simplifications, bugs/gaps found in
   shared code (file:line).
