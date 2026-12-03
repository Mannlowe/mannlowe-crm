import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../domain/entities/payment_allocation.dart';
import '../../domain/entities/payment_transaction.dart';
import '../../domain/entities/refund.dart';

abstract final class PaymentTransactionJson {
  static PaymentTransaction decode(Json j) => PaymentTransaction(
        id: j['id'] as String,
        orgId: j['orgId'] as String,
        ticketId: j['ticketId'] as String,
        invoiceId: j['invoiceId'] as String?,
        amountPaise: j['amountPaise'] as int,
        method: enumByName(PaymentMethod.values, j['method']),
        status: enumByName(PaymentStatus.values, j['status']),
        kind: enumByName(PaymentKind.values, j['kind']),
        createdAt: dateOf(j['createdAt']),
        reference: j['reference'] as String,
        payerId: j['payerId'] as String,
        failureReason: j['failureReason'] as String?,
      );

  static Json encode(PaymentTransaction t) => {
        'id': t.id,
        'orgId': t.orgId,
        'ticketId': t.ticketId,
        'invoiceId': t.invoiceId,
        'amountPaise': t.amountPaise,
        'method': t.method.name,
        'status': t.status.name,
        'kind': t.kind.name,
        'createdAt': t.createdAt.toIso8601String(),
        'reference': t.reference,
        'payerId': t.payerId,
        'failureReason': t.failureReason,
        'demo': true,
      };
}

abstract final class PaymentAllocationJson {
  static PaymentAllocation decode(Json j) => PaymentAllocation(
        id: j['id'] as String,
        paymentId: j['paymentId'] as String,
        invoiceId: j['invoiceId'] as String,
        amountPaise: j['amountPaise'] as int,
        at: dateOf(j['at']),
      );

  static Json encode(PaymentAllocation a) => {
        'id': a.id,
        'paymentId': a.paymentId,
        'invoiceId': a.invoiceId,
        'amountPaise': a.amountPaise,
        'at': a.at.toIso8601String(),
      };
}

abstract final class RefundJson {
  static Refund decode(Json j) => Refund(
        id: j['id'] as String,
        paymentId: j['paymentId'] as String,
        invoiceId: j['invoiceId'] as String?,
        amountPaise: j['amountPaise'] as int,
        reason: j['reason'] as String,
        issuedBy: j['issuedBy'] as String,
        createdAt: dateOf(j['createdAt']),
        reference: j['reference'] as String,
      );

  static Json encode(Refund r) => {
        'id': r.id,
        'paymentId': r.paymentId,
        'invoiceId': r.invoiceId,
        'amountPaise': r.amountPaise,
        'reason': r.reason,
        'issuedBy': r.issuedBy,
        'createdAt': r.createdAt.toIso8601String(),
        'reference': r.reference,
        'demo': true,
      };
}
