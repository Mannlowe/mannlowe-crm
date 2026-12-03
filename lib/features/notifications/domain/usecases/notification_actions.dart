import '../../../../core/utils/unit_of_work.dart';
import '../repositories/notification_repository.dart';

class MarkNotificationsRead {
  MarkNotificationsRead(this._repo, this._uow);
  final NotificationRepository _repo;
  final UnitOfWork _uow;

  Future<void> one(String id, {required String userId}) async {
    final all = await _repo.getAll(userId: userId);
    final n = all.where((n) => n.id == id && !n.read);
    for (final item in n) {
      await _repo.update(item.copyWith(read: true));
    }
  }

  Future<void> all({required String userId}) => _uow.run(() async {
        for (final n in (await _repo.getAll(userId: userId)).where((n) => !n.read)) {
          await _repo.update(n.copyWith(read: true));
        }
      });
}
