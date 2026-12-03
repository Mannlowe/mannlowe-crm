The user sent a new message while you were working:
<ide_opened_file>The user opened the file /home/piyush/Documents/fimmer/lib/shared/fixtures/mock_database.dart in the IDE. This may or may not be related to the current task.</ide_opened_file>


<pasted_content id="e112">
Invoice Total
=
Labour
+
Visit Charges
+
Parts
+
Tax
−
Discount
Outstanding
=
Invoice Total
−
Successful Payment Allocations

































































FIMER Care --- Feature & Functionality Specification
Document type: Frontend feature inventory and implementation brief
Source: FIMER Care Mobile Application --- Technical Knowledge
Transfer (KT), Version 1.0, 219 pages
Frontend direction: Flutter + Riverpod + Clean Architecture
Prototype data mode: Frontend-only mock data; no backend
integrations in this phase
Visual direction: Clean light UI based on the supplied reference
image

1. Purpose and scope
This document converts the existing FIMER Care KT into a practical
feature and functionality checklist for the next frontend
implementation.

The original KT describes a field-service application for customers,
service engineers and administrators. Its documented scope includes
authentication, customer and engineer dashboards, ticket management,
scheduling, notifications, feedback, chat, video support, spare parts,
RMA, closure orders, profile management, Firebase integration and REST
API integration.

The requested frontend prototype extends the role model and adds
proposed job estimates, invoices and payment tracking. These additions
are clearly marked as proposed extensions, not as functionality
confirmed by the original KT.

Frontend prototype constraints
All screens must run using seeded local mock data.
No MongoDB connection, REST API calls, Firebase initialization,
cloud storage, push service or payment gateway in this phase.
UI actions must update a shared mock data store through repositories
and Riverpod.
Lists, dashboard counts, timelines, reports and payment totals must
derive from the same mock records.
Demo authentication and role switching are local simulations only.
Do not represent mock payments as real money movement.
Keep domain contracts and repository interfaces independent from the
mock implementation so a future API implementation can replace it.
2. Source-derived functionality vs proposed extensions
2.1 Explicitly documented in the original KT
Customer and service engineer experiences.
Administrator actions within ticket management.
Login, authentication, password recovery/update and role-based
navigation.
Customer homepage, Add Ticket, Request List, Ticket Details,
Notifications, Customer Profile, Feedback and Call Request List.
Engineer dashboard, My Tickets, Ticket Details, Assign Ticket,
Service Scheduling, Engineer Profile, My Team, Notifications and
Order Details.
Ticket creation, assignment, acceptance/rejection, scheduling,
status changes, SLA tracking, search, filters, attachments and audit
history.
Customer and engineer chat experiences, chat list/thread/details,
invite users, image viewer, delete dialog and empty state.
Jitsi video consultation.
Spare-parts list and add-spare-part workflow.
RMA request and approval process.
Closure order details and closure validation.
Profile editing, password change, profile picture and logout.
Firebase services and REST API integration in the existing
application.
Reusable components, custom widgets/actions, navigation, state
management, error handling and deployment guidance.
2.2 Proposed extensions requested for the new prototype
These items are not fully specified as complete modules in the original
KT and must be treated as new scope:

Five-role experience: Client, Manager, Admin, Admin Supervisor and
Technician.
Role switcher for demo accounts assigned multiple roles.
Expanded manager and admin-supervisor operational dashboards.
Organization/team permission matrix and expanded user
administration.
Job estimate and quotation management.
Invoice generation and invoice list.
Advance, partial and full payment records.
Payment history, outstanding balances, refunds and reconciliation
views.
Job expenses and expense review.
Extended finance analytics.
Expanded audit event viewer across ticket, assignment and finance
actions.
Frontend-only mock-data persistence during the running app session.
Offline-style queued action simulation for technician workflows.
Important: The original KT describes Customer, Service Engineer and
Administrator contexts. Manager and Admin Supervisor are additional
requested roles. The exact business authority and data scope for these
new roles must be confirmed before production implementation.

