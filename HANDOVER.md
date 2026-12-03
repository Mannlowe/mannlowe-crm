# FIMER Care – Developer Handover

**Status on 3 December 2026: development paused.**
Start here. This file says what is built, what is not, and how to carry on.

---

## 1. Summary

FIMER Care is a field-service app built in Flutter. Clients raise service requests, engineers carry them out, and managers, supervisors and administrators run the operation.

- **Frontend only. All data is mock.** JSON files in `assets/mock/` are served by a small REST server that runs *inside* the app. The app talks to it over HTTP, as it would talk to a real backend. There is no database, Firebase, payment gateway or video service.
- **Five roles:** Client, Technician, Manager, Admin, Admin Supervisor.
- **Size:** 91 screens (no placeholders left), about 27,500 lines in `lib/`.

| Check (run on 3 Dec 2026) | Result |
| --- | --- |
| `dart analyze lib test tool` | No issues |
| `flutter test` | 161 passed, 38 skipped (screenshot helpers) |
| `flutter build web` | Builds |
| Run on an Android/iOS device or emulator, release builds | **Not done** |
| Large text sizes and small screens, checked on every screen | **Not done** |

**Suggested order of work:** (1) fix the known bugs in section 7.1, (2) run it on a real phone, (3) close the feature gaps in 7.2, (4) plan the real backend (7.4).

---

## 2. Getting started

Built with Flutter 3.41.4 (Dart 3.11.1).

```bash
git clone https://github.com/Mannlowe/mannlowe-crm.git
cd mannlowe-crm
flutter pub get
flutter run                   # or: flutter run -d chrome
flutter test
dart analyze lib test tool
```

### Demo accounts

Password for every account: **`Demo@123`**. Sign in with email or mobile number, or tap "Explore with a demo account".

| Role | Email | Note |
| --- | --- | --- |
| Client | `ananya.rao@client.example` | mobile +91 98200 20000 |
| Technician | `amit.desai@fimer-care.example` | has a new job to accept (FC-1025) |
| Technician | `lakshmi.reddy@fimer-care.example` | on site (FC-1021) |
| Manager | `priya.menon@fimer-care.example` | |
| Admin | `rahul.verma@fimer-care.example` | |
| Admin Supervisor | `neha.gupta@fimer-care.example` | |
| Manager + Supervisor | `karan.malhotra@fimer-care.example` | use to try role switching |

Data resets every time the app restarts. Admin → Settings → Demo data resets it without restarting. The app's clock starts at 3 Dec 2026, 09:00.

### Tickets that are handy for testing

| Ticket | State | Use it to try |
| --- | --- | --- |
| FC-1016 | Pending closure | closure review |
| FC-1019 | Repair completed | closure order |
| FC-1020 | In progress, critical, SLA breached | alerts |
| FC-1021 | On site | inspection, photos, parts, RMA |
| FC-1023 | Scheduled, estimate pending | client approval, rescheduling |
| FC-1025 | Assigned, not accepted | accept / decline |
| FC-1028 | Open, escalated | assigning an engineer |
| FC-1029 | Open | duplicate-request warning |

Also: FC-1001–1015 closed with invoices, 1017 testing, 1018 waiting for parts, 1022 en route, 1024 accepted, 1026 inspection, 1027 declined, 1030 cancelled.

---

## 3. Reference documents

| File | What it is |
| --- | --- |
| `fimer care Technical KT.pdf` | The original app's knowledge-transfer document. **The reference for features and behaviour.** Not in this repository – ask the project owner for a copy. |
| `docs/FUNCTIONAL_SPEC.md` | Spec for this five-role prototype. Adds Manager, Supervisor and finance on top of the KT. |
| `docs/UI_GUIDE.md` | How to write a screen. Sections 1–8 still apply (the ticket list in §8 is out of date). Ignore §9–10. |
| `TODO.md` | **Out of date.** This file replaces it. |

---

## 4. How the code is organised

