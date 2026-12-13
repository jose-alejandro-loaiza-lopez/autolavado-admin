import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/core/error/app_exception.dart';
import 'package:autolavado_admin/data/backup/csv_backup_codec.dart';
import 'package:autolavado_admin/data/backup/json_backup_codec.dart';
import 'package:autolavado_admin/domain/entities/business_settings.dart';
import 'package:autolavado_admin/domain/entities/order_status.dart';
import 'package:autolavado_admin/domain/entities/payment_method.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/service_price.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/entities/wash_order_item.dart';
import 'package:autolavado_admin/domain/services/backup_codec.dart';
import 'package:autolavado_admin/domain/usecases/export_backup.dart';
import 'package:autolavado_admin/domain/usecases/import_backup.dart';
import 'package:autolavado_admin/domain/usecases/restore_backup.dart';

import '../../fakes/fake_backup_restore_repository.dart';
import '../../fakes/fake_business_settings_repository.dart';
import '../../fakes/fake_service_repository.dart';
import '../../fakes/fake_vehicle_category_repository.dart';
import '../../fakes/fake_wash_order_repository.dart';

void main() {
  final codecs = BackupCodecRegistry([
    const JsonBackupCodec(),
    const CsvBackupCodec(),
  ]);

  final createdAt = DateTime(2026, 6, 15, 8);
  final completedAt = DateTime(2026, 6, 15, 9);

  const settings = BusinessSettings(
    businessName: 'Lavado El Brillo',
    taxRate: 19,
    ticketPrefix: 'LB',
  );
  const moto = VehicleCategory(id: 1, name: 'Moto');
  const car = VehicleCategory(id: 2, name: 'Automóvil');
  const basic = Service(
    id: 1,
    name: 'Lavado básico',
    basePrice: 8000,
    durationMinutes: 30,
  );

  WashOrder completedOrder({
    String ticket = 'LB-0001',
    DateTime? completed,
    int categoryId = 2,
  }) {
    return WashOrder(
      ticketNumber: ticket,
      customerName: 'Ana',
      customerPhone: '+573001234567',
      customerId: '1020304050',
      plate: 'ABC123',
      categoryId: categoryId,
      status: OrderStatus.completed,
      createdAt: createdAt,
      startedAt: createdAt,
      completedAt: completed ?? completedAt,
      subtotal: 8000,
      tax: 1520,
      total: 9520,
      paymentMethod: PaymentMethod.cash,
      items: const [
        WashOrderItem(
          serviceId: 1,
          serviceName: 'Lavado básico',
          unitPrice: 8000,
        ),
      ],
    );
  }

  ExportBackup buildExport({
    FakeBusinessSettingsRepository? settingsRepo,
    FakeVehicleCategoryRepository? categories,
    FakeServiceRepository? services,
    FakeWashOrderRepository? orders,
  }) {
    return ExportBackup(
      settingsRepository: settingsRepo ?? FakeBusinessSettingsRepository(),
      categoryRepository:
          categories ?? FakeVehicleCategoryRepository(categories: const [moto]),
      serviceRepository:
          services ?? FakeServiceRepository(services: const [basic]),
      orderRepository: orders ?? FakeWashOrderRepository(),
      backupCodecs: codecs,
    );
  }

  ImportBackup buildImport({
    FakeBusinessSettingsRepository? settingsRepo,
    FakeVehicleCategoryRepository? categories,
    FakeServiceRepository? services,
    FakeWashOrderRepository? orders,
  }) {
    return ImportBackup(
      settingsRepository: settingsRepo ?? FakeBusinessSettingsRepository(),
      categoryRepository:
          categories ?? FakeVehicleCategoryRepository(categories: const [moto]),
      serviceRepository:
          services ?? FakeServiceRepository(services: const [basic]),
      orderRepository: orders ?? FakeWashOrderRepository(),
      backupCodecs: codecs,
    );
  }

  RestoreBackup buildRestore({
    required FakeBackupRestoreRepository repository,
    required FakeBusinessSettingsRepository settingsRepo,
  }) {
    return RestoreBackup(
      repository: repository,
      settingsRepository: settingsRepo,
      backupCodecs: codecs,
    );
  }

  group('ExportBackup', () {
    test('exporta configuración, catálogo y órdenes en JSON', () async {
      final settingsRepo = FakeBusinessSettingsRepository(settings: settings);
      final services = FakeServiceRepository(services: const [basic]);
      services.prices.add(
        const ServicePrice(serviceId: 1, categoryId: 2, price: 9000),
      );
      final orders = FakeWashOrderRepository(orders: [completedOrder()]);

      final useCase = buildExport(
        settingsRepo: settingsRepo,
        services: services,
        orders: orders,
      );

      final result = await useCase();
      final payload = const JsonBackupCodec().decode(result.valueOrNull!);

      expect(result.isSuccess, isTrue);
      expect(payload.settings?.businessName, 'Lavado El Brillo');
      expect(payload.categories.single.name, 'Moto');
      expect(payload.services.single.name, 'Lavado básico');
      expect(payload.prices.single.price, 9000);
      expect(payload.orders.single.ticketNumber, 'LB-0001');
    });

    test('exporta en CSV cuando se solicita explícitamente', () async {
      final useCase = buildExport(
        orders: FakeWashOrderRepository(orders: [completedOrder()]),
      );

      final result = await useCase(format: BackupFormat.csv);

      expect(result.valueOrNull, contains('__CONFIG__'));
      expect(result.valueOrNull, contains('__ORDEN__'));
      expect(result.valueOrNull, contains('LB-0001'));
    });

    test('exporta solo las completadas del rango indicado', () async {
      final orders = FakeWashOrderRepository(
        orders: [
          completedOrder(ticket: 'DENTRO'),
          completedOrder(ticket: 'FUERA', completed: DateTime(2026, 5, 1)),
        ],
      );

      final useCase = buildExport(orders: orders);

      final result = await useCase(
        start: DateTime(2026, 6, 15),
        end: DateTime(2026, 6, 15, 23, 59, 59),
      );
      final payload = const JsonBackupCodec().decode(result.valueOrNull!);

      expect(payload.orders, hasLength(1));
      expect(payload.orders.single.ticketNumber, 'DENTRO');
    });
  });

  group('ImportBackup', () {
    test('reutiliza catálogo y evita órdenes duplicadas', () async {
      final existingOrders = FakeWashOrderRepository(
        orders: [completedOrder()],
      );
      final categories = FakeVehicleCategoryRepository(
        categories: const [moto],
      );
      final services = FakeServiceRepository(services: const [basic]);

      final payload = BackupPayload(
        settings: settings,
        categories: const [moto, car],
        services: const [
          basic,
          Service(
            id: 9,
            name: 'Lavado completo',
            basePrice: 15000,
            durationMinutes: 60,
          ),
        ],
        prices: const [ServicePrice(serviceId: 9, categoryId: 2, price: 18000)],
        orders: [
          completedOrder(),
          completedOrder(ticket: 'LB-0002', categoryId: 2).copyWith(
            items: const [
              WashOrderItem(
                serviceId: 9,
                serviceName: 'Lavado completo',
                unitPrice: 15000,
              ),
            ],
          ),
        ],
      );

      final json = const JsonBackupCodec().encode(payload);
      final useCase = buildImport(
        categories: categories,
        services: services,
        orders: existingOrders,
      );

      final result = await useCase(json);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, 1);

      final imported = existingOrders.orders.firstWhere(
        (order) => order.ticketNumber == 'LB-0002',
      );
      final newCar = categories.categories.firstWhere(
        (category) => category.name == 'Automóvil',
      );
      final newService = services.services.firstWhere(
        (service) => service.name == 'Lavado completo',
      );
      expect(imported.categoryId, newCar.id);
      expect(imported.items.single.serviceId, newService.id);
      expect(
        services.prices.any(
          (price) =>
              price.serviceId == newService.id &&
              price.categoryId == newCar.id &&
              price.price == 18000,
        ),
        isTrue,
      );
    });

    test('importa un respaldo CSV completo', () async {
      final payload = BackupPayload(
        settings: settings,
        categories: const [moto],
        services: const [basic],
        orders: [completedOrder(ticket: 'CSV-1')],
      );
      final csv = const CsvBackupCodec().encode(payload);
      final orders = FakeWashOrderRepository();

      final useCase = buildImport(orders: orders);
      final result = await useCase(csv);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, 1);
      expect(orders.orders.single.ticketNumber, 'CSV-1');
      expect(orders.orders.single.customerPhone, '+573001234567');
      expect(orders.orders.single.customerId, '1020304050');
    });

    test('falla si el contenido no tiene datos', () async {
      final useCase = buildImport();

      final result = await useCase('contenido,inválido\n');

      expect(result.isFailure, isTrue);
      expect(result.errorOrNull, isA<BackupException>());
    });

    test('falla con un JSON mal formado sin tocar la base', () async {
      final orders = FakeWashOrderRepository();
      final useCase = buildImport(orders: orders);

      final result = await useCase('{ "orders": [ ');

      expect(result.isFailure, isTrue);
      expect(result.errorOrNull, isA<BackupException>());
      expect(orders.orders, isEmpty);
    });
  });

  group('RestoreBackup', () {
    test('reemplaza todo el estado en lugar de combinar', () async {
      final settingsRepo = FakeBusinessSettingsRepository(
        settings: const BusinessSettings(businessName: 'Anterior'),
      );
      final categories = FakeVehicleCategoryRepository(
        categories: const [moto],
      );
      final services = FakeServiceRepository(services: const [basic]);
      final orders = FakeWashOrderRepository(
        orders: [completedOrder(ticket: 'ANTERIOR')],
      );
      final restoreRepository = FakeBackupRestoreRepository(
        categories: categories,
        services: services,
        orders: orders,
      );
      final useCase = buildRestore(
        repository: restoreRepository,
        settingsRepo: settingsRepo,
      );

      final payload = BackupPayload(
        settings: const BusinessSettings(businessName: 'Restaurado'),
        categories: const [car],
        services: const [
          Service(
            id: 1,
            name: 'Lavado completo',
            basePrice: 15000,
            durationMinutes: 60,
          ),
        ],
        orders: [completedOrder(ticket: 'NUEVA')],
      );

      final result = await useCase(const JsonBackupCodec().encode(payload));

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, 1);
      expect(orders.orders, hasLength(1));
      expect(orders.orders.single.ticketNumber, 'NUEVA');
      expect(categories.categories.single.name, 'Automóvil');
      expect(services.services.single.name, 'Lavado completo');
      expect(settingsRepo.settings.businessName, 'Restaurado');
    });

    test('restaura la configuración si falla la base', () async {
      const previous = BusinessSettings(businessName: 'Anterior');
      final settingsRepo = FakeBusinessSettingsRepository(settings: previous);
      final categories = FakeVehicleCategoryRepository();
      final services = FakeServiceRepository();
      final orders = FakeWashOrderRepository(
        orders: [completedOrder(ticket: 'ANTERIOR')],
      );
      final restoreRepository = FakeBackupRestoreRepository(
        categories: categories,
        services: services,
        orders: orders,
      )..fail = true;
      final useCase = buildRestore(
        repository: restoreRepository,
        settingsRepo: settingsRepo,
      );

      final result = await useCase(
        const JsonBackupCodec().encode(
          BackupPayload(
            settings: BusinessSettings(businessName: 'Nuevo'),
            orders: [completedOrder(ticket: 'NUEVA')],
          ),
        ),
      );

      expect(result.isFailure, isTrue);
      expect(settingsRepo.settings.businessName, 'Anterior');
      expect(orders.orders.single.ticketNumber, 'ANTERIOR');
    });
  });
}