3. Roles and responsibilities
3.1 Client (original customer experience)
View customer dashboard.
Create a service request.
View request list and ticket details.
Track ticket status and assigned engineer.
View product/equipment information associated with a ticket.
View service history.
Upload supporting images when creating or updating a request, where
allowed.
Receive notifications.
Communicate with support engineer through ticket-linked chat.
Join video support.
Submit feedback after ticket closure.
View and edit profile.
Change password and logout.
3.2 Manager (proposed role)
View operational dashboard.
View assigned clients and service jobs.
Review ticket progress.
View technician schedules and workloads.
Review job activities and expenses.
Review estimates and quotations.
Approve estimates and job completion where authorized.
View invoices, payments and outstanding balances.
Review team performance.
The exact scope of "Manager" is not defined in the original KT. This
document assumes an internal operations manager. If Manager means a
client-side account manager, permissions and navigation must be revised.

3.3 Admin (original role expanded by requested prototype)
Original KT-supported actions include administrator review, assignment,
reassignment, escalation and monitoring of tickets.

Proposed prototype administration features:

View admin dashboard.
View tickets across the demo organization.
Assign and reassign tickets.
Monitor ticket lifecycle and SLA indicators.
Manage demo users and role assignments.
View operational reports.
View audit events.
View finance summaries.
Configure demo service categories and priorities.
The original KT does not define a complete admin console or detailed
admin CRUD screens. These are proposed UI extensions.

3.4 Admin Supervisor (proposed role)
View operations dashboard.
Review unassigned and escalated tickets.
Assign/reassign technicians if permission is granted.
Monitor technician workload and visit schedules.
Review service activity and evidence.
Review RMA requests.
Review closure submissions.
Monitor SLA and overdue tickets.
Review job expenses where authorized.
The role and approval authority are proposed additions. Confirm the
final approval matrix before implementation.

3.5 Technician (original Service Engineer role)
View engineer dashboard and assigned tickets.
View ticket categories: New Assignment, Accepted, Scheduled, In
Progress, Waiting for Parts, Completed and Closed.
Accept or reject assignment.
Provide rejection reason where required by the prototype rule.
Schedule customer visit after acceptance.
View customer, product, complaint and assignment information.
Update ticket status.
Record inspection, diagnosis, root cause and resolution.
Upload before/during/after service images.
Add spare parts consumed.
Raise RMA request.
Chat with customer/support team.
Join video consultation.
Submit closure order.
View notifications.
View My Team.
View/edit profile, change password, update profile picture and
logout.
4. Feature modules and functionality
4.1 App startup and authentication
Original KT features - Splash screen. - Application
initialization. - Login screen. - Password recovery. - Password
update/change. - Authentication validation. - Session handling. -
Role-based navigation. - Logout. - Authentication and session error
handling.

Frontend mock behavior - Provide demo account selection or demo
login credentials. - Load the selected local user and assigned
role(s). - Route to the correct role dashboard. - Allow a demo role
switch when the user has multiple assigned roles. - Simulate invalid
credentials and session-expired states. - Keep authentication state in
Riverpod for the current app session.

Screens - Splash. - Login. - Forgot Password. - Change Password. -
Demo Account / Role Selection (proposed). - Session Expired Dialog
(state).

4.2 Customer dashboard
Original KT features - Active ticket summary. - Closed ticket
summary. - Recent tickets. - New ticket action. - Notification access. -
Chat access. - Service history. - Profile access. - Video support
access. - Bottom navigation.

Screens - Customer Home. - Recent Tickets section. - Active Ticket
shortcut. - Service History. - Notifications shortcut.

4.3 Ticket creation
Original KT features - Load complaint categories. - Load product
list. - Customer details. - Product details. - Issue details. -
Supporting images. - Submit complaint. - Validate customer/product and
mandatory fields. - Check warranty and duplicate-ticket conditions where
configured. - Show generated ticket number and confirmation.

Mock interactions - Select product and complaint category. - Enter
issue description. - Add/remove mock image attachments or select local
sample assets. - Validate required fields. - Create a ticket in the
shared mock repository. - Generate a stable demo ticket number. - Add a
ticket-created event to the ticket timeline. - Refresh customer, admin
and technician lists where relevant.

Screens - Add Ticket / New Complaint. - Product Selection. -
Complaint Category Selection (can be a bottom sheet). - Attachment
Picker (mock). - Ticket Created Confirmation.

4.4 Ticket list and details
Original KT ticket information - Ticket ID/number. - Created date
and last updated date. - Status, priority, category and SLA. - Customer
name, mobile, email and site address. - Product name, model, serial
number and warranty status. - Engineer name, assignment date, acceptance
date and visit date. - Complaint description, root cause, resolution,
spare parts, images and closure remarks.

