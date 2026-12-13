import '../entities/wash_order.dart';

/// Resumen agregado de un periodo.
class OrderSummary {
  const OrderSummary({
    required this.count,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.averageTicket,
  });

  final int count;
  final double subtotal;
  final double tax;
  final double total;
  final double averageTicket;
}

/// Agrupación de ingresos por una dimensión (servicio, categoría, pago).
class OrderIncomeGroup {
  const OrderIncomeGroup({
    required this.name,
    required this.count,
    required this.total,
  });

  final String name;
  final int count;
  final double total;
}

/// Persistencia de las órdenes de lavado.
abstract interface class WashOrderRepository {
  Future<List<WashOrder>> getOpen();

  Future<List<WashOrder>> getAll();

  Future<List<WashOrder>> getCompletedInRange(DateTime start, DateTime end);

  /// Órdenes cerradas (completadas o canceladas) dentro de un rango.
  Future<List<WashOrder>> getHistoryInRange(DateTime start, DateTime end);

  Future<WashOrder?> getById(int id);

  Future<int> add(WashOrder order);

  Future<void> update(WashOrder order);

  Future<void> delete(int id);

  Future<void> clearAll();

  Future<OrderSummary> getSummary(DateTime start, DateTime end);

  Future<List<OrderIncomeGroup>> getIncomeByService(
    DateTime start,
    DateTime end,
  );

  Future<List<OrderIncomeGroup>> getIncomeByCategory(
    DateTime start,
    DateTime end,
  );

  Future<List<OrderIncomeGroup>> getIncomeByPaymentMethod(
    DateTime start,
    DateTime end,
  );
}
