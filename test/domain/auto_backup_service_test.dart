import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/domain/entities/auto_backup_settings.dart';
import 'package:autolavado_admin/domain/entities/order_status.dart';
import 'package:autolavado_admin/domain/entities/payment_method.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/entities/wash_order_item.dart';

import '../support/test_harness.dart';

void main() {
  final now = DateTime(2026, 6, 15, 10);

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
    items: const [WashOrderItem(serviceName: 'Lavado básico', unitPrice: 8000)],
  );

  group('AutoBackupService', () {
    test('guarda un snapshot completo en la carpeta externa', () async {
      final harness = TestHarness(
        orders: [order()],
        services: const [Service(name: 'Lavado básico', basePrice: 8000)],
        now: now,
      );

      final result = await harness.dependencies.autoBackup.backupNow(
        reason: 'ingreso',
      );

      expect(result.isSuccess, isTrue);
      expect(harness.offDeviceBackup.files, hasLength(1));
      final name = harness.offDeviceBackup.files.keys.single;
      expect(name, startsWith('autolavado_2026-06-15_'));
      expect(name, endsWith('.json'));
      final content = harness.offDeviceBackup.files.values.single;
      expect(content, contains('"orders"'));
      expect(content, contains('AL-0001'));
      expect(harness.offDeviceBackup.settings.lastBackupAt, now);
      expect(harness.offDeviceBackup.settings.pendingReason, isNull);
      expect(harness.offDeviceBackup.settings.lastError, isNull);
    });

    test('conserva una sola revisión diaria después de cada movimiento', () async {
      final harness = TestHarness(now: now);

      await harness.dependencies.autoBackup.backupNow(reason: 'ingreso');
      await harness.dependencies.autoBackup.backupNow(reason: 'despacho');

      expect(harness.offDeviceBackup.files, hasLength(1));
      expect(harness.offDeviceBackup.writeCalls, 2);
      expect(
        harness.offDeviceBackup.files.keys.single,
        startsWith('autolavado_2026-06-15_'),
      );
    });

    test('conserva solo los últimos 7 días de copias', () async {
      final harness = TestHarness(now: now);
      final fake = harness.offDeviceBackup;
      for (var day = 1; day <= 14; day++) {
        final name =
            'autolavado_2026-06-${day.toString().padLeft(2, '0')}.json';
        fake.files[name] = '{}';
      }

      await harness.dependencies.autoBackup.backupNow(reason: 'ingreso');

      final keys = fake.files.keys.toSet();
      expect(keys, hasLength(7));
      expect(
        keys,
        containsAll({
          'autolavado_2026-06-09.json',
          'autolavado_2026-06-10.json',
          'autolavado_2026-06-11.json',
          'autolavado_2026-06-12.json',
          'autolavado_2026-06-13.json',
          'autolavado_2026-06-14.json',
        }),
      );
      expect(
        keys.where((key) => key.startsWith('autolavado_2026-06-15_')),
        hasLength(1),
      );
    });

    test('deja el movimiento pendiente si falla la escritura', () async {
      final harness = TestHarness(now: now);
      harness.offDeviceBackup.failWrites = true;

      final result = await harness.dependencies.autoBackup.backupNow(
        reason: 'despacho',
      );

      expect(result.isFailure, isTrue);
      expect(harness.offDeviceBackup.settings.pendingReason, 'despacho');
      expect(harness.offDeviceBackup.settings.lastError, isNotNull);
      expect(harness.offDeviceBackup.settings.lastBackupAt, isNull);
      expect(harness.offDeviceBackup.files, isEmpty);

      harness.offDeviceBackup.failWrites = false;
      await harness.dependencies.autoBackup.initialize();

      expect(harness.offDeviceBackup.files, hasLength(1));
      expect(harness.offDeviceBackup.settings.pendingReason, isNull);
      expect(harness.offDeviceBackup.settings.lastError, isNull);
    });

    test('no hace nada si el respaldo está desactivado', () async {
      final harness = TestHarness(now: now);
      harness.offDeviceBackup.settings = const AutoBackupSettings(
        folderUri: 'fake://respaldo',
      );

      final result = await harness.dependencies.autoBackup.backupNow(
        reason: 'ingreso',
      );

      expect(result.isSuccess, isTrue);
      expect(harness.offDeviceBackup.writeCalls, 0);
    });

    test('el respaldo manual funciona con el automático desactivado', () async {
      final harness = TestHarness(now: now);
      harness.offDeviceBackup.settings = const AutoBackupSettings(
        folderUri: 'fake://respaldo',
      );

      final result = await harness.dependencies.autoBackup.backupNow(
        reason: 'manual',
        force: true,
      );

      expect(result.isSuccess, isTrue);
      expect(harness.offDeviceBackup.writeCalls, 1);
      expect(harness.offDeviceBackup.files, hasLength(1));
    });

    test('programa el respaldo al notificar un movimiento', () async {
      final harness = TestHarness(now: now);
      final service = harness.dependencies.autoBackup;

      service.notifyChange('ingreso');
      await service.flush();

      expect(harness.offDeviceBackup.files, hasLength(1));
    });

    test('persiste el pendiente antes de terminar la escritura', () async {
      final harness = TestHarness(now: now);
      final service = harness.dependencies.autoBackup;
      final blocker = Completer<void>();
      harness.offDeviceBackup.writeBlocker = blocker;

      service.notifyChange('ingreso');
      await Future<void>.delayed(Duration.zero);

      expect(harness.offDeviceBackup.settings.pendingReason, 'ingreso');
      expect(harness.offDeviceBackup.files, isEmpty);

      blocker.complete();
      await service.flush();

      expect(harness.offDeviceBackup.settings.pendingReason, isNull);
      expect(harness.offDeviceBackup.files, hasLength(1));
    });

    test('al elegir carpeta activa el respaldo automático', () async {
      final harness = TestHarness(now: now);
      harness.offDeviceBackup.settings = const AutoBackupSettings();
      harness.offDeviceBackup.folderToPick = const AutoBackupFolder(
        uri: 'fake://nueva',
        label: 'Nueva carpeta',
      );

      final result = await harness.dependencies.autoBackup.selectFolder();
      await harness.dependencies.autoBackup.flush();

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.label, 'Nueva carpeta');
      expect(harness.offDeviceBackup.settings.enabled, isTrue);
      expect(harness.offDeviceBackup.settings.folderUri, 'fake://nueva');
      expect(harness.offDeviceBackup.settings.folderLabel, 'Nueva carpeta');
    });

    test('restaura una copia guardada', () async {
      final harness = TestHarness(orders: [order()], now: now);
      final service = harness.dependencies.autoBackup;

      await service.backupNow(reason: 'ingreso');
      expect(harness.offDeviceBackup.files, hasLength(1));
      final name = harness.offDeviceBackup.files.keys.single;
      expect(harness.offDeviceBackup.files[name], contains('AL-0001'));
      await harness.washOrders.clearAll();
      expect(harness.washOrders.orders, isEmpty);

      final result = await service.restore(name);
      await service.flush();

      expect(result.isSuccess, isTrue);
      expect(harness.washOrders.orders, hasLength(1));
      expect(result.valueOrNull, 1);
    });
  });
}