Original KT list/search/filter features - Search by ticket number,
customer name, mobile number, product and status. - Filters: Open,
Assigned, Scheduled, In Progress, Waiting Parts and Closed. - Additional
filters: date, engineer, priority and region. - Ticket attachments:
images, documents (if enabled), service reports and closure images.

Screens - Request List / My Tickets. - Ticket Details. - Ticket
Timeline. - Ticket Attachments / Image Viewer. - Ticket Search and
Filters. - Ticket Status History.

4.5 Ticket lifecycle and assignment
Original KT workflow 1. Customer raises complaint. 2. Ticket is
created. 3. Admin reviews ticket. 4. Engineer is assigned. 5. Engineer
accepts assignment. 6. Visit is scheduled. 7. Engineer visits site. 8.
Inspection and diagnosis. 9. Repair activity. 10. Spare-parts/RMA
process if needed. 11. Repair completed. 12. Closure submitted. 13.
Backend verification. 14. Ticket closed.

Original KT role actions - Customer: View, Chat, Feedback. -
Engineer: Accept, Reject, Schedule, Upload Images, Add Spare, Raise RMA,
Close. - Administrator: Assign, Reassign, Escalate, Monitor.

Screens - Assignment Queue. - Assign Ticket. - Reassign Ticket. -
Assignment Details. - Accept Assignment Confirmation. - Reject
Assignment / Reason. - Escalation Action. - Ticket Status Update.

Frontend rule - Keep ticket status transitions explicit and
centralized. - Every transition creates a ticket event in mock data. -
Prevent actions that violate the configured demo transition rules. - Do
not let screens independently hardcode or mutate status.

4.6 Service scheduling
Original KT features - Schedule customer visit. - Record visit
date/time. - Display scheduled visits in engineer dashboard. - Reflect
schedule changes in notifications.

Screens - Service Scheduling. - Visit Date/Time Selection. - Today's
Visits. - Schedule Change Confirmation.

4.7 Technician service activity
Original KT-supported functions - Update ticket status through
service lifecycle. - Perform onsite repair activity. - Upload
before/after images. - Record root cause and resolution. - Record
remarks and work completion details. - Add spare parts. - Raise RMA. -
Submit closure report.

Proposed frontend additions - Separate inspection and diagnosis
form. - Work-start/work-end timestamps. - Job expense entry. - Activity
summary and service duration. - Local queued action indicator for
offline-style demo.

Screens - Service Activity. - Inspection & Diagnosis. - Work
Notes. - Image Upload / Before-During-After. - Job Expense Entry
(proposed). - Activity History.

4.8 Spare parts
Original KT purpose Record spare parts consumed during repair.

Captured information - Spare Part Name. - Part Number. - Quantity. -
Unit. - Remarks.

Original validation - Quantity must be greater than zero. - Valid
part selection. - Mandatory remarks if configured.

Screens - Spare Parts List. - Add Spare Part. - Selected Parts
Summary. - Spare Part Usage History.

4.9 RMA
Original KT workflow 1. Open ticket. 2. Raise RMA. 3. Select
component. 4. Enter reason. 5. Attach images. 6. Submit. 7. Approval
process.

Captured details - Product. - Component. - Fault description. -
Quantity. - Images. - Remarks.

Screens - RMA Request. - RMA Details. - RMA Attachment Picker. - RMA
Status / Approval View (role-specific approval UI is an extension where
not specified).

4.10 Closure order
Original KT closure information - Resolution details. - Work
performed. - Spare parts used. - Images. - Completion date. - Remarks.

Original validation - Resolution must be entered. - Mandatory images
must be uploaded if required. - Status must be updated correctly. -
Required remarks must be completed.

Original flow Repair completed → Closure form → Validation → Submit
→ Backend update → Customer notification.

Screens - Closure Order Details. - Closure Report Form. - Closure
Evidence. - Closure Confirmation. - Closed Ticket Details.

4.11 Customer feedback
Original KT features Feedback is available after ticket closure.

Ratings: - Engineer Behaviour. - Resolution Quality. - Response Time. -
Overall Satisfaction. - Rating scale: 1--5 stars. - Comments.

Screens - Feedback Form. - Rating Selection. - Feedback Submitted
Confirmation.

4.12 Notifications
Original KT customer/engineer notification examples - Ticket
created. - Engineer assigned. - Ticket accepted. - Visit scheduled. -
Spare part added (admin recipient). - RMA raised (admin recipient). -
Ticket closed. - New assignment. - Ticket reassigned. - Schedule
changes. - Customer messages. - Approval updates. - RMA status. - System
announcements.

