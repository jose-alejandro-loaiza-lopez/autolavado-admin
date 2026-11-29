import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/data/backup/csv_backup_codec.dart';
import 'package:autolavado_admin/domain/entities/app_theme_mode.dart';
import 'package:autolavado_admin/domain/entities/order_status.dart';
import 'package:autolavado_admin/domain/entities/payment_method.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/entities/wash_order_item.dart';
import 'package:autolavado_admin/domain/services/backup_codec.dart';
import 'package:autolavado_admin/presentation/controllers/settings_controller.dart';
import 'package:autolavado_admin/presentation/controllers/theme_controller.dart';

import '../support/test_harness.dart';

void main() {
  final now = DateTime(2026, 6, 15, 10);

  group('SettingsController', () {
    WashOrder order({String ticket = 'AL-0001'}) => WashOrder(
          ticketNumber: ticket,
          customerName: 'Ana',
          plate: 'ABC123',
          status: OrderStatus.completed,
          createdAt: now,
          completedAt: now,
          subtotal: 8000,
          total: 8000,
          paymentMethod: PaymentMethod.cash,
          items: const [
            WashOrderItem(serviceName: 'Lavado básico', unitPrice: 8000),
          ],
        );

    SettingsController build(TestHarness harness) => SettingsController(
          exportBackup: harness.dependencies.exportBackup,
          importBackup: harness.dependencies.importBackup,
          clearOrders: harness.dependencies.clearOrders,
          backupFileRepository: harness.backupFiles,
        );

    test('exporta y comparte el archivo en JSON por defecto', () async {
      final harness = TestHarness(
        orders: [order()],
        services: const [Service(name: 'Lavado básico', basePrice: 8000)],
        now: now,
      );
      final controller = build(harness);

      final result = await controller.exportBackup();

      expect(result.isSuccess, isTrue);
      expect(harness.backupFiles.shareCalls, 1);
      expect(harness.backupFiles.sharedContent, contains('"orders"'));
      expect(harness.backupFiles.sharedContent, contains('AL-0001'));
      expect(harness.backupFiles.sharedFileName, endsWith('.json'));
    });

    test('exporta en CSV cuando se solicita', () async {
      final harness = TestHarness(orders: [order()], now: now);
      final controller = build(harness);

      final result = await controller.exportBackup(
        format: BackupFormat.csv,
      );

      expect(result.isSuccess, isTrue);
      expect(harness.backupFiles.sharedContent, contains('__ORDEN__'));
      expect(harness.backupFiles.sharedFileName, endsWith('.csv'));
    });

    test('importa el CSV elegido y devuelve el conteo', () async {
      final harness = TestHarness(now: now);
      final csv = const CsvBackupCodec().encode(
        BackupPayload(orders: [order(ticket: 'CSV-1')]),
      );
      harness.backupFiles.contentToPick = csv;
      final controller = build(harness);

      final result = await controller.importBackup();

      expect(result?.isSuccess, isTrue);
      expect(result?.valueOrNull, 1);
      expect(harness.washOrders.orders.single.ticketNumber, 'CSV-1');
    });

    test('devuelve null si el usuario cancela la selección', () async {
      final harness = TestHarness(now: now);
      final controller = build(harness);

      final result = await controller.importBackup();

      expect(result, isNull);
      expect(harness.backupFiles.pickCalls, 1);
    });

    test('borra todas las órdenes', () async {
      final harness = TestHarness(orders: [order()], now: now);
      final controller = build(harness);

      final result = await controller.clearAllOrders();

      expect(result.isSuccess, isTrue);
      expect(harness.washOrders.orders, isEmpty);
    });
  });

  group('ThemeController', () {
    test('carga y persiste el tema', () async {
      final harness = TestHarness(now: now);
      harness.theme.mode = AppThemeMode.dark;
      final controller = ThemeController(harness.theme);

      await controller.initialize();
      expect(controller.mode, AppThemeMode.dark);

      await controller.setMode(AppThemeMode.light);
      expect(controller.mode, AppThemeMode.light);
      expect(harness.theme.mode, AppThemeMode.light);
      expect(harness.theme.saveCalls, 1);
    });
  });
}
