import 'package:autolavado_admin/domain/entities/order_status.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/repositories/wash_order_repository.dart';

class FakeWashOrderRepository implements WashOrderRepository {
  FakeWashOrderRepository({List<WashOrder> orders = const []})
      : _orders = [...orders];

  final List<WashOrder> _orders;
  int _nextId = 1;

  List<WashOrder> get orders => List.unmodifiable(_orders);

  @override
  Future<List<WashOrder>> getOpen() async {
    return _orders.where((order) => order.isOpen).toList();
  }

  @override
  Future<List<WashOrder>> getAll() async => [..._orders];

  @override
  Future<List<WashOrder>> getCompletedInRange(
    DateTime start,
    DateTime end,
  ) async {
    return _orders.where((order) {
      if (order.status != OrderStatus.completed) return false;
      final closed = order.completedAt;
      if (closed == null) return false;
      return !closed.isBefore(start) && !closed.isAfter(end);
    }).toList();
  }

  @override
  Future<List<WashOrder>> getHistoryInRange(
    DateTime start,
    DateTime end,
  ) async {
    return _orders.where((order) {
      if (order.status != OrderStatus.completed &&
          order.status != OrderStatus.canceled) {
        return false;
      }
      final closed = order.completedAt;
      if (closed == null) return false;
      return !closed.isBefore(start) && !closed.isAfter(end);
    }).toList();
  }

  @override
  Future<WashOrder?> getById(int id) async {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  @override
  Future<int> add(WashOrder order) async {
    final id = _nextId++;
    _orders.add(order.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(WashOrder order) async {
    final index = _orders.indexWhere((item) => item.id == order.id);
    if (index >= 0) _orders[index] = order;
  }

  @override
  Future<void> delete(int id) async {
    _orders.removeWhere((order) => order.id == id);
  }

  @override
  Future<void> clearAll() async {
    _orders.clear();
  }

  @override
  Future<OrderSummary> getSummary(DateTime start, DateTime end) async {
    final completed = await getCompletedInRange(start, end);
    final subtotal = completed.fold<double>(0, (s, o) => s + o.subtotal);
    final tax = completed.fold<double>(0, (s, o) => s + o.tax);
    final total = completed.fold<double>(0, (s, o) => s + o.total);
    return OrderSummary(
      count: completed.length,
      subtotal: subtotal,
      tax: tax,
      total: total,
      averageTicket: completed.isEmpty ? 0 : total / completed.length,
    );
  }

  @override
  Future<List<OrderIncomeGroup>> getIncomeByService(
    DateTime start,
    DateTime end,
  ) async {
    final completed = await getCompletedInRange(start, end);
    final groups = <String, List<double>>{};
    for (final order in completed) {
      for (final item in order.items) {
        groups.putIfAbsent(item.serviceName, () => [0, 0]);
        groups[item.serviceName]![0] += item.quantity;
        groups[item.serviceName]![1] += item.lineTotal;
      }
    }
    return groups.entries
        .map((entry) => OrderIncomeGroup(
              name: entry.key,
              count: entry.value[0].toInt(),
              total: entry.value[1],
            ))
        .toList();
  }

  @override
  Future<List<OrderIncomeGroup>> getIncomeByCategory(
    DateTime start,
    DateTime end,
  ) async {
    final completed = await getCompletedInRange(start, end);
    final groups = <int?, List<double>>{};
    for (final order in completed) {
      groups.putIfAbsent(order.categoryId, () => [0, 0]);
      groups[order.categoryId]![0] += 1;
      groups[order.categoryId]![1] += order.total;
    }
    return groups.entries
        .map((entry) => OrderIncomeGroup(
              name: entry.key?.toString() ?? 'Sin categoría',
              count: entry.value[0].toInt(),
              total: entry.value[1],
            ))
        .toList();
  }

  @override
  Future<List<OrderIncomeGroup>> getIncomeByPaymentMethod(
    DateTime start,
    DateTime end,
  ) async {
    final completed = await getCompletedInRange(start, end);
    final groups = <String, List<double>>{};
    for (final order in completed) {
      final name = order.paymentMethod.label;
      groups.putIfAbsent(name, () => [0, 0]);
      groups[name]![0] += 1;
      groups[name]![1] += order.total;
    }
    return groups.entries
        .map((entry) => OrderIncomeGroup(
              name: entry.key,
              count: entry.value[0].toInt(),
              total: entry.value[1],
            ))
        .toList();
  }
}
