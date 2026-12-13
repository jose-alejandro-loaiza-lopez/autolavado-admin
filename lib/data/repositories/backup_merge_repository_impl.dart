import 'package:sqflite/sqflite.dart';

import '../../domain/repositories/backup_merge_repository.dart';
import '../../domain/services/backup_codec.dart';
import '../local/app_database.dart';
import '../mappers/entity_mappers.dart';
import '../mappers/order_mappers.dart';

/// Importación por combinación dentro de una única transacción.
class BackupMergeRepositoryImpl implements BackupMergeRepository {
  BackupMergeRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Future<int> merge(BackupPayload payload) async {
    final db = await _database.database;
    return db.transaction<int>((txn) async {
      final categoryMap = await _mergeCategories(txn, payload);
      final serviceMap = await _mergeServices(txn, payload);
      await _mergePrices(txn, payload, categoryMap, serviceMap);
      return _mergeOrders(txn, payload, categoryMap, serviceMap);
    });
  }

  Future<Map<int, int>> _mergeCategories(
    Transaction txn,
    BackupPayload payload,
  ) async {
    final rows = await txn.query('vehicle_categories');
    final byName = <String, int>{
      for (final row in rows)
        if ((row['name'] as String?) != null && row['id'] is int)
          _key(row['name'] as String): row['id'] as int,
    };
    final map = <int, int>{};
    for (final category in payload.categories) {
      final oldId = category.id;
      if (oldId == null) continue;
      final existing = byName[_key(category.name)];
      if (existing != null) {
        map[oldId] = existing;
        continue;
      }
      final values = VehicleCategoryMapper.toMap(category)..remove('id');
      final id = await txn.insert('vehicle_categories', values);
      byName[_key(category.name)] = id;
      map[oldId] = id;
    }
    return map;
  }

  Future<Map<int, int>> _mergeServices(
    Transaction txn,
    BackupPayload payload,
  ) async {
    final rows = await txn.query('services');
    final byName = <String, int>{
      for (final row in rows)
        if ((row['name'] as String?) != null && row['id'] is int)
          _key(row['name'] as String): row['id'] as int,
    };
    final map = <int, int>{};
    for (final service in payload.services) {
      final oldId = service.id;
      if (oldId == null) continue;
      final existing = byName[_key(service.name)];
      if (existing != null) {
        map[oldId] = existing;
        continue;
      }
      final values = ServiceMapper.toMap(service)..remove('id');
      final id = await txn.insert('services', values);
      byName[_key(service.name)] = id;
      map[oldId] = id;
    }
    return map;
  }

  Future<void> _mergePrices(
    Transaction txn,
    BackupPayload payload,
    Map<int, int> categoryMap,
    Map<int, int> serviceMap,
  ) async {
    for (final price in payload.prices) {
      // Si el respaldo trae precios de catálogos que no están en el archivo, se
      // omite la fila en lugar de romper la transacción por la clave foránea.
      final serviceId = serviceMap[price.serviceId];
      final categoryId = categoryMap[price.categoryId];
      if (serviceId == null || categoryId == null) continue;
      await txn.rawInsert(
        'INSERT INTO service_prices (service_id, category_id, price) '
        'VALUES (?, ?, ?) '
        'ON CONFLICT(service_id, category_id) DO UPDATE SET price = excluded.price',
        [serviceId, categoryId, price.price],
      );
    }
  }

  Future<int> _mergeOrders(
    Transaction txn,
    BackupPayload payload,
    Map<int, int> categoryMap,
    Map<int, int> serviceMap,
  ) async {
    if (payload.orders.isEmpty) return 0;

    final existing = await txn.query(
      'wash_orders',
      columns: ['ticket_number', 'created_at'],
    );
    final keys = <String>{
      for (final row in existing)
        '${row['ticket_number']}|${row['created_at']}',
    };

    var imported = 0;
    for (final order in payload.orders) {
      final key =
          '${order.ticketNumber}|${order.createdAt.toUtc().toIso8601String()}';
      if (!keys.add(key)) continue;

      final categoryId = order.categoryId == null
          ? null
          : categoryMap[order.categoryId];
      final orderMap = WashOrderMapper.toMap(order)
        ..remove('id')
        ..['category_id'] = categoryId;
      final orderId = await txn.insert('wash_orders', orderMap);

      for (final item in order.items) {
        final serviceId = item.serviceId == null
            ? null
            : serviceMap[item.serviceId!];
        final itemMap = WashOrderItemMapper.toMap(item)
          ..remove('id')
          ..remove('order_id')
          ..['order_id'] = orderId
          ..['service_id'] = serviceId;
        await txn.insert('wash_order_items', itemMap);
      }
      imported++;
    }
    return imported;
  }

  static String _key(String value) => value.trim().toLowerCase();
}
