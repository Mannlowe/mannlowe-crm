import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/invoice.dart';
import '../models/invoice_json.dart';

class InvoiceRemoteDataSource {
  InvoiceRemoteDataSource(ApiClient api)
      : invoices = RemoteCollection(api, 'invoices', decode: InvoiceJson.decode, encode: InvoiceJson.encode);
  final RemoteCollection<Invoice> invoices;
}
