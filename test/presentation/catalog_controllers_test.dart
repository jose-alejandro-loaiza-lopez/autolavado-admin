import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/core/result/result.dart';
import 'package:autolavado_admin/domain/entities/business_settings.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/presentation/controllers/services_controller.dart';
import 'package:autolavado_admin/presentation/controllers/vehicle_categories_controller.dart';

import '../support/test_harness.dart';

void main() {
  group('VehicleCategoriesController', () {
    test('carga, agrega y elimina categorías', () async {
      final harness = TestHarness(
        categories: const [
          VehicleCategory(id: 1, name: 'Moto', sortOrder: 0),
          VehicleCategory(id: 2, name: 'Automóvil', sortOrder: 1),
        ],
      );
      final controller = VehicleCategoriesController(
        getVehicleCategories: harness.dependencies.getVehicleCategories,
        saveVehicleCategory: harness.dependencies.saveVehicleCategory,
        deleteVehicleCategory: harness.dependencies.deleteVehicleCategory,
      );

      await controller.load();
      expect(controller.categories, hasLength(2));

      final added = await controller.save(
        const VehicleCategory(name: 'Camioneta', sortOrder: 2),
      );
      expect(added, isA<Success<VehicleCategory>>());
      expect(controller.categories, hasLength(3));

      final deleted = await controller.delete(controller.categories.first);
      expect(deleted.isSuccess, isTrue);
      expect(controller.categories, hasLength(2));
    });

    test('reordena las categorías y guarda la nueva posición', () async {
      final harness = TestHarness(
        categories: const [
          VehicleCategory(id: 1, name: 'Moto', sortOrder: 0),
          VehicleCategory(id: 2, name: 'Automóvil', sortOrder: 1),
          VehicleCategory(id: 3, name: 'Camioneta', sortOrder: 2),
        ],
      );
      final controller = VehicleCategoriesController(
        getVehicleCategories: harness.dependencies.getVehicleCategories,
        saveVehicleCategory: harness.dependencies.saveVehicleCategory,
        deleteVehicleCategory: harness.dependencies.deleteVehicleCategory,
      );
      await controller.load();

      final result = await controller.reorder(2, 0);
      expect(result.isSuccess, isTrue);
      expect(
        controller.categories.map((item) => item.name),
        ['Camioneta', 'Moto', 'Automóvil'],
      );

      await controller.load();
      expect(
        controller.categories.map((item) => item.name),
        ['Camioneta', 'Moto', 'Automóvil'],
      );
      expect(
        controller.categories.map((item) => item.sortOrder),
        [0, 1, 2],
      );
    });

    test('rechaza categorías sin nombre', () async {
      final harness = TestHarness();
      final controller = VehicleCategoriesController(
        getVehicleCategories: harness.dependencies.getVehicleCategories,
        saveVehicleCategory: harness.dependencies.saveVehicleCategory,
        deleteVehicleCategory: harness.dependencies.deleteVehicleCategory,
      );

      final result = await controller.save(
        const VehicleCategory(name: '   '),
      );

      expect(result, isA<Failure<VehicleCategory>>());
    });
  });

  group('ServicesController', () {
    const basic = Service(id: 1, name: 'Lavado básico', basePrice: 8000);
    const premium = Service(id: 2, name: 'Lavado completo', basePrice: 15000);

    ServicesController build(TestHarness harness) => ServicesController(
          getServices: harness.dependencies.getServices,
          saveService: harness.dependencies.saveService,
          deleteService: harness.dependencies.deleteService,
          getBusinessSettings: harness.dependencies.getBusinessSettings,
          serviceRepository: harness.services,
        );

    test('usa el precio base cuando no hay precio por categoría', () async {
      final harness = TestHarness(services: const [basic, premium]);
      final controller = build(harness);

      await controller.load();

      expect(controller.services, hasLength(2));
      expect(controller.priceFor(basic, 1), 8000);
      expect(controller.hasSpecificPrice(basic, 1), isFalse);
    });

    test('guarda y limpia precios específicos por categoría', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = build(harness);
      await controller.load();

      final saved = await controller.setPrice(
        service: basic,
        categoryId: 1,
        price: 9500,
      );
      expect(saved.isSuccess, isTrue);
      expect(controller.priceFor(basic, 1), 9500);
      expect(controller.hasSpecificPrice(basic, 1), isTrue);

      final cleared = await controller.clearPrice(
        service: basic,
        categoryId: 1,
      );
      expect(cleared.isSuccess, isTrue);
      expect(controller.priceFor(basic, 1), 8000);
      expect(controller.hasSpecificPrice(basic, 1), isFalse);
    });

    test('rechaza precios negativos', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = build(harness);
      await controller.load();

      final result = await controller.setPrice(
        service: basic,
        categoryId: 1,
        price: -1,
      );

      expect(result, isA<Failure<void>>());
    });

    test('formatea los precios con la moneda configurada', () async {
      final harness = TestHarness(
        services: const [basic],
        settings: const BusinessSettings(
          currencySymbol: 'USD ',
          currencyLocale: 'en_US',
          currencyDecimals: 2,
        ),
      );
      final controller = build(harness);

      await controller.load();

      expect(controller.formatCurrency(1500), contains('USD'));
      expect(controller.formatCurrency(1500), contains('1,500.00'));
    });

    test('valida y agrega un servicio nuevo', () async {
      final harness = TestHarness();
      final controller = build(harness);
      await controller.load();

      final invalid = await controller.save(
        const Service(name: '', basePrice: 1000),
      );
      expect(invalid, isA<Failure<Service>>());

      final valid = await controller.save(
        const Service(name: 'Motor', basePrice: 12000, durationMinutes: 40),
      );
      expect(valid, isA<Success<Service>>());
      expect(controller.services, hasLength(1));
    });

    test('agrega los servicios nuevos al final del catálogo', () async {
      final harness = TestHarness(services: const [basic]);
      final controller = build(harness);
      await controller.load();

      await controller.save(const Service(name: 'Motor', basePrice: 12000));

      expect(controller.services.map((item) => item.name), [
        'Lavado básico',
        'Motor',
      ]);
      expect(controller.services.map((item) => item.sortOrder), [0, 1]);
    });

    test('reordena los servicios y guarda la nueva posición', () async {
      final harness = TestHarness(services: const [basic, premium]);
      final controller = build(harness);
      await controller.load();

      final result = await controller.reorder(1, 0);
      expect(result.isSuccess, isTrue);
      expect(controller.services.map((item) => item.name), [
        'Lavado completo',
        'Lavado básico',
      ]);

      await controller.load();
      expect(controller.services.map((item) => item.name), [
        'Lavado completo',
        'Lavado básico',
      ]);
      expect(controller.services.map((item) => item.sortOrder), [0, 1]);
    });
  });
}