```
Screen ── reads ──▶ ref.data                 (AppData: read-only snapshot)
Screen ── writes ─▶ ref.actions.run(...)  ─▶ use case ─▶ repository ─▶ ApiClient
                                                                         │ HTTP
                                                      in-app REST server ─▶ JSON store
A successful write bumps a revision number → AppData reloads → every screen updates.
```

```
lib/
  app/        app widget, router, role tabs and guards, theme, app_services.dart (wiring)
  core/       UI widgets, network client, errors, permissions, utils
  shared/     enums, AppData, Riverpod providers, mock server
  features/<name>/
    domain/        entities, repository interfaces, use cases  (all business rules)
    data/          JSON models, remote datasources, repository implementations
    presentation/  screens and widgets
assets/mock/  the mock "database"
tool/         seed data generator
test/         unit, workflow, widget and screenshot tests
```

| Key file | Contains |
| --- | --- |
| `lib/app/app_services.dart` | every repository and use case |
| `lib/app/router/routes.dart` | all route paths |
| `lib/app/router/app_router.dart` | route → screen, login and role guard |
| `lib/app/router/role_routes.dart` | bottom tabs per role; which role may open which path |
| `lib/shared/models/app_data.dart` | everything screens read, scoped by role |
| `lib/shared/providers/` | session, data loading, `ref.actions` |
| `lib/shared/enums/ticket_enums.dart` | ticket lifecycle and allowed moves |
| `lib/core/permissions/permission.dart` | default permissions per role |
| `lib/shared/fixtures/local_api/` | the mock REST server |

### Rules to keep

1. Screens never call the API or change data directly. Read `ref.data`; write with `ref.actions.run`.
2. Business rules go in use cases, not widgets.
3. Money is **integer paise**. Every simulated payment is labelled **DEMO**.
4. Riverpod 3 with hand-written providers (code generation does not work on Dart 3.11).
5. Navigate with `Routes.*` constants.
6. Use the shared widgets (`core/widgets/widgets.dart`) and theme colours.

### Common changes

| To… | Do this |
| --- | --- |
| Add a screen | create it under `features/<x>/presentation/screens/`; add the path in `routes.dart` and a `GoRoute` in `app_router.dart`; restrict it in `role_routes.dart` if needed |
| Add a field to a record | entity → `data/models/*_json.dart` → `tool/mock_seed/` → regenerate |
| Add a business action | write a use case, register it in `app_services.dart`, call it with `ref.actions.run` |
| Change mock data | edit `tool/mock_seed/`, then `dart run tool/generate_mock_json.dart` (do not hand-edit the JSON; some tests depend on seeded IDs and counts) |
| Add a new data collection | also register it in `lib/shared/fixtures/mock_collections.dart` |

---

## 5. What is built

### 5.1 Coverage of the KT modules

| KT chapter | Status | Main gap |
| --- | --- | --- |
| 6 Authentication | Done (mock) | session is not kept after the app restarts |
| 7 Customer module | Done | video is a mock |
| 8 Service engineer module | Done | no offline queue |
| 9 Ticket management | Done | service report files are not shown |
| 10 REST API | Simulated by the in-app server | no request timeout |
| 11 Firebase (Auth, FCM, Storage) | **Not used** (data is mock) | needed for production |
| 12 Chat | Done | not real-time |
| 13 Video (Jitsi) | Mock meeting screen only | no Jitsi, no camera/mic permission |
| 14 Notifications | In-app list only | no push notifications |
| 15 Spare parts | Done | cannot edit or remove a line |
| 16 RMA | Done | |
| 17 Closure order | Done | |
| 22–24 Navigation, config, errors | Done for the mock | no deep links, no device permissions |
| 25 Build and release | **Not done** | |

In the tables below, screen names are files in `lib/features/<feature>/presentation/screens/` (add `_screen.dart`).

### 5.2 Everyone

