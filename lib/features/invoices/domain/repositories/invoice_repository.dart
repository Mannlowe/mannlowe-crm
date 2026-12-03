import '../entities/invoice.dart';

abstract interface class InvoiceRepository {
  Future<List<Invoice>> getInvoices({String? orgId, String? ticketId});
  Future<Invoice> getInvoice(String id);

  /// Server assigns id and invoice number.
  Future<Invoice> createInvoice(Invoice invoice);
}
