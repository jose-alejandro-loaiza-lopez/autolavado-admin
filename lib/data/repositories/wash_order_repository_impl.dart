import '../../domain/entities/payment_method.dart';
import '../../domain/entities/wash_order.dart';
import '../../domain/entities/wash_order_item.dart';
import '../../domain/repositories/wash_order_repository.dart';
import '../local/wash_order_dao.dart';
import '../mappers/order_mappers.dart';

/// Implementación SQLite de las órdenes de lavado.
class WashOrderRepositoryImpl implements WashOrderRepository {
  WashOrderRepositoryImpl(this._dao);

  final WashOrderDao _dao;

  @override
  Future<List<WashOrder>> getOpen() async {
    return _withItems(await _dao.getOpen());
  }

  @override
  Future<List<WashOrder>> getAll() async {
    return _withItems(await _dao.getAll());
  }

  @override
  Future<List<WashOrder>> getCompletedInRange(
    DateTime start,
    DateTime end,
  ) async {
    return _withItems(await _dao.getCompletedInRange(start, end));
  }

  @override
  Future<List<WashOrder>> getHistoryInRange(
    DateTime start,
    DateTime end,
  ) async {
    return _withItems(await _dao.getHistoryInRange(start, end));
  }

  @override
  Future<WashOrder?> getById(int id) async {
    final row = await _dao.getById(id);
    if (row == null) return null;
    final items = await _dao.getItems(id);
    return WashOrderMapper.fromMap(
      row,
      items: items.map(WashOrderItemMapper.fromMap).toList(),
    );
  }

  @override
  Future<int> add(WashOrder order) {
    return _dao.insert(
      WashOrderMapper.toMap(order)..remove('id'),
      order.items.map(WashOrderItemMapper.toMap).toList(),
    );
  }

  @override
  Future<void> update(WashOrder order) async {
    final id = order.id;
    if (id == null) {
      throw ArgumentError('La orden debe tener id para actualizarse');
    }
    await _dao.update(
      WashOrderMapper.toMap(order),
      id,
      order.items.map(WashOrderItemMapper.toMap).toList(),
    );
  }

  @override
  Future<void> delete(int id) => _dao.delete(id);

  @override
  Future<void> clearAll() => _dao.clearAll();

  @override
  Future<OrderSummary> getSummary(DateTime start, DateTime end) async {
    final row = await _dao.getSummary(start, end);
    final count = (row['count'] as num? ?? 0).toInt();
    final total = (row['total'] as num? ?? 0).toDouble();
    return OrderSummary(
      count: count,
      subtotal: (row['subtotal'] as num? ?? 0).toDouble(),
      tax: (row['tax'] as num? ?? 0).toDouble(),
      total: total,
      averageTicket: count == 0 ? 0 : total / count,
    );
  }

  @override
  Future<List<OrderIncomeGroup>> getIncomeByService(
    DateTime start,
    DateTime end,
  ) async {
    return _groups(await _dao.getIncomeByService(start, end));
  }

  @override
  Future<List<OrderIncomeGroup>> getIncomeByCategory(
    DateTime start,
    DateTime end,
  ) async {
    return _groups(await _dao.getIncomeByCategory(start, end));
  }

  @override
  Future<List<OrderIncomeGroup>> getIncomeByPaymentMethod(
    DateTime start,
    DateTime end,
  ) async {
    final rows = await _dao.getIncomeByPaymentMethod(start, end);
    return rows.map((row) {
      final method = PaymentMethod.fromDb(row['name'] as String?);
      return OrderIncomeGroup(
        name: method.label.isEmpty ? 'Sin definir' : method.label,
        count: (row['count'] as num? ?? 0).toInt(),
        total: (row['total'] as num? ?? 0).toDouble(),
      );
    }).toList();
  }

  Future<List<WashOrder>> _withItems(
    List<Map<String, Object?>> rows,
  ) async {
    if (rows.isEmpty) return const [];

    final ids = rows.map((row) => row['id'] as int).toList();
    final itemRows = await _dao.getItemsForOrders(ids);

    final itemsByOrder = <int, List<WashOrderItem>>{};
    for (final row in itemRows) {
      final item = WashOrderItemMapper.fromMap(row);
      final orderId = item.orderId;
      if (orderId == null) continue;
      itemsByOrder.putIfAbsent(orderId, () => []).add(item);
    }

    return rows.map((row) {
      final id = row['id'] as int;
      return WashOrderMapper.fromMap(
        row,
        items: itemsByOrder[id] ?? const [],
      );
    }).toList();
  }

  List<OrderIncomeGroup> _groups(List<Map<String, Object?>> rows) {
    return rows.map((row) {
      final rawName = row['name'] as String?;
      return OrderIncomeGroup(
        name: (rawName == null || rawName.isEmpty) ? 'Sin definir' : rawName,
        count: (row['count'] as num? ?? 0).toInt(),
        total: (row['total'] as num? ?? 0).toDouble(),
      );
    }).toList();
  }
}
