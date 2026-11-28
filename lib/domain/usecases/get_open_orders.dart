import '../entities/wash_order.dart';
import '../repositories/wash_order_repository.dart';

/// Devuelve las órdenes abiertas (pendientes o en proceso).
class GetOpenOrders {
  GetOpenOrders({required WashOrderRepository repository})
      : _repository = repository;

  final WashOrderRepository _repository;

  Future<List<WashOrder>> call() => _repository.getOpen();
}