| Feature | Screens |
| --- | --- |
| Splash; sign-in by email or mobile; "Remember me" (id only); app version | `authentication/`: splash, login |
| Demo account picker; role switching for multi-role users | `authentication/`: demo_role_selection |
| Forgot password (simulated), change password, session-expiry notice | `authentication/`: forgot_password, change_password |
| Profile, edit profile, mock photo picker, sign out | `profile/`: profile, edit_profile |
| My Team: members, hierarchy, contact, chat | `team/`: my_team |
| Notifications: unread, mark read/all, tap to open the record | `notifications/`: notifications |
| Chat: list, new chat, thread with images, details, invite, delete, image viewer | `chat/` (6 screens) |
| Ticket details: Overview / Work / Billing / Timeline, progress bar, actions that match the role and state | `tickets/`: ticket_details |
| Video support: request, list, join (waiting → connected → ended) | `video_support/` (3 screens) |

### 5.3 Client

| Feature | Screens |
| --- | --- |
| Dashboard: active requests, approvals, balance, feedback due | `dashboard/`: client_home |
| New request: equipment, serial, service type, priority, name, mobile, email, address, photos; duplicate and warranty checks; confirmation | `tickets/`: create_ticket |
| Request list: search, status filters, advanced filters, sort by date | `tickets/`: client_tickets |
| Equipment, warranty, service history | `assets/`: assets, asset_details, service_history |
| Approve or reject estimates | `estimates/`: estimate_list, estimate_details |
| Invoices; pay in full or in part; advance; success/pending/failed demo results | `invoices/` (2); `payments/`: client_payments, pay_invoice, pay_advance |
| Payment history, receipts, refunds | `payments/`: payment_history, payment_receipt, refund_details |
| Rate the service after closure (4 ratings and a comment) | `feedback/`: feedback |

### 5.4 Technician

| Feature | Screens |
| --- | --- |
| Home: counts, new assignments, active job, next visit, performance | `dashboard/`: technician_home |
| My Jobs with the KT categories | `tickets/`: technician_jobs |
| Accept, or decline with a reason | `assignments/`: assignment_response |
| Schedule / reschedule (date, time, duration, remarks); day agenda | `scheduling/`: schedule_visit, technician_schedule |
| Progress: travel → site → inspection → repair → testing → completed | `scheduling/`: job_progress |
| Inspection form (fault, root cause, action, resolution, recommendations), notes | `service_activity/`: inspection, service_notes |
| Before / during / after photos (mock picker with failure and retry) | `service_activity/`: service_images |
| Spare parts catalogue; add to a job | `inventory/`: technician_parts, job_parts, add_spare_part |
| Raise RMA with photos | `rma/`: rma_request |
| Job expenses | `service_activity/`: job_expenses |
| Closure order with checklist | `closure/`: closure_order |
| Work history | `workforce/`: work_history |

### 5.5 Manager

| Feature | Screens |
| --- | --- |
| Overview: figures, charts, attention list, approvals, team performance | `dashboard/`: manager_overview |
| Their clients; client details | `clients/`: manager_clients, client_details |
| Job monitoring | `tickets/`: manager_jobs |
| Team workload; engineer profile | `workforce/`: manager_team, technician_details |
| Finance; outstanding balances with ageing | `payments/`: manager_finance, outstanding_balances |
| Create and revise estimates | `estimates/`: create_estimate |
| Approve closures and expenses; read feedback | `closure/`: closure_review; `service_activity/`: expense_review; `feedback/`: feedback_list |
| Record refunds; mark pending payments received or failed | `payments/`: payment_receipt, payment_history |

### 5.6 Admin Supervisor

| Feature | Screens |
| --- | --- |
| Operations dashboard; alerts | `dashboard/`: supervisor_overview, supervisor_alerts |
| Unassigned queue with a suggested engineer; escalations | `tickets/`: supervisor_queue, escalation_queue |
| Assign / reassign, ranked by skill, region, availability, workload | `assignments/`: assign_technician |
| Engineers with a mock workload map | `workforce/`: supervisor_technicians |
| Approvals: closures, RMA, expenses | `closure/`: supervisor_approvals |
| RMA list and details: approve, reject, ship, complete | `rma/`: rma_list, rma_details |

### 5.7 Admin

