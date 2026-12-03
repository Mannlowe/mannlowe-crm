import '../../domain/entities/part_usage.dart';
import '../../domain/entities/spare_part.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../datasources/inventory_remote_datasource.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl(this._ds);
  final InventoryRemoteDataSource _ds;

  @override
  Future<List<SparePart>> getParts() => _ds.parts.list();
  @override
  Future<SparePart> getPart(String id) => _ds.parts.get(id);
  @override
  Future<SparePart> createPart(SparePart p) => _ds.parts.create(p);
  @override
  Future<SparePart> updatePart(SparePart p) => _ds.parts.update(p.id, p);

  @override
  Future<List<PartUsage>> getUsages({String? ticketId}) => _ds.usages.list(where: {'ticketId': ?ticketId});
  @override
  Future<PartUsage> addUsage(PartUsage u) => _ds.usages.create(u);
  @override
  Future<PartUsage> updateUsage(PartUsage u) => _ds.usages.update(u.id, u);
}
