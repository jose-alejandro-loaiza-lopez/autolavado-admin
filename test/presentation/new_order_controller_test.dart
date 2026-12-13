import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/presentation/controllers/new_order_controller.dart';

import '../support/test_harness.dart';

void main() {
  const basic = Service(id: 1, name: 'Lavado básico', basePrice: 8000);
  const premium = Service(id: 2, name: 'Lavado completo', basePrice: 15000);

  Future<NewOrderController> build(TestHarness harness) async {
    final controller = NewOrderController(
      getServices: harness.dependencies.getServices,
      getVehicleCategories: harness.dependencies.getVehicleCategories,
      getBusinessSettings: harness.dependencies.getBusinessSettings,
      createOrder: harness.dependencies.createOrder,
      serviceRepository: harness.services,
    );
    await controller.load();
    return controller;
  }

  group('NewOrderController respaldo automático', () {
    test('programa un respaldo al crear la orden', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = NewOrderController(
        getServices: harness.dependencies.getServices,
        getVehicleCategories: harness.dependencies.getVehicleCategories,
        getBusinessSettings: harness.dependencies.getBusinessSettings,
        createOrder: harness.dependencies.createOrder,
        serviceRepository: harness.services,
        autoBackup: harness.dependencies.autoBackup,
      );
      await controller.load();

      controller.setCustomerName('Ana');
      controller.toggle(basic);
      final result = await controller.submit();
      await harness.dependencies.autoBackup.flush();

      expect(result.isSuccess, isTrue);
      expect(harness.offDeviceBackup.files, hasLength(1));
      expect(
        harness.offDeviceBackup.files.keys.single,
        startsWith('autolavado_2026-06-15_'),
      );
    });
  });

  group('NewOrderController descuentos', () {
    test('aplica el descuento como monto absoluto', () async {
      final harness = TestHarness(services: const [basic, premium]);
      final controller = await build(harness);

      controller.toggle(basic);
      controller.toggle(premium);
      controller.setDiscount(2000);

      expect(controller.subtotal, 23000);
      expect(controller.discountAmount, 2000);
      expect(controller.totals.total, 21000);
    });

    test('aplica el descuento como porcentaje del subtotal', () async {
      final harness = TestHarness(services: const [basic, premium]);
      final controller = await build(harness);

      controller.toggle(basic);
      controller.toggle(premium);
      controller.setDiscount(10);
      controller.setDiscountIsPercentage(true);

      expect(controller.subtotal, 23000);
      expect(controller.discountAmount, 2300);
      expect(controller.totals.discount, 2300);
      expect(controller.totals.total, 20700);
    });

    test('no permite que el porcentaje supere el subtotal', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = await build(harness);

      controller.toggle(basic);
      controller.setDiscount(150);
      controller.setDiscountIsPercentage(true);

      expect(controller.discountAmount, 8000);
      expect(controller.totals.total, 0);
    });

    test('al desactivar el porcentaje vuelve a interpretar el monto', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = await build(harness);

      controller.toggle(basic);
      controller.setDiscount(50);
      controller.setDiscountIsPercentage(true);
      expect(controller.discountAmount, 4000);

      controller.setDiscountIsPercentage(false);
      expect(controller.discountAmount, 50);
      expect(controller.totals.total, 7950);
    });

    test('el descuento porcentual no aplica sin servicios', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = await build(harness);

      controller.setDiscount(10);
      controller.setDiscountIsPercentage(true);

      expect(controller.subtotal, 0);
      expect(controller.discountAmount, 0);
    });

    test('envía el descuento efectivo al crear la orden', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = await build(harness);

      controller.setCustomerName('Ana');
      controller.toggle(basic);
      controller.setDiscount(10);
      controller.setDiscountIsPercentage(true);

      final result = await controller.submit();

      expect(result.isSuccess, isTrue);
      expect(harness.washOrders.orders.single.discount, 800);
      expect(harness.washOrders.orders.single.total, 7200);
    });
  });
}