| Feature | Screens |
| --- | --- |
| Dashboard, reports | `dashboard/`: admin_dashboard; `reports/`: admin_reports |
| Users (create, edit, deactivate); organisations | `authentication/`: admin_users, user_editor; `clients/`: organizations, organization_editor |
| Ticket operations: monitor, assign, escalate | `tickets/`: admin_operations |
| Role permission matrix; audit log | `role_management/`; `audit_logs/` |
| Categories, SLA targets, workflow rules, tax and billing, payment configuration (view only), announcements | `settings/` |
| Inventory stock and prices | `inventory/`: inventory_admin |
| Demo data reset, simulate errors, update-prompt preview, local API console | `settings/`: demo_control, local_api_console |

---

## 6. Business rules the app enforces

**Ticket lifecycle**

```
Open → Assigned → Accepted → Scheduled → En route → On site → Inspection → In progress
     → Testing → Repair completed → Pending closure → Closed
```

Inspection and Testing may be skipped. "Waiting for parts" is a pause during the on-site work. Cancelling is possible until travel starts. A declined job returns to Open. A returned closure goes back to In progress.

- No scheduling before acceptance; no visits in the past or overlapping.
- Only the assigned engineer updates a job.
- Declining and RMA requests need a reason.
- Spare parts come from stock; quantity above zero and within stock.
- Closure needs summary, root cause, resolution, work performed, remarks and labour hours, plus an "after" photo (configurable).
- Approving a closure needs an approved estimate if one exists (configurable). It closes the ticket, creates the invoice and applies any advance.
- A duplicate open request is blocked and expired warranty is warned (both configurable).
- Feedback only once, after closure.
- Failed and pending payments never count as paid. Outstanding = invoice total − successful payments (net of refunds). Refunds stay linked to the original payment.

**Default permissions** (an admin can edit them)

| Role | May |
| --- | --- |
| Client | create requests, approve estimates, pay invoices |
| Technician | respond, schedule, log service, add parts, claim expenses, raise RMA, submit closure |
| Manager | see own accounts, assign, approve expenses and closures, view finance and reports |
| Admin Supervisor | see all, assign, escalate, approve expenses, closures and RMA |
| Admin | see all, assign, escalate, approve RMA, manage users, roles, organisations, settings, inventory, audit, finance, reports |

---

## 7. What remains

### 7.1 Known bugs – fix these first

| # | Problem | Where to fix |
| --- | --- | --- |
| 1 | Some seed records are dated after the app clock (3 audit events, 3 timeline events, refund `rfd-003`, 2 call requests), so the audit feed shows "in 1 d". | `tool/mock_seed/`, then regenerate |
| 2 | Reports → "RMA by status": Rejected is drawn green and Completed red. | `features/reports/presentation/screens/admin_reports_screen.dart` – pass explicit colours |
| 3 | Manager Jobs, Admin Operations and Supervisor Alerts show the engineer's name twice on each card. | `features/tickets/presentation/widgets/ticket_quick_actions.dart` |
| 4 | Reports → "By service type": axis labels overlap. | same file as #2 |
| 5 | Long values such as emails break mid-word; one metric title on Manager Overview is cut off. | `core/widgets/app_card.dart` (`InfoRow`), `manager_overview_screen.dart` |
| 6 | Editing the permission matrix does not affect actions that check the role directly (creating estimates, scheduling video calls). | search the screens for `activeRole` |

### 7.2 Features not built, or only partly built

| Feature | Asked for in | Today | Where to start |
| --- | --- | --- | --- |
| Stay signed in after restarting | KT 6 | session lives only while the app runs | `shared/providers/app_providers.dart` |
| Offline use: connectivity check, queued engineer updates | KT 5.2, 8.20 | not built (only "fail next save") | – |
| Show service report files | KT 9.16 | 8 PDF reports are in the data; no screen lists them | `AttachmentOwner.closure`, `ticket_details_work.dart` |
| Upload documents | KT 9.16 "if enabled" | the picker supports it; no screen turns it on | `AttachmentPickerSheet(allowDocuments: true)` |
| Edit or remove a used spare part | KT 15.2 | adding again only increases the quantity | `inventory_usecases.dart` |
| Camera / microphone permission for video | KT 13.9 | not built | `video_call_screen.dart` |
| In-app banner for new notifications; open the call from a video invite | KT 11.6, 22.7 | the notification opens the ticket | `notifications_screen.dart` |
| Customer confirmation after closure | KT 5.4 | no separate step | needs a decision (7.5) |
| Pull-to-refresh inside a chat | KT 12.9 | not built | `chat_thread_screen.dart` |
| Request timeout | KT 24.4 | none | `core/network/api_client.dart` |
| Team-wide calendar for managers | Spec 4.17 | only each engineer's upcoming visits | – |
| Complete audit trail | Spec 4.20 | notes, photos, expense claims, parts, reschedules, feedback, calls, invoice creation and profile edits are not in the audit log | call `RecordAudit` in those use cases |
| Image zoom-in transition | Spec 11 | thumbnails have `Hero` tags, the viewer does not | `image_viewer_screen.dart` |

