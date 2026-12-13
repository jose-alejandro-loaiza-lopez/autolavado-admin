import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../entities/service.dart';
import '../entities/service_price.dart';
import '../entities/vehicle_category.dart';
import '../entities/wash_order.dart';
import '../entities/wash_order_item.dart';
import '../repositories/backup_merge_repository.dart';
import '../repositories/business_settings_repository.dart';
import '../repositories/service_repository.dart';
import '../repositories/vehicle_category_repository.dart';
import '../repositories/wash_order_repository.dart';
import '../services/backup_codec.dart';
import '../services/backup_isolate.dart';

/// Restaura un respaldo sin duplicar catálogo ni órdenes.
///
/// Acepta archivos JSON y CSV; el formato se detecta por el contenido.
class ImportBackup {
  ImportBackup({
    required BusinessSettingsRepository settingsRepository,
    required VehicleCategoryRepository categoryRepository,
    required ServiceRepository serviceRepository,
    required WashOrderRepository orderRepository,
    required BackupCodecRegistry backupCodecs,
    BackupMergeRepository? mergeRepository,
  }) : _settingsRepository = settingsRepository,
       _categoryRepository = categoryRepository,
       _serviceRepository = serviceRepository,
       _orderRepository = orderRepository,
       _backupCodecs = backupCodecs,
       _mergeRepository = mergeRepository;

  final BusinessSettingsRepository _settingsRepository;
  final VehicleCategoryRepository _categoryRepository;
  final ServiceRepository _serviceRepository;
  final WashOrderRepository _orderRepository;
  final BackupCodecRegistry _backupCodecs;
  final BackupMergeRepository? _mergeRepository;

  Future<Result<int>> call(String content) async {
    try {
      final payload = await decodeBackupInIsolate(
        _backupCodecs.detect(content),
        content,
      );

      if (payload.isEmpty) {
        return const Failure(
          BackupException('El archivo no contiene datos para importar'),
        );
      }

      final mergeRepository = _mergeRepository;
      if (mergeRepository != null) {
        final previousSettings = await _settingsRepository.get();
        final newSettings = payload.settings;
        if (newSettings != null) {
          await _settingsRepository.save(newSettings);
        }

        try {
          return Success(await mergeRepository.merge(payload));
        } catch (error) {
          if (newSettings != null) {
            try {
              await _settingsRepository.save(previousSettings);
            } catch (_) {
              // La transacción SQLite ya se revirtió; se conserva el error.
            }
          }
          rethrow;
        }
      }

      if (payload.settings != null) {
        await _settingsRepository.save(payload.settings!);
      }

      final categoryMap = await _restoreCategories(payload.categories);
      final serviceMap = await _restoreServices(payload.services);
      await _restorePrices(payload.prices, categoryMap, serviceMap);

      final imported = await _restoreOrders(
        payload.orders,
        categoryMap,
        serviceMap,
      );

      return Success(imported);
    } on AppException catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(BackupException('No se pudo importar el respaldo'));
    }
  }

  Future<Map<int, int>> _restoreCategories(
    List<VehicleCategory> imported,
  ) async {
    final existing = await _categoryRepository.getAll();
    final byName = <String, int>{
      for (final category in existing)
        if (category.id != null) _key(category.name): category.id!,
    };

    final idMap = <int, int>{};
    final newCategories = <VehicleCategory>[];
    final oldIds = <int>[];

    for (final category in imported) {
      final oldId = category.id;
      if (oldId == null) continue;

      final match = byName[_key(category.name)];
      if (match != null) {
        idMap[oldId] = match;
        continue;
      }

      newCategories.add(
        VehicleCategory(
          name: category.name,
          isActive: category.isActive,
          sortOrder: category.sortOrder,
        ),
      );
      oldIds.add(oldId);
    }

    if (newCategories.isNotEmpty) {
      final newIds = await _categoryRepository.addAll(newCategories);
      for (var i = 0; i < newIds.length && i < oldIds.length; i++) {
        idMap[oldIds[i]] = newIds[i];
      }
    }

    return idMap;
  }

  Future<Map<int, int>> _restoreServices(List<Service> imported) async {
    final existing = await _serviceRepository.getAll();
    final byName = <String, int>{
      for (final service in existing)
        if (service.id != null) _key(service.name): service.id!,
    };

    final idMap = <int, int>{};
    final newServices = <Service>[];
    final oldIds = <int>[];

    for (final service in imported) {
      final oldId = service.id;
      if (oldId == null) continue;

      final match = byName[_key(service.name)];
      if (match != null) {
        idMap[oldId] = match;
        continue;
      }

      newServices.add(
        Service(
          name: service.name,
          description: service.description,
          basePrice: service.basePrice,
          durationMinutes: service.durationMinutes,
          isActive: service.isActive,
          sortOrder: service.sortOrder,
          colorValue: service.colorValue,
        ),
      );
      oldIds.add(oldId);
    }

    if (newServices.isNotEmpty) {
      final newIds = await _serviceRepository.addAll(newServices);
      for (var i = 0; i < newIds.length && i < oldIds.length; i++) {
        idMap[oldIds[i]] = newIds[i];
      }
    }

    return idMap;
  }

  Future<void> _restorePrices(
    List<ServicePrice> prices,
    Map<int, int> categoryMap,
    Map<int, int> serviceMap,
  ) async {
    for (final price in prices) {
      final serviceId = serviceMap[price.serviceId] ?? price.serviceId;
      final categoryId = categoryMap[price.categoryId] ?? price.categoryId;
      await _serviceRepository.setPrice(
        ServicePrice(
          serviceId: serviceId,
          categoryId: categoryId,
          price: price.price,
        ),
      );
    }
  }

  Future<int> _restoreOrders(
    List<WashOrder> orders,
    Map<int, int> categoryMap,
    Map<int, int> serviceMap,
  ) async {
    if (orders.isEmpty) return 0;

    final existing = await _orderRepository.getAll();
    final keys = <String>{for (final order in existing) _orderKey(order)};

    final toInsert = <WashOrder>[];
    for (final order in orders) {
      if (!keys.add(_orderKey(order))) continue;

      final items = order.items
          .map(
            (item) => WashOrderItem(
              serviceId: item.serviceId == null
                  ? null
                  : serviceMap[item.serviceId] ?? item.serviceId,
              serviceName: item.serviceName,
              unitPrice: item.unitPrice,
              quantity: item.quantity,
            ),
          )
          .toList();

      toInsert.add(
        WashOrder(
          ticketNumber: order.ticketNumber,
          customerName: order.customerName,
          customerPhone: order.customerPhone,
          customerId: order.customerId,
          plate: order.plate,
          categoryId: order.categoryId == null
              ? null
              : categoryMap[order.categoryId] ?? order.categoryId,
          status: order.status,
          createdAt: order.createdAt,
          startedAt: order.startedAt,
          completedAt: order.completedAt,
          subtotal: order.subtotal,
          discount: order.discount,
          tax: order.tax,
          total: order.total,
          paymentMethod: order.paymentMethod,
          notes: order.notes,
          items: items,
        ),
      );
    }

    for (final order in toInsert) {
      await _orderRepository.add(order);
    }

    return toInsert.length;
  }

  String _key(String value) => value.trim().toLowerCase();

  String _orderKey(WashOrder order) =>
      '${order.ticketNumber}|${order.createdAt.toUtc().toIso8601String()}';
}
