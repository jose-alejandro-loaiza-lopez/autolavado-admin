import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/core/result/result.dart';
import 'package:autolavado_admin/domain/entities/business_settings.dart';
import 'package:autolavado_admin/domain/entities/order_status.dart';
import 'package:autolavado_admin/domain/entities/payment_method.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/entities/wash_order_item.dart';

import '../support/test_harness.dart';

void main() {
  const basicItem = WashOrderItem(
    serviceName: 'Lavado básico',
    unitPrice: 10000,
    quantity: 1,
  );
  const premiumItem = WashOrderItem(
    serviceName: 'Lavado completo',
    unitPrice: 20000,
    quantity: 1,
  );

  group('CreateOrder', () {
    test('calcula totales con impuesto y genera ticket', () async {
      final harness = TestHarness();
      harness.businessSettings.settings = const BusinessSettings(
        taxRate: 10,
        ticketPrefix: 'AL',
      );

      final result = await harness.dependencies.createOrder(
        items: const [basicItem, premiumItem],
        customerName: 'Ana',
        customerPhone: '+573001234567',
        customerId: '1020304050',
        plate: 'abc123',
        discount: 5000,
      );

      expect(result, isA<Success<WashOrder>>());
      final order = result.valueOrNull!;
      expect(order.ticketNumber, 'AL-0001');
      expect(order.plate, 'ABC123');
      expect(order.customerPhone, '+573001234567');
      expect(order.customerId, '1020304050');
      expect(order.status, OrderStatus.pending);
      expect(order.subtotal, 30000);
      expect(order.discount, 5000);
      expect(order.tax, 2500);
      expect(order.total, 27500);
    });

    test('no repite tickets aunque se eliminen órdenes', () async {
      final harness = TestHarness();
      final first = await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Ana',
      );
      final second = await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Luis',
      );

      expect(first.valueOrNull!.ticketNumber, 'AL-0001');
      expect(second.valueOrNull!.ticketNumber, 'AL-0002');

      await harness.dependencies.deleteOrder(first.valueOrNull!.id!);

      final third = await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Pedro',
      );

      expect(third.valueOrNull!.ticketNumber, 'AL-0003');
    });

    test('no reutiliza el ticket al eliminar el consecutivo más alto', () async {
      final harness = TestHarness();
      final first = await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Ana',
      );
      final second = await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Luis',
      );

      expect(first.valueOrNull!.ticketNumber, 'AL-0001');
      expect(second.valueOrNull!.ticketNumber, 'AL-0002');

      await harness.dependencies.deleteOrder(second.valueOrNull!.id!);

      final third = await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Pedro',
      );

      expect(third.valueOrNull!.ticketNumber, 'AL-0003');
    });

    test('no reinicia el consecutivo al borrar todo el historial', () async {
      final harness = TestHarness();
      await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Ana',
      );
      await harness.dependencies.clearOrders();

      final next = await harness.dependencies.createOrder(
        items: const [basicItem],
        customerName: 'Luis',
      );

      expect(next.valueOrNull!.ticketNumber, 'AL-0002');
    });

    test('rechaza órdenes sin servicios', () async {
      final harness = TestHarness();

      final result = await harness.dependencies.createOrder(
        items: const [],
        customerName: 'Ana',
      );

      expect(result, isA<Failure<WashOrder>>());
    });

    test('exige el nombre del cliente', () async {
      final harness = TestHarness();

      final result = await harness.dependencies.createOrder(
        items: const [basicItem],
      );

      expect(result, isA<Failure<WashOrder>>());
    });
  });

  group('Ciclo de la orden', () {
    Future<WashOrder> createOrder(TestHarness harness) async {
      final result = await harness.dependencies.createOrder(
        items: const [basicItem, premiumItem],
        customerName: 'Ana',
        plate: 'ABC123',
      );
      return result.valueOrNull!;
    }

    test('inicia y completa una orden', () async {
      final harness = TestHarness();
      harness.businessSettings.settings = const BusinessSettings(taxRate: 10);
      final order = await createOrder(harness);

      final started = await harness.dependencies.startOrder(order.id!);
      expect(started.valueOrNull!.status, OrderStatus.inProgress);
      expect(started.valueOrNull!.startedAt, harness.now);

      final completed = await harness.dependencies.completeOrder(
        id: order.id!,
        paymentMethod: PaymentMethod.cash,
        discount: 3000,
      );
      expect(completed, isA<Success<WashOrder>>());
      final closed = completed.valueOrNull!;
      expect(closed.status, OrderStatus.completed);
      expect(closed.completedAt, harness.now);
      expect(closed.paymentMethod, PaymentMethod.cash);
      expect(closed.subtotal, 30000);
      expect(closed.discount, 3000);
      expect(closed.tax, 2700);
      expect(closed.total, 29700);
    });

    test('no completa una orden dos veces', () async {
      final harness = TestHarness();
      final order = await createOrder(harness);

      await harness.dependencies.completeOrder(
        id: order.id!,
        paymentMethod: PaymentMethod.card,
      );
      final second = await harness.dependencies.completeOrder(
        id: order.id!,
        paymentMethod: PaymentMethod.card,
      );

      expect(second, isA<Failure<WashOrder>>());
    });

    test('cancela una orden abierta y rechaza completadas', () async {
      final harness = TestHarness();
      final order = await createOrder(harness);

      final canceled = await harness.dependencies.cancelOrder(order.id!);
      expect(canceled.valueOrNull!.status, OrderStatus.canceled);

      final again = await harness.dependencies.cancelOrder(order.id!);
      expect(again, isA<Failure<WashOrder>>());
    });
  });

  group('GetOrderReport', () {
    test('agrupa ingresos de órdenes completadas', () async {
      final harness = TestHarness();
      final order = await harness.dependencies.createOrder(
        items: const [basicItem, premiumItem],
        customerName: 'Ana',
        plate: 'ABC123',
        categoryId: 1,
      );
      await harness.dependencies.completeOrder(
        id: order.valueOrNull!.id!,
        paymentMethod: PaymentMethod.cash,
      );

      final report = await harness.dependencies.getOrderReport(
        start: DateTime(2026, 6, 1),
        end: DateTime(2026, 6, 30),
      );

      expect(report.summary.count, 1);
      expect(report.summary.total, 30000);
      expect(report.byService, hasLength(2));
      expect(report.byPaymentMethod.single.name, 'Efectivo');
    });
  });
}
