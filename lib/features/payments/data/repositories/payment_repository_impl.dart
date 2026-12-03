import '../../domain/entities/payment_allocation.dart';
import '../../domain/entities/payment_transaction.dart';
import '../../domain/entities/refund.dart';
import '../../domain/repositories/payment_repository.dart';
import '../datasources/payment_remote_datasource.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  PaymentRepositoryImpl(this._ds);
  final PaymentRemoteDataSource _ds;

  @override
  Future<List<PaymentTransaction>> getPayments({String? invoiceId, String? orgId, String? ticketId}) =>
      _ds.payments.list(where: {'invoiceId': ?invoiceId, 'orgId': ?orgId, 'ticketId': ?ticketId});
  @override
  Future<PaymentTransaction> getPayment(String id) => _ds.payments.get(id);
  @override
  Future<PaymentTransaction> createPayment(PaymentTransaction t) => _ds.payments.create(t);
  @override
  Future<PaymentTransaction> updatePayment(PaymentTransaction t) => _ds.payments.update(t.id, t);

  @override
  Future<List<PaymentAllocation>> getAllocations({String? invoiceId, String? paymentId}) =>
      _ds.allocations.list(where: {'invoiceId': ?invoiceId, 'paymentId': ?paymentId});
  @override
  Future<PaymentAllocation> createAllocation(PaymentAllocation a) => _ds.allocations.create(a);

  @override
  Future<List<Refund>> getRefunds({String? paymentId, String? invoiceId}) =>
      _ds.refunds.list(where: {'paymentId': ?paymentId, 'invoiceId': ?invoiceId});
  @override
  Future<Refund> createRefund(Refund r) => _ds.refunds.create(r);
}
