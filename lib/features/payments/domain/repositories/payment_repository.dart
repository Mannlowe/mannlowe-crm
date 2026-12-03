import '../entities/payment_allocation.dart';
import '../entities/payment_transaction.dart';
import '../entities/refund.dart';

abstract interface class PaymentRepository {
  Future<List<PaymentTransaction>> getPayments({String? invoiceId, String? orgId, String? ticketId});
  Future<PaymentTransaction> getPayment(String id);

  /// Server assigns id and DEMO reference when blank / a bare prefix.
  Future<PaymentTransaction> createPayment(PaymentTransaction txn);
  Future<PaymentTransaction> updatePayment(PaymentTransaction txn);

  Future<List<PaymentAllocation>> getAllocations({String? invoiceId, String? paymentId});
  Future<PaymentAllocation> createAllocation(PaymentAllocation allocation);

  Future<List<Refund>> getRefunds({String? paymentId, String? invoiceId});
  Future<Refund> createRefund(Refund refund);
}
