import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoice_repository.dart';
import '../datasources/invoice_remote_datasource.dart';

class InvoiceRepositoryImpl implements InvoiceRepository {
  InvoiceRepositoryImpl(this._ds);
  final InvoiceRemoteDataSource _ds;

  @override
  Future<List<Invoice>> getInvoices({String? orgId, String? ticketId}) =>
      _ds.invoices.list(where: {'orgId': ?orgId, 'ticketId': ?ticketId});
  @override
  Future<Invoice> getInvoice(String id) => _ds.invoices.get(id);
  @override
  Future<Invoice> createInvoice(Invoice i) => _ds.invoices.create(i);
}
