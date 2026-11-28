import '../entities/wash_order.dart';
import '../repositories/wash_order_repository.dart';

/// Historial de órdenes completadas dentro de un rango de fechas.
class GetOrderHistory {
  GetOrderHistory({required WashOrderRepository repository})
      : _repository = repository;

  final WashOrderRepository _repository;

  Future<List<WashOrder>> call({DateTime? start, DateTime? end}) {
    if (start == null || end == null) {
      return _repository.getAll();
    }
    return _repository.getCompletedInRange(start, end);
  }
}
