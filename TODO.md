# FIMER Care – Implementation TODO

Frontend prototype. Flutter + Riverpod 3 (hand-written providers, no codegen) + feature-first
Clean Architecture. Data comes from **JSON files served by a local API server running inside the app**
(shelf + shelf_router), consumed over HTTP exactly as a real backend would be. No DB client, Firebase or
payment SDK. (Changed from the original "in-memory mock repositories" brief at the user's request.)

Tick items off as they land. Each phase must pass `flutter analyze` + `flutter test` before the next starts.

## Decisions
- Dart 3.11.1 installed → `riverpod_generator` 4.0.6+ (needs Dart 3.12) unusable → **no codegen**;
  providers written by hand (`Provider`, `NotifierProvider`, `AsyncNotifierProvider`, `.family`).
- `riverpod_annotation` / `build_runner` dropped. `go_router` ^17, `animations` ^2 (resolved by pub for this SDK).
- Inter bundled locally in `assets/fonts` (Regular/Medium/SemiBold/Bold).
- Money = integer paise everywhere. Every transaction labelled DEMO.
- **Local backend**: `shelf` handler = the "server" (REST, json-server style: `/api/v1/<collection>`).
  Transport: real loopback socket (`shelf_io`, 127.0.0.1, ephemeral port) on Android/iOS/desktop;
  in-process bridge (`http` MockClient -> shelf Handler) on web + widget tests (no sockets there).
  Swapping to a real backend later = change base URL + drop the local server.
- Seed JSON lives in `assets/mock/*.json`, generated deterministically by `tool/generate_mock_json.dart`.
- Repositories (domain interfaces) -> remote datasources (ApiClient) -> HTTP -> local server -> JSON store.
  Mutations bump a revision provider so every dependent screen refreshes.
- Android release needs INTERNET permission (added to main manifest) for the loopback socket.

## Phases

- [x] **0. Foundation** – project, deps, Inter font, folder skeleton
- [x] **1. Design system** – colors, typography, spacing, radius, animations, ThemeData (light blue/white)
- [x] **2. Shared domain** – enums (roles, statuses), entities, money (paise), ids
- [x] **3. Local API + JSON mock data** (16 backend tests pass on loopback + in-process)
  - [x] 3a. research + deps (shelf, shelf_router, http) + Android INTERNET permission
  - [x] 3b. JSON codecs (fromJson/toJson) for every entity
  - [x] 3c. deterministic seed generator -> `assets/mock/*.json` (20 users, 8 orgs, 15 assets, 30 tickets, ...)
  - [x] 3d. local server: JsonStore + shelf router (CRUD, filters, server-assigned ids/numbers, latency, request log)
  - [x] 3e. transports: loopback (io) + in-process (web/tests); ApiClient + RemoteCollection<T>
- [ ] **4. Repositories + use cases** - tickets, assignments, workforce, scheduling, service activity, payments,
      invoices, inventory, RMA, closure, chat, notifications, audit logs (interface in domain,
      remote datasource + impl in data, workflows as use cases)
- [ ] **5. Reusable widget library** – AppScaffold/Header/Button/TextField/Dropdown/SearchField/FilterChipRow/
      MetricCard/TicketCard/StatusBadge/UserAvatar/Timeline/PaymentSummaryCard/InvoiceCard/ImageAttachmentGrid/
      ChatMessageBubble/NotificationTile/EmptyState/LoadingSkeleton/ConfirmationBottomSheet/RoleSwitcher/BottomNav
- [ ] **6. Auth + role management** – demo user picker, session notifier, multi-role switcher, permissions
- [ ] **7. Router + role shells** – go_router, role guard, per-role bottom navigation, fade-through transitions
- [ ] **8. Client role** – home, create request, tickets, details+timeline, assets, estimate approval, invoices,
      payments, simulated pay + receipt, service history, chat, notifications, profile
- [ ] **9. Technician role** – home, jobs, job details, accept/reject(reason), schedule visit, travel/arrive,
      service activity, diagnosis, notes, photos, parts, expenses, RMA, closure report, history, profile
- [ ] **10. Manager role** – overview, clients, jobs, ticket review, assign/reassign, team workload, schedule,
      approvals, expenses, collections/outstanding, reports
- [ ] **11. Admin Supervisor role** – operations, unassigned queue, assignment, workload map (mock), escalation,
      SLA, verification, RMA / closure / expense approvals
- [ ] **12. Admin role** – dashboard, users, roles/permissions, orgs, clients, categories, SLA config, inventory
      config, tax/billing, payment config (display only), analytics, audit logs, settings
- [ ] **13. Cross-cutting** – chat + video support (mock), notifications, parallax, count-up, staggered cards,
      reduced-motion, text scaling, responsive layouts
- [ ] **14. Tests** – unit (payment totals, ticket transitions, role rules, no-duplicate seeds),
      widget (navigation per role)
- [ ] **15. Final QA** – `flutter analyze` clean, tests green, `flutter build web`/linux smoke check,
      grep for http/firebase/mongo (none), acceptance checklist below

## Acceptance checklist
- [ ] Flutter project initialized with Riverpod and Clean Architecture
- [ ] Light blue-and-white theme configured globally
- [ ] Reusable design system and widget library created
- [ ] Five role-specific demo sessions available
- [ ] Role switching and role-specific navigation working
- [ ] Mock data seeded centrally and shared across features
- [ ] Customer ticket creation and tracking working
- [ ] Manager assignments and scheduling working
- [ ] Admin and supervisor operations working
- [ ] Technician service activity and closure working
- [ ] Mock invoices, partial payments and receipts working
- [ ] Spare parts, inventory and RMA workflows working
- [ ] Chat and notifications using mock records
- [ ] Dashboard analytics calculated from mock data
- [ ] Ticket, assignment and payment histories linked
- [ ] Subtle transitions, parallax and micro-interactions implemented
- [ ] No MongoDB, Firebase or payment gateway connections (only the in-app local API server)
- [ ] Unit and widget tests passing
