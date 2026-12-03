import '../entities/part_usage.dart';
import '../entities/spare_part.dart';

abstract interface class InventoryRepository {
  Future<List<SparePart>> getParts();
  Future<SparePart> getPart(String id);
  Future<SparePart> createPart(SparePart part);
  Future<SparePart> updatePart(SparePart part);

  Future<List<PartUsage>> getUsages({String? ticketId});
  Future<PartUsage> addUsage(PartUsage usage);
  Future<PartUsage> updateUsage(PartUsage usage);
}