The original application uses Firebase Cloud Messaging for delivery. The
frontend prototype must use local mock notifications only.

Screens - Notification List. - Notification Details (optional). -
Unread State. - Notification Empty State.

4.13 Chat
Original KT has two role-specific chat modules - Customer chat. -
Support engineer chat.

Features - Text messaging. - Image sharing. - Conversation
history. - User invitations. - Delete chat/conversation. - Chat
details. - Image viewer. - Empty state. - Ticket-linked conversations.

Screens - Chat List. - Chat Thread. - Chat Details. - Invite
Users. - Image Viewer. - Delete Conversation Dialog. - Chat Empty State.

Mock behavior - Send message to local repository. - Update
conversation preview and last-message timestamp. - Update unread
counts. - Add attachment metadata using sample local assets. - Keep
messages linked to ticket and participants.

4.14 Video support
Original KT - Ticket-linked video consultation. - Meeting ID. - Join
button. - Customer and engineer join a Jitsi meeting. - Integration
options documented: Flutter SDK, WebView and IFrame API.

Frontend prototype - Provide a meeting details / join screen mock. -
Simulate waiting, connected and ended states. - Do not connect to a real
Jitsi server in the mock-only phase.

4.15 My Team
Original KT typical capabilities - View team members. - View
assigned engineers. - Team hierarchy if configured. - Contact
information.

Screens - My Team. - Team Member Details (proposed detail view).

4.16 Profile management
Original KT - View profile. - Edit profile. - Change password. -
Update profile picture. - Logout.

Customer profile fields - Name. - Phone. - Email. - Address. -
Company. - Profile photo.

Screens - Profile. - Edit Profile. - Change Password. - Profile
Photo Picker (mock). - Logout Confirmation.

4.17 Manager operations (proposed extension)
Manager overview dashboard.
Assigned client list.
Client details.
Assigned job list.
Ticket progress monitoring.
Technician schedule and workload.
Job activity review.
Estimate review and approval.
Closure review and approval where permitted.
Expense review.
Invoice and payment overview.
Outstanding balance view.
Team performance summary.
4.18 Admin and Admin Supervisor (proposed extension beyond the original detailed screens)
Admin - Admin dashboard. - User list and user details. - Role
assignment. - Permission matrix. - Client/organization overview. -
Ticket monitoring. - Assign/reassign/escalate actions. - Service
category and priority configuration (proposed). - Audit event list. -
Reports overview.

Admin Supervisor - Operations dashboard. - Unassigned ticket
queue. - Technician workload. - Assignment/reassignment. - Escalated
ticket queue. - SLA monitoring. - Service activity review. - RMA
review. - Closure review. - Pending approvals.

The original KT documents administrator ticket actions but does not
define a full permission matrix or a separate Admin Supervisor role.
Treat these as proposed screens and confirm business rules.

4.19 Estimates, invoices and payments (proposed extension)
This finance module is a new requirement from the product discussion,
not a complete module documented in the original KT.

Estimate/quotation - Create estimate against a ticket. - Labour
charges. - Visit charges. - Spare-part charges. - Additional approved
charges. - Discount. - Tax. - Estimate total. - Client
approval/rejection state.

Invoice - Generate invoice from approved job/estimate data. -
Invoice number and date. - Client and ticket reference. - Line items. -
Tax and discount. - Total amount. - Amount paid. - Outstanding amount. -
Invoice status. - Receipt/document preview (mock).

Payments - Advance payment. - Partial payment. - Full payment. -
Payment history. - Payment method label. - Demo transaction reference. -
Pending, successful, failed and refunded states. - Outstanding
balance. - Refund record. - Payment allocation to invoice.

Frontend demo rules - Clearly label all transactions as DEMO. - No
real UPI, card, bank or payment gateway calls. - Use integer minor units
(paise) for calculations. - Failed transactions do not increase paid
amount. - Outstanding = invoice total − successful payment
allocations. - Refunds remain linked to the original transaction. -
Payment events appear in the relevant ticket and invoice history.

Screens - Estimate List. - Create/Edit Estimate. - Estimate Details
and Approval. - Invoice List. - Invoice Details. - Payment Summary. -
Record Demo Payment. - Payment History. - Payment Receipt. - Refund
Details (proposed). - Outstanding Balances.

