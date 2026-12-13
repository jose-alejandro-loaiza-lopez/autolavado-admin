import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/clock.dart';
import '../entities/order_status.dart';
import '../entities/wash_order.dart';
import '../entities/wash_order_item.dart';
import '../repositories/business_settings_repository.dart';
import '../repositories/ticket_sequence_repository.dart';
import '../repositories/wash_order_repository.dart';

/// Crea una nueva orden de lavado.
///
/// Calcula el ticket y los totales con el impuesto configurado por el negocio.
class CreateOrder {
  CreateOrder({
    required WashOrderRepository orderRepository,
    required BusinessSettingsRepository settingsRepository,
    required TicketSequenceRepository ticketSequenceRepository,
    Clock clock = systemClock,
  })  : _orderRepository = orderRepository,
        _settingsRepository = settingsRepository,
        _ticketSequenceRepository = ticketSequenceRepository,
        _clock = clock;

  final WashOrderRepository _orderRepository;
  final BusinessSettingsRepository _settingsRepository;
  final TicketSequenceRepository _ticketSequenceRepository;
  final Clock _clock;

  Future<Result<WashOrder>> call({
    required List<WashOrderItem> items,
    String customerName = '',
    String customerPhone = '',
    String customerId = '',
    String plate = '',
    int? categoryId,
    String notes = '',
    double discount = 0,
  }) async {
    final validItems = items
        .where((item) => item.serviceName.trim().isNotEmpty && item.quantity > 0)
        .toList();

    if (validItems.isEmpty) {
      return const Failure(
        ValidationException('Seleccione al menos un servicio'),
      );
    }
    if (customerName.trim().isEmpty) {
      return const Failure(
        ValidationException('Ingrese el nombre del cliente'),
      );
    }
    if (validItems.any((item) => item.unitPrice < 0)) {
      return const Failure(ValidationException('Precio inválido'));
    }

    try {
      final settings = await _settingsRepository.get();
      final totals = WashOrder.calculateTotals(
        items: validItems,
        discount: discount,
        taxRate: settings.taxRate,
      );
      final now = _clock();
      final nextNumber = await _nextTicketNumber(settings.ticketPrefix);

      final order = WashOrder(
        ticketNumber: nextNumber,
        customerName: customerName.trim(),
        customerPhone: customerPhone.trim(),
        customerId: customerId.trim(),
        plate: plate.trim().toUpperCase(),
        categoryId: categoryId,
        status: OrderStatus.pending,
        createdAt: now,
        subtotal: totals.subtotal,
        discount: totals.discount,
        tax: totals.tax,
        total: totals.total,
        notes: notes.trim(),
        items: validItems,
      );

      final id = await _orderRepository.add(order);
      return Success(order.copyWith(id: id));
    } on AppException catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(StorageException('No se pudo crear la orden'));
    }
  }

  Future<String> _nextTicketNumber(String prefix) async {
    final existing = await _orderRepository.getAll();
    final safePrefix = prefix.trim().isEmpty ? 'AL' : prefix.trim();

    // Se toma el mayor consecutivo ya usado para no repetir tickets cuando se
    // eliminan órdenes intermedias.
    var maxSequence = 0;
    for (final order in existing) {
      final match = RegExp(r'(\d+)\s*$').firstMatch(order.ticketNumber);
      final sequence = int.tryParse(match?.group(1) ?? '');
      if (sequence != null && sequence > maxSequence) {
        maxSequence = sequence;
      }
    }

    final next = await _ticketSequenceRepository.next(
      prefix: safePrefix,
      minimum: maxSequence,
    );
    return '$safePrefix-${next.toString().padLeft(4, '0')}';
  }
}
