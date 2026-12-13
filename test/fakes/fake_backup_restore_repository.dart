import 'package:autolavado_admin/domain/repositories/backup_restore_repository.dart';
import 'package:autolavado_admin/domain/services/backup_codec.dart';

import 'fake_service_repository.dart';
import 'fake_vehicle_category_repository.dart';
import 'fake_wash_order_repository.dart';

/// Doble en memoria de una restauración exacta.
class FakeBackupRestoreRepository implements BackupRestoreRepository {
  FakeBackupRestoreRepository({
    required this.categories,
    required this.services,
    required this.orders,
  });

  final FakeVehicleCategoryRepository categories;
  final FakeServiceRepository services;
  final FakeWashOrderRepository orders;

  BackupPayload? lastPayload;
  bool fail = false;

  @override
  Future<void> replaceAll(BackupPayload payload) async {
    if (fail) throw StateError('No se pudo restaurar');
    lastPayload = payload;

    for (final category in categories.categories) {
      final id = category.id;
      if (id != null) await categories.delete(id);
    }
    for (final category in payload.categories) {
      await categories.add(category);
    }

    for (final service in services.services) {
      final id = service.id;
      if (id != null) await services.delete(id);
    }
    services.prices.clear();
    for (final service in payload.services) {
      await services.add(service);
    }
    for (final price in payload.prices) {
      await services.setPrice(price);
    }

    await orders.clearAll();
    for (final order in payload.orders) {
      await orders.add(order);
    }
  }
}