4.20 Audit and activity tracking
Original KT Ticket management includes maintaining complete audit
history and recording engineer activities.

Proposed expanded frontend event history - Ticket created. - Ticket
assigned/reassigned. - Assignment accepted/rejected. - Visit
scheduled/rescheduled. - Ticket status changed. - Service note added. -
Image attached. - Spare part added. - RMA submitted/status changed. -
Closure submitted/approved. - Estimate created/approved. - Invoice
created. - Demo payment recorded/failed/refunded. - Profile or role demo
state changed where appropriate.

Each mock event should include: - Event ID. - Actor user ID. - Actor
display name. - Actor role. - Entity type and entity ID. - Action. -
Previous value and new value when applicable. - Timestamp. -
Reason/remarks when applicable.

Audit records should be append-only within the mock repository.
Corrections should add a compensating event instead of silently
rewriting the earlier event.

5. Complete screen inventory
The following list is the recommended screen inventory. "Original" means
directly named or clearly described in the KT. "Proposed" means added
for the requested expanded prototype.

Area Screen Scope

Startup Splash Original

Authentication Login Original

Authentication Forgot Password Original

Authentication Change Password Original

Authentication Demo Role Selection / Proposed
Role Switcher

Client Customer Dashboard Original

Client Add Ticket Original

Client Request List Original

Client Ticket Details Original

Client Notifications Original

Client Customer Profile Original

Client Feedback Original

Client Call Request List Original

Client Service History Described dashboard
access; dedicated screen
proposed

Client Equipment/Asset Details Proposed expansion of
ticket product information

Technician Engineer Dashboard Original

Technician My Tickets Original

Technician Ticket Details Original

Technician Assign Ticket / Original
Acceptance

Technician Service Scheduling Original

Technician Engineer Profile Original

Technician My Team Original

Technician Notifications Original

Technician Order Details Original

Technician Update Ticket Status Original function

Technician Inspection/Diagnosis Derived from ticket
service information

Technician Service Notes Derived from root
cause/resolution/remarks

Technician Service Image Upload Original function

Technician Spare Parts List Original

Technician Add Spare Part Original

Technician RMA Request Original

Technician Closure Order Details Original

Chat Chat List Original

Chat Chat Thread Original

Chat Invite Users Original

Chat Image Viewer Original

Chat Delete Dialog Original

Chat Chat Details Original

Chat Empty State Original

Video Jitsi Meeting / Video Original
Support

Manager Manager Dashboard Proposed

Manager Client List / Details Proposed

Manager Job Monitoring Proposed

Manager Technician Workload / Proposed
Schedule

Manager Estimate Review Proposed

Manager Expense Review Proposed

Manager Invoice / Payment Proposed
Overview

Admin Admin Dashboard Dashboard/actions
documented; full layout
proposed

Admin User Management Proposed

Admin Role / Permission Proposed
Management

Admin Organization Management Proposed

Admin Ticket Monitoring / Original actions; expanded
Assignment screens proposed

Admin Escalation Queue Original action; dedicated
screen proposed

Admin Reports Proposed

Admin Audit Log Ticket audit is original;
expanded viewer proposed

Admin Supervisor Operations Dashboard Proposed

Admin Supervisor Unassigned Ticket Queue Proposed

Admin Supervisor Technician Assignment Proposed

Admin Supervisor SLA / Escalation Proposed
Monitoring

Admin Supervisor RMA Approval Approval process
documented; role
assignment proposed

Admin Supervisor Closure Review Approval role proposed

Finance Estimate List / Details Proposed

Finance Create Estimate Proposed

Finance Invoice List / Details Proposed

Finance Payment Summary Proposed

Finance Record Demo Payment Proposed

Finance Payment History / Proposed
Receipt

Finance Refund Details Proposed

Finance Outstanding Balances Proposed

Shared Search / Filter Bottom Original functions;
Sheets reusable UI

Shared Confirmation Dialogs Original component pattern

Shared Loading / Error / Empty Original error/empty
States handling

Shared Attachment Picker / Original attachment
Preview function

Shared Timeline Component Original ticket history
function

Shared Reusable App Navigation Original reusable
component concept
6. Role navigation proposal
This is a proposed navigation layout for the expanded prototype. The
original KT identifies role-specific dashboards, but does not prescribe
these exact bottom-navigation tabs.

Role Suggested primary navigation

