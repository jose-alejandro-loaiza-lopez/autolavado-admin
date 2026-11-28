import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/clock.dart';
import '../entities/order_status.dart';
import '../entities/wash_order.dart';
import '../repositories/wash_order_repository.dart';

/// Cancela una orden abierta sin cobrarla.
class CancelOrder {
  CancelOrder({
    required WashOrderRepository repository,
    Clock clock = systemClock,
  })  : _repository = repository,
        _clock = clock;

  final WashOrderRepository _repository;
  final Clock _clock;

  Future<Result<WashOrder>> call(int id) async {
    final order = await _repository.getById(id);
    if (order == null) {
      return const Failure(ValidationException('La orden no existe'));
    }
    if (!order.isOpen) {
      return const Failure(
        ValidationException('Solo se pueden cancelar órdenes abiertas'),
      );
    }

    try {
      final updated = order.copyWith(
        status: OrderStatus.canceled,
        completedAt: _clock(),
      );
      await _repository.update(updated);
      return Success(updated);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo cancelar la orden'),
      );
    }
  }
}
