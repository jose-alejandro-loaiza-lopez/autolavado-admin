import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../repositories/wash_order_repository.dart';

/// Borra todo el historial de órdenes.
class ClearOrders {
  ClearOrders({required WashOrderRepository repository})
      : _repository = repository;

  final WashOrderRepository _repository;

  Future<Result<void>> call() async {
    try {
      await _repository.clearAll();
      return const Success(null);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo borrar el historial'),
      );
    }
  }
}