Client Home · Tickets · Payments · Chat ·
Profile

Manager Overview · Clients · Jobs · Team ·
Finance

Admin Dashboard · Users · Operations ·
Reports · Settings

Admin Supervisor Overview · Queue · Technicians ·
Approvals · Alerts

Technician Home · My Jobs · Schedule · Parts ·
Profile
Navigation must only show modules available to the selected demo role.
Use route guards and presentation-level permission checks in the
prototype, while documenting that production authorization must be
enforced server-side.

7. Ticket lifecycle and mock business rules
7.1 KT lifecycle
Customer raises complaint → Ticket Created → Admin Reviews → Engineer
Assigned → Engineer Accepts → Visit Scheduled → Site Visit → Inspection
& Diagnosis → Repair Activity → Spare Parts/RMA if needed → Repair
Completed → Closure Submitted → Verification → Ticket Closed.

7.2 Related documented rules
Engineer cannot schedule before accepting.
Customer cannot modify a closed ticket.
Only assigned engineer may update the ticket.
RMA requests require a reason.
Spare parts must belong to inventory.
Ticket cannot be closed without engineer remarks.
Required images must be uploaded before closure if configured as
mandatory.
Invalid spare part selection must prevent submission.
Spare quantity must be greater than zero.
Closure resolution must be entered.
Required closure remarks must be completed.
7.3 Mock event behavior
Every important action updates the relevant mock entity and adds an
event to the related timeline. For example, accepting an assignment
updates the assignment state, ticket state where configured, and event
history. The UI must not create contradictory copies of the same status
in different feature stores.

8. Frontend-only mock data specification
8.1 Suggested mock entities
User
Role
Permission
Organization
Client
Site/Service Address
Product/Asset
Ticket
Ticket Event
Assignment
Visit
Work Log
Attachment Metadata
Spare Part
Spare Part Usage
RMA Request
Closure Report
Feedback
Conversation
Message
Notification
Estimate
Invoice
Payment Transaction
Payment Allocation
Refund
Audit Event
8.2 Suggested seed volume
These are proposed demo quantities, not real operational data:

Entity Suggested records

Users 20
Client organizations 8
Assets 15
Tickets 30
Assignments 20
Visits 15
Work logs 60
Spare part SKUs 20
RMA requests 8
Invoices 15
Payment transactions 25
Conversations 12
Notifications 40

8.3 Mock repository behavior
Seed data once during app bootstrap.
Use stable IDs and deterministic demo records.
Share one mock store across all feature repositories.
Expose immutable state to Riverpod.
Keep mutations inside repository methods or domain use cases.
Recalculate dashboard summaries from the shared records.
Add event records for state-changing operations.
Avoid duplicating the same ticket, invoice or payment data in
separate screens.
Provide a reset-demo-data action for repeatable testing.
Do not imply data survives reinstall or app clearing unless
persistence is deliberately added.
9. Flutter architecture and implementation rules
9.1 Stack
Flutter.
Riverpod for state management and dependency injection.
Riverpod code generation where useful.
go_router for navigation.
Clean Architecture with feature-first modules.
Mock repositories and local in-memory data store.
Flutter built-in animation APIs and the animations package.
fl_chart for dashboard charts.
intl for dates and currency formatting.
flutter_svg for SVG assets where required.
Confirm installed Flutter/Dart SDK compatibility and current package
versions before adding dependencies.

9.2 Suggested folder structure
lib/
  main.dart
  app/
    app.dart
    bootstrap.dart
    router/
      app_router.dart
      role_routes.dart
    theme/
      app_theme.dart
      app_colors.dart
      app_typography.dart
      app_spacing.dart
      app_radius.dart
      app_motion.dart
  core/
    constants/
    errors/
    extensions/
    permissions/
    utils/
    widgets/
  shared/
    enums/
    models/
    mock_data/
    providers/
  features/
    authentication/
    role_management/
    dashboard/
    clients/
    assets/
    tickets/
    assignments/
    workforce/
    scheduling/
    service_activity/
    spare_parts/
    rma/
    closure/
    feedback/
    chat/
    video_support/
    notifications/
    team/
    profile/
    estimates/
    invoices/
    payments/
    audit_logs/
    reports/
    settings/
Each feature should use the following pattern where appropriate:

