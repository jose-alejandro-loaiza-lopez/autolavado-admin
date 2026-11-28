import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/clock.dart';
import '../entities/order_status.dart';
import '../entities/payment_method.dart';
import '../entities/wash_order.dart';
import '../repositories/business_settings_repository.dart';
import '../repositories/wash_order_repository.dart';

/// Cierra una orden, recalcula totales y registra el pago.
class CompleteOrder {
  CompleteOrder({
    required WashOrderRepository repository,
    required BusinessSettingsRepository settingsRepository,
    Clock clock = systemClock,
  })  : _repository = repository,
        _settingsRepository = settingsRepository,
        _clock = clock;

  final WashOrderRepository _repository;
  final BusinessSettingsRepository _settingsRepository;
  final Clock _clock;

  Future<Result<WashOrder>> call({
    required int id,
    required PaymentMethod paymentMethod,
    double discount = 0,
    String notes = '',
  }) async {
    if (paymentMethod == PaymentMethod.unknown) {
      return const Failure(
        ValidationException('Seleccione el método de pago'),
      );
    }

    final order = await _repository.getById(id);
    if (order == null) {
      return const Failure(ValidationException('La orden no existe'));
    }
    if (order.status == OrderStatus.completed) {
      return const Failure(ValidationException('La orden ya fue cobrada'));
    }
    if (order.status == OrderStatus.canceled) {
      return const Failure(ValidationException('La orden fue cancelada'));
    }

    try {
      final settings = await _settingsRepository.get();
      final totals = WashOrder.calculateTotals(
        items: order.items,
        discount: discount,
        taxRate: settings.taxRate,
      );
      final updated = order.copyWith(
        status: OrderStatus.completed,
        startedAt: order.startedAt ?? _clock(),
        completedAt: _clock(),
        subtotal: totals.subtotal,
        discount: totals.discount,
        tax: totals.tax,
        total: totals.total,
        paymentMethod: paymentMethod,
        notes: notes.trim().isEmpty ? order.notes : notes.trim(),
      );
      await _repository.update(updated);
      return Success(updated);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo cerrar la orden'),
      );
    }
  }
}
