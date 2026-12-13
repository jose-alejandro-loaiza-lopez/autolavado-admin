import '../../domain/services/backup_codec.dart';
import '../../domain/repositories/backup_restore_repository.dart';
import '../local/app_database.dart';
import '../mappers/entity_mappers.dart';
import '../mappers/order_mappers.dart';

/// Restauración exacta: vacía las tablas y vuelve a insertar el snapshot en una
/// única transacción SQLite.
class BackupRestoreRepositoryImpl implements BackupRestoreRepository {
  BackupRestoreRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Future<void> replaceAll(BackupPayload payload) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('wash_order_items');
      await txn.delete('wash_orders');
      await txn.delete('service_prices');
      await txn.delete('services');
      await txn.delete('vehicle_categories');

      final categoryMap = <int, int>{};
      for (final category in payload.categories) {
        final oldId = category.id;
        final map = VehicleCategoryMapper.toMap(category)..remove('id');
        final newId = await txn.insert('vehicle_categories', map);
        if (oldId != null) categoryMap[oldId] = newId;
      }

      final serviceMap = <int, int>{};
      for (final service in payload.services) {
        final oldId = service.id;
        final map = ServiceMapper.toMap(service)..remove('id');
        final newId = await txn.insert('services', map);
        if (oldId != null) serviceMap[oldId] = newId;
      }

      for (final price in payload.prices) {
        final serviceId = serviceMap[price.serviceId];
        final categoryId = categoryMap[price.categoryId];
        if (serviceId == null || categoryId == null) continue;
        // Upsert: un respaldo con precios repetidos para el mismo par no debe
        // abortar la restauración por la restricción UNIQUE.
        await txn.rawInsert(
          'INSERT INTO service_prices (service_id, category_id, price) '
          'VALUES (?, ?, ?) '
          'ON CONFLICT(service_id, category_id) DO UPDATE SET price = excluded.price',
          [serviceId, categoryId, price.price],
        );
      }

      for (final order in payload.orders) {
        final categoryId = order.categoryId == null
            ? null
            : categoryMap[order.categoryId!];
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
      }
    });
  }
}