feature_name/
  data/
    datasources/
      mock_feature_datasource.dart
    repositories/
      mock_feature_repository.dart
  domain/
    entities/
    repositories/
      feature_repository.dart
    usecases/
  presentation/
    providers/
    screens/
    widgets/
Do not create empty layers without a purpose. Simple display-only
features may use a smaller structure. Keep domain entities and
repository contracts independent from Flutter UI.

9.3 Riverpod conventions
Provider for repository/dependency injection.
Notifier for synchronous in-memory state.
AsyncNotifier for asynchronous mock loading or simulated
operations.
Family providers for entity-specific state where appropriate.
Immutable models.
Small feature-focused controllers.
Screens watch providers and call controller methods.
Do not place business rules inside widgets.
Do not access the mock store directly from screens.
9.4 Future backend migration
Define repository interfaces in the domain layer now. Implement them
with in-memory repositories for this phase. In a future backend phase,
provide API-backed repository implementations behind the same contracts.

Do not add MongoDB drivers or direct database access to Flutter. MongoDB
belongs behind a trusted backend API in a later phase.

10. Visual design system
The supplied mobile reference image is the design source for the new
FIMER Care UI.

10.1 Visual direction
Light, clean and premium.
White and very light grey page surfaces.
Cobalt/royal blue primary color.
Dark navy text.
Clear typography and compact content hierarchy.
Rounded cards with subtle elevation.
Thin neutral borders.
Minimal gradients, glossy highlights and restrained parallax only
where appropriate.
Avoid the previous dark-purple glassmorphism concept as the primary
application theme.
10.2 Proposed design tokens
Token Value Use

Primary #2457D6 Main buttons and active navigation
Primary Dark #183B98 Strong emphasis
Accent #5C8DFA Highlights
Background #F6F8FC Screen background
Surface #FFFFFF Cards and sheets
Main Text #18243A Headings/body
Secondary Text #788399 Supporting text
Border #E6EAF2 Dividers and outlines
Success #159B72 Paid/completed
Warning #E5A13B Pending
Error #DC5365 Failed/rejected

Typography: Inter, bundled locally.
Spacing scale: 4, 8, 12, 16, 20, 24, 32.
Card radius: 12--16.
Primary button height: approximately 48--52.
Use consistent icon sizing and touch targets.

10.3 Shared reusable widgets
AppScaffold.
AppHeader.
RoleSwitcher.
AppBottomNavigation.
PrimaryButton and SecondaryButton.
AppTextField.
AppDropdown.
SearchField.
FilterChipRow.
MetricCard.
TicketCard.
StatusBadge.
UserAvatar.
TimelineWidget.
PaymentSummaryCard.
InvoiceCard.
AttachmentGrid.
ChatMessageBubble.
NotificationTile.
EmptyStateWidget.
LoadingSkeleton.
ConfirmationBottomSheet.
ErrorStateWidget.
Presentation widgets should remain reusable and generic. Keep
workflow-specific logic in feature controllers and domain use cases.

11. Motion and interaction guidelines
Use animation to improve feedback, not to decorate every element.

Page transition: fade/slide, approximately 180--240 ms.
Card entrance: subtle staggered fade/slide.
Dashboard metric: short count-up animation.
Ticket status: AnimatedSwitcher or AnimatedContainer.
Timeline: restrained progress animation.
Bottom sheet: native modal transition.
Payment result: clear success/failure state animation.
Hero transition: use selectively for ticket or asset imagery.
Parallax: subtle movement on a dashboard hero/image only, not on
operational forms.
Respect reduced-motion accessibility settings.
Avoid continuous animations that distract technicians during field
work.
Recommended tools: Flutter AnimatedSwitcher, AnimatedContainer,
AnimatedSize, Hero, TweenAnimationBuilder and Flutter's
animations package.

12. Error, loading, empty and validation states
The original KT describes handling for connectivity errors, API timeout,
upload failures, invalid tickets, unauthorized sessions, invalid spare
parts, missing quantities, Firebase initialization and storage errors.

In the mock prototype, represent relevant UI states without making
network calls:

Loading skeleton.
Empty ticket list.
Empty chat.
No notifications.
Invalid login.
Required-field validation.
Invalid spare part.
Quantity missing or zero.
Image attachment failure simulation.
Session expired simulation.
Permission denied state.
Duplicate submission prevention.
Demo payment pending/failed/success.
Retry action for simulated failures.
Do not show a real connectivity error when the feature is fully local
and does not require network access.

