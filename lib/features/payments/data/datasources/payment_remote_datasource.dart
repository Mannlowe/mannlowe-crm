import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/payment_allocation.dart';
import '../../domain/entities/payment_transaction.dart';
import '../../domain/entities/refund.dart';
import '../models/payment_transaction_json.dart';

class PaymentRemoteDataSource {
  PaymentRemoteDataSource(ApiClient api)
      : payments = RemoteCollection(api, 'payments', decode: PaymentTransactionJson.decode, encode: PaymentTransactionJson.encode),
        allocations = RemoteCollection(api, 'payment-allocations', decode: PaymentAllocationJson.decode, encode: PaymentAllocationJson.encode),
        refunds = RemoteCollection(api, 'refunds', decode: RefundJson.decode, encode: RefundJson.encode);
  final RemoteCollection<PaymentTransaction> payments;
  final RemoteCollection<PaymentAllocation> allocations;
  final RemoteCollection<Refund> refunds;
}
