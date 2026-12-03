// Visual review of a batch of screens:
//   CAPTURE=<dir> [ONLY=name,name] flutter test test/screenshots/batch_capture_test.dart
import 'dart:io';

import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/assets/presentation/screens/asset_details_screen.dart';
import 'package:fimer_care/features/assets/presentation/screens/assets_screen.dart';
import 'package:fimer_care/features/assignments/presentation/screens/assign_technician_screen.dart';
import 'package:fimer_care/features/closure/presentation/screens/closure_order_screen.dart';
import 'package:fimer_care/features/closure/presentation/screens/closure_review_screen.dart';
import 'package:fimer_care/features/closure/presentation/screens/supervisor_approvals_screen.dart';
import 'package:fimer_care/features/scheduling/presentation/screens/job_progress_screen.dart';
import 'package:fimer_care/features/dashboard/presentation/screens/technician_home_screen.dart';
import 'package:fimer_care/features/estimates/presentation/screens/create_estimate_screen.dart';
import 'package:fimer_care/features/invoices/presentation/screens/invoice_details_screen.dart';
import 'package:fimer_care/features/inventory/presentation/screens/add_spare_part_screen.dart';
import 'package:fimer_care/features/inventory/presentation/screens/technician_parts_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/client_payments_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/manager_finance_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/pay_invoice_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/payment_receipt_screen.dart';
import 'package:fimer_care/features/scheduling/presentation/screens/technician_schedule_screen.dart';
import 'package:fimer_care/features/service_activity/presentation/screens/inspection_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/technician_jobs_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/create_ticket_screen.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

typedef _Shot = (String name, UserRole role, String? email, Widget screen, double height);

final _shots = <_Shot>[
  ('create_ticket', UserRole.client, null, const CreateTicketScreen(), 1500),
  ('assets', UserRole.client, null, const AssetsScreen(), 844),
  ('asset', UserRole.client, null, const AssetDetailsScreen(assetId: 'a01'), 1200),
  ('assign', UserRole.supervisor, null, const AssignTechnicianScreen(ticketId: 'tkt-028'), 1100),
  ('progress', UserRole.technician, 'lakshmi.reddy@fimer-care.example', const JobProgressScreen(ticketId: 'tkt-021'), 844),
  ('closure_order', UserRole.technician, 'imran.qureshi@fimer-care.example', const ClosureOrderScreen(ticketId: 'tkt-019'), 1600),
  ('closure_review', UserRole.supervisor, null, const ClosureReviewScreen(ticketId: 'tkt-016'), 1500),
  ('approvals', UserRole.supervisor, null, const SupervisorApprovalsScreen(), 844),
  ('tech_home', UserRole.technician, null, const TechnicianHomeScreen(), 1500),
  ('tech_jobs', UserRole.technician, null, const TechnicianJobsScreen(), 1200),
  ('tech_schedule', UserRole.technician, null, const TechnicianScheduleScreen(), 844),
  ('tech_parts', UserRole.technician, null, const TechnicianPartsScreen(), 844),
  ('add_part', UserRole.technician, 'lakshmi.reddy@fimer-care.example', const AddSparePartScreen(ticketId: 'tkt-021'), 844),
  ('inspection', UserRole.technician, 'lakshmi.reddy@fimer-care.example', const InspectionScreen(ticketId: 'tkt-021'), 1300),
  ('client_payments', UserRole.client, null, const ClientPaymentsScreen(), 1400),
  ('pay_invoice', UserRole.client, 'kavya.menon@client.example', const PayInvoiceScreen(invoiceId: 'inv-014'), 1300),
  ('receipt', UserRole.manager, null, const PaymentReceiptScreen(paymentId: 'pay-001'), 1000),
  ('invoice', UserRole.client, null, const InvoiceDetailsScreen(invoiceId: 'inv-001'), 1400),
  ('estimate_new', UserRole.supervisor, null, const CreateEstimateScreen(ticketId: 'tkt-028'), 1200),
  ('manager_finance', UserRole.manager, null, const ManagerFinanceScreen(), 1600),
];

void main() {
  final dir = Platform.environment['CAPTURE'];
  final only = Platform.environment['ONLY']?.split(',').toSet();

  for (final (name, role, email, screen, height) in _shots) {
    testWidgets('capture $name', (tester) async {
      final h = await ScreenHarness.pump(tester, role: role, email: email, screen: AppDataGate(child: screen), size: Size(390, height));
      await h.screenshot('$dir/$name.png');
    }, skip: dir == null || (only != null && !only.contains(name)));
  }
}