13. Testing and quality checklist
Architecture
Feature-first structure is in place.
Domain contracts are separate from mock implementations.
Screens do not directly mutate data.
Riverpod providers are scoped and focused.
Shared widgets do not contain business-specific workflows.
Roles and navigation
Client demo session works.
Manager demo session works.
Admin demo session works.
Admin Supervisor demo session works.
Technician demo session works.
Role switcher works for multi-role demo users.
Navigation and visible actions update with selected role.
Core service workflow
Client can create a ticket.
Ticket appears in the shared ticket list.
Admin can assign/reassign in the mock workflow.
Technician can accept/reject.
Technician cannot schedule before accepting.
Technician can schedule and update service progress.
Ticket timeline reflects each action.
Spare part validation works.
RMA form validates required fields.
Closure validates required information.
Finance prototype
Estimate can be created and reviewed.
Invoice totals calculate correctly.
Multiple partial payments are supported.
Failed demo payment does not increase paid total.
Outstanding amount is correct.
Refund remains linked to original payment.
Demo transaction is visibly labelled.
Shared functionality
Chat messages update conversation preview.
Notifications update unread count.
Feedback is available after closure.
Empty/loading/error states are present.
Reset demo data works.
Dashboard metrics derive from shared mock data.
Quality
Unit tests cover ticket transitions.
Unit tests cover payment calculations.
Unit tests cover role visibility rules.
Widget tests cover key screens.
No avoidable analyzer warnings.
Layout works on common phone sizes.
Text scaling and accessibility are considered.
Reduced-motion settings are respected.
14. Recommended implementation phases
Phase 1 --- Foundation
Flutter project setup.
Riverpod and routing.
Clean Architecture base.
Theme tokens.
Reusable components.
Mock database/store and seed fixtures.
Demo authentication and role switcher.
Phase 2 --- Original core KT workflow
Client dashboard and ticket creation.
Request list and ticket details.
Engineer dashboard and My Tickets.
Assignment, acceptance/rejection and scheduling.
Ticket status, activity timeline and attachments.
Phase 3 --- Field service modules
Service notes and image upload.
Spare parts.
RMA.
Closure order.
My Team and profile.
Feedback.
Phase 4 --- Communication
Chat list/thread/details.
Invite users and image viewer.
Notifications.
Video support mock screen.
Phase 5 --- Proposed expanded roles
Manager dashboard and workflows.
Admin dashboard and user management concepts.
Admin Supervisor operations and approval queue.
Role/permission presentation and demo role switching.
Phase 6 --- Proposed financial module
Estimates.
Invoices.
Advance/partial/full demo payments.
Payment history and receipts.
Outstanding balance and refund views.
Finance dashboard.
Phase 7 --- Polish and QA
Analytics charts.
Audit event viewer.
Motion and parallax.
Responsive layouts.
Error/empty/loading states.
Unit and widget tests.
Demo data reset and end-to-end workflow validation.
15. Decisions to confirm before production
The following points are not sufficiently defined by the original KT and
must not be silently assumed:

Is Manager an internal operations manager or a client-side account
manager?
What is the exact permission difference between Admin and Admin
Supervisor?
Who can assign, reassign, escalate, approve RMA and approve closure?
Can a ticket have multiple technicians or multiple visits?
Which ticket status transitions are mandatory and which are
optional?
Are estimates and invoices part of the actual FIMER business
process?
Which payment modes and gateway will be used in production?
Are technicians allowed to record job expenses, and who approves
them?
Is location tracking required? If yes, define consent, active-job
boundaries and retention.
Which data should remain available offline and how should
conflicting updates be resolved?
16. Final implementation principle
Build the prototype around one shared mock data model and consistent
feature contracts.

A ticket should be the central reference connecting: - Client and
service location. - Product/equipment. - Manager and technician
assignments. - Visits and service activity. - Attachments and timeline
events. - Spare parts and RMA. - Closure report and feedback. - Proposed
estimate, invoice and payment records. - Chat and notifications.

The UI must reflect changes consistently across all relevant role
dashboards. The prototype is frontend-only; the future backend can
replace mock repository implementations without forcing a redesign of
the screens or domain contracts.

End of specification.
</pasted_content id="e112">

analysis and crate an mock data accodnly and crate json and ui as well

This is how Claude Code surfaces messages the user sends mid-turn — within the running turn, often alongside the next tool result, rather than as a separate conversation turn. Address the message above as you continue this turn.