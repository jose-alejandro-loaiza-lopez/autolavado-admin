import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../repositories/wash_order_repository.dart';

/// Elimina una orden y sus ítems.
class DeleteOrder {
  DeleteOrder({required WashOrderRepository repository})
      : _repository = repository;

  final WashOrderRepository _repository;

  Future<Result<void>> call(int id) async {
    try {
      await _repository.delete(id);
      return const Success(null);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo eliminar la orden'),
      );
    }
  }
}
