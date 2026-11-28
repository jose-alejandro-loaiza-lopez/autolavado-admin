import 'package:autolavado_admin/core/di/app_dependencies.dart';
import 'package:autolavado_admin/data/backup/csv_backup_codec.dart';
import 'package:autolavado_admin/data/backup/json_backup_codec.dart';
import 'package:autolavado_admin/domain/entities/parking_record.dart';
import 'package:autolavado_admin/domain/entities/pricing_type.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/domain/entities/vehicle_type.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/services/backup_codec.dart';

import '../fakes/fake_backup_file_repository.dart';
import '../fakes/fake_business_settings_repository.dart';
import '../fakes/fake_parking_repository.dart';
import '../fakes/fake_service_repository.dart';
import '../fakes/fake_theme_repository.dart';
import '../fakes/fake_vehicle_category_repository.dart';
import '../fakes/fake_vehicle_type_repository.dart';
import '../fakes/fake_wash_order_repository.dart';

/// Agrupa los dobles y las dependencias ya cableadas para las pruebas.
class TestHarness {
  TestHarness({
    List<ParkingRecord> records = const [],
    List<VehicleType> types = const [],
    List<VehicleCategory> categories = const [],
    List<Service> services = const [],
    List<WashOrder> orders = const [],
    DateTime? now,
  })  : parking = FakeParkingRepository(records: records),
        vehicleTypes = FakeVehicleTypeRepository(types: types),
        vehicleCategories = FakeVehicleCategoryRepository(
          categories: categories,
        ),
        services = FakeServiceRepository(services: services),
        washOrders = FakeWashOrderRepository(orders: orders),
        businessSettings = FakeBusinessSettingsRepository(),
        theme = FakeThemeRepository(),
        backupFiles = FakeBackupFileRepository(),
        now = now ?? DateTime(2026, 6, 15, 10) {
    dependencies = AppDependencies(
      parkingRepository: parking,
      vehicleTypeRepository: vehicleTypes,
      vehicleCategoryRepository: vehicleCategories,
      serviceRepository: this.services,
      washOrderRepository: washOrders,
      businessSettingsRepository: businessSettings,
      themeRepository: theme,
      backupCodecs: BackupCodecRegistry([
        const JsonBackupCodec(),
        const CsvBackupCodec(),
      ]),
      backupFileRepository: backupFiles,
      clock: () => this.now,
    );
  }

  final FakeParkingRepository parking;
  final FakeVehicleTypeRepository vehicleTypes;
  final FakeVehicleCategoryRepository vehicleCategories;
  final FakeServiceRepository services;
  final FakeWashOrderRepository washOrders;
  final FakeBusinessSettingsRepository businessSettings;
  final FakeThemeRepository theme;
  final FakeBackupFileRepository backupFiles;
  final DateTime now;

  late final AppDependencies dependencies;

  static const VehicleType car = VehicleType(
    id: 1,
    name: 'Carro',
    pricingType: PricingType.perHour,
    price: 5000,
    isDefault: true,
  );

  static const VehicleType motorcycle = VehicleType(
    id: 2,
    name: 'Moto',
    pricingType: PricingType.perHour,
    price: 3000,
    isDefault: true,
  );

  static const VehicleType bicycle = VehicleType(
    id: 3,
    name: 'Bicicleta',
    pricingType: PricingType.flatRate,
    price: 2000,
    isDefault: true,
  );

  static const List<VehicleType> defaultTypes = [car, motorcycle, bicycle];
}