### 7.3 Quality and housekeeping

- Run on Android and iOS; make release builds.
- Check every screen at 320 px width and with large text (1.3×).
- Only about a third of the screens were checked visually. The rest (for example RMA, video call, chat thread, editors, settings forms, audit log) have tests at most.
- `test/screenshots/batch2_capture_test.dart` photographs a chat the demo client is not in (it shows "Conversation not found"); change `cnv-001` to `cnv-002`.
- Run `dart format`.
- Replace the default Flutter launcher icon and splash. The Android app label is still `fimer_care`.
- The web build warns that the `cupertino_icons` font is not included.
- Update `README.md` and the `description` in `pubspec.yaml`; delete or rewrite `TODO.md`.
- Add CI that runs analyze and tests.

### 7.4 Before production

The rules in section 6 currently run **inside the app**. A real system must enforce them on the server.

- Replace the in-app server with a real backend. Keep the same REST shape, or adapt `features/*/data/datasources/`; set the base URL in `lib/app/bootstrap.dart`.
- Server-side authentication, role authorisation and business rules.
- Pagination and targeted refresh: today every collection is reloaded after each change (`AppData.load`).
- Real sign-in, file storage and push notifications (the original used Firebase), Jitsi for video, camera and gallery with compression and permissions, and a payment gateway if payments go live.
- Separate dev / UAT / production settings, secrets, signing and store release (KT 23, 25).

### 7.5 Decisions to confirm (assumptions made)

- "Manager" is an internal operations manager who sees only the organisations they manage.
- Clients approve estimates; managers and supervisors approve closures and expenses; supervisors and admins approve RMAs.
- One engineer per ticket at a time; reassignment history is kept.
- Manager, Admin Supervisor, estimates, invoices and payments are **new** (not in the KT).
- Invoices are generated automatically when a closure is approved.
- Only admins send announcements.

---

## 8. Reference

### Mock API (`/api/v1`)

| Endpoint | Purpose |
| --- | --- |
| `GET\|POST /<collection>`, `GET\|PUT\|PATCH\|DELETE /<collection>/<id>` | records; list filters: `?field=a,b&_sort=x&_order=desc&_limit=n` |
| `GET\|PUT /settings/{billing\|workflow\|role-permissions}` | configuration |
| `POST /auth/{login\|logout\|forgot-password\|change-password}`, `GET /auth/demo-accounts` | sign-in |
| `GET /_meta/counts`, `POST /_meta/{reset\|expire-sessions\|fail-next}`, `GET /health` | demo controls |

On Android, iOS and desktop the server listens on a local socket (Android needs the `INTERNET` permission, already added). On web and in tests it runs in-process. Collections: see `lib/shared/fixtures/mock_collections.dart`.

### Tests

| Folder | Covers |
| --- | --- |
| `test/domain/` | money, permissions, ticket lifecycle |
| `test/workflows/` | full business flows through the API |
| `test/local_api/` | server behaviour |
| `test/seed/` | mock data integrity |
| `test/widget/` | screens and app navigation for all five roles |
| `test/screenshots/` | saves PNGs for visual review, e.g. `CAPTURE=/tmp/shots flutter test test/screenshots/batch_capture_test.dart` |
| `test/support/` | `screen_harness.dart` (one screen), `app_harness.dart` (whole app) |
