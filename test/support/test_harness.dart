import 'package:autolavado_admin/core/di/app_dependencies.dart';
import 'package:autolavado_admin/data/backup/csv_backup_codec.dart';
import 'package:autolavado_admin/data/backup/json_backup_codec.dart';
import 'package:autolavado_admin/domain/entities/business_settings.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/services/backup_codec.dart';

import '../fakes/fake_backup_file_repository.dart';
import '../fakes/fake_backup_restore_repository.dart';
import '../fakes/fake_business_settings_repository.dart';
import '../fakes/fake_off_device_backup_repository.dart';
import '../fakes/fake_service_repository.dart';
import '../fakes/fake_theme_repository.dart';
import '../fakes/fake_ticket_sequence_repository.dart';
import '../fakes/fake_vehicle_category_repository.dart';
import '../fakes/fake_wash_order_repository.dart';

/// Agrupa los dobles y las dependencias ya cableadas para las pruebas.
class TestHarness {
  TestHarness({
    List<VehicleCategory> categories = const [],
    List<Service> services = const [],
    List<WashOrder> orders = const [],
    BusinessSettings settings = const BusinessSettings(),
    DateTime? now,
  }) : vehicleCategories = FakeVehicleCategoryRepository(
         categories: categories,
       ),
       services = FakeServiceRepository(services: services),
       washOrders = FakeWashOrderRepository(orders: orders),
       businessSettings = FakeBusinessSettingsRepository(settings: settings),
       theme = FakeThemeRepository(),
       backupFiles = FakeBackupFileRepository(),
       offDeviceBackup = FakeOffDeviceBackupRepository(now: now),
       ticketSequence = FakeTicketSequenceRepository(),
       now = now ?? DateTime(2026, 6, 15, 10) {
    backupRestore = FakeBackupRestoreRepository(
      categories: vehicleCategories,
      services: this.services,
      orders: washOrders,
    );
    dependencies = AppDependencies(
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
      offDeviceBackupRepository: offDeviceBackup,
      backupRestoreRepository: backupRestore,
      ticketSequenceRepository: ticketSequence,
      clock: () => this.now,
    );
  }

  final FakeVehicleCategoryRepository vehicleCategories;
  final FakeServiceRepository services;
  final FakeWashOrderRepository washOrders;
  final FakeBusinessSettingsRepository businessSettings;
  final FakeThemeRepository theme;
  final FakeBackupFileRepository backupFiles;
  final FakeOffDeviceBackupRepository offDeviceBackup;
  late final FakeBackupRestoreRepository backupRestore;
  final FakeTicketSequenceRepository ticketSequence;
  final DateTime now;

  late final AppDependencies dependencies;
}
