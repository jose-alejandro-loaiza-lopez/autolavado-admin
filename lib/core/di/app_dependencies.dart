import '../../core/utils/clock.dart';
import '../../data/backup/csv_backup_codec.dart';
import '../../data/backup/json_backup_codec.dart';
import '../../data/local/app_database.dart';
import '../../data/local/service_dao.dart';
import '../../data/local/vehicle_category_dao.dart';
import '../../data/local/wash_order_dao.dart';
import '../../data/repositories/backup_file_repository_impl.dart';
import '../../data/repositories/backup_merge_repository_impl.dart';
import '../../data/repositories/backup_restore_repository_impl.dart';
import '../../data/repositories/business_settings_repository_impl.dart';
import '../../data/repositories/saf_backup_repository.dart';
import '../../data/repositories/service_repository_impl.dart';
import '../../data/repositories/theme_repository_impl.dart';
import '../../data/repositories/ticket_sequence_repository_impl.dart';
import '../../data/repositories/vehicle_category_repository_impl.dart';
import '../../data/repositories/wash_order_repository_impl.dart';
import '../../domain/repositories/backup_file_repository.dart';
import '../../domain/repositories/backup_merge_repository.dart';
import '../../domain/repositories/backup_restore_repository.dart';
import '../../domain/repositories/business_settings_repository.dart';
import '../../domain/repositories/off_device_backup_repository.dart';
import '../../domain/repositories/service_repository.dart';
import '../../domain/repositories/theme_repository.dart';
import '../../domain/repositories/ticket_sequence_repository.dart';
import '../../domain/repositories/vehicle_category_repository.dart';
import '../../domain/repositories/wash_order_repository.dart';
import '../../domain/services/auto_backup_service.dart';
import '../../domain/services/backup_codec.dart';
import '../../domain/usecases/cancel_order.dart';
import '../../domain/usecases/clear_orders.dart';
import '../../domain/usecases/complete_order.dart';
import '../../domain/usecases/create_order.dart';
import '../../domain/usecases/delete_order.dart';
import '../../domain/usecases/delete_service.dart';
import '../../domain/usecases/delete_vehicle_category.dart';
import '../../domain/usecases/export_backup.dart';
import '../../domain/usecases/get_business_settings.dart';
import '../../domain/usecases/get_open_orders.dart';
import '../../domain/usecases/get_order_history.dart';
import '../../domain/usecases/get_order_report.dart';
import '../../domain/usecases/get_services.dart';
import '../../domain/usecases/get_vehicle_categories.dart';
import '../../domain/usecases/import_backup.dart';
import '../../domain/usecases/restore_backup.dart';
import '../../domain/usecases/save_business_settings.dart';
import '../../domain/usecases/save_service.dart';
import '../../domain/usecases/save_vehicle_category.dart';
import '../../domain/usecases/start_order.dart';

/// Composition root de la aplicación.
///
/// Aquí se decide qué implementaciones concretas se usan. Las pantallas y los
/// controladores solo conocen los contratos de dominio, lo que permite
/// sustituirlos por dobles en las pruebas.
class AppDependencies {
  AppDependencies({
    required this.vehicleCategoryRepository,
    required this.serviceRepository,
    required this.washOrderRepository,
    required this.businessSettingsRepository,
    required this.themeRepository,
    required this.backupCodecs,
    required this.backupFileRepository,
    required this.offDeviceBackupRepository,
    required this.backupRestoreRepository,
    this.backupMergeRepository,
    required this.ticketSequenceRepository,
    Clock clock = systemClock,
  }) : _clock = clock;

  factory AppDependencies.production() {
    final database = AppDatabase.instance;

    return AppDependencies(
      vehicleCategoryRepository: VehicleCategoryRepositoryImpl(
        VehicleCategoryDao(database),
      ),
      serviceRepository: ServiceRepositoryImpl(ServiceDao(database)),
      washOrderRepository: WashOrderRepositoryImpl(WashOrderDao(database)),
      businessSettingsRepository: BusinessSettingsRepositoryImpl(),
      themeRepository: ThemeRepositoryImpl(),
      backupCodecs: BackupCodecRegistry([
        const JsonBackupCodec(),
        const CsvBackupCodec(),
      ]),
      backupFileRepository: BackupFileRepositoryImpl(),
      offDeviceBackupRepository: SafBackupRepository(),
      backupRestoreRepository: BackupRestoreRepositoryImpl(database),
      backupMergeRepository: BackupMergeRepositoryImpl(database),
      ticketSequenceRepository: TicketSequenceRepositoryImpl(database),
    );
  }

  final VehicleCategoryRepository vehicleCategoryRepository;
  final ServiceRepository serviceRepository;
  final WashOrderRepository washOrderRepository;
  final BusinessSettingsRepository businessSettingsRepository;
  final ThemeRepository themeRepository;
  final BackupCodecRegistry backupCodecs;
  final BackupFileRepository backupFileRepository;
  final OffDeviceBackupRepository offDeviceBackupRepository;
  final BackupRestoreRepository backupRestoreRepository;
  final BackupMergeRepository? backupMergeRepository;
  final TicketSequenceRepository ticketSequenceRepository;

  final Clock _clock;

  late final GetVehicleCategories getVehicleCategories = GetVehicleCategories(
    repository: vehicleCategoryRepository,
  );

  late final SaveVehicleCategory saveVehicleCategory = SaveVehicleCategory(
    repository: vehicleCategoryRepository,
  );

  late final DeleteVehicleCategory deleteVehicleCategory =
      DeleteVehicleCategory(repository: vehicleCategoryRepository);

  late final GetServices getServices = GetServices(
    repository: serviceRepository,
  );

  late final SaveService saveService = SaveService(
    repository: serviceRepository,
  );

  late final DeleteService deleteService = DeleteService(
    repository: serviceRepository,
  );

  late final GetOpenOrders getOpenOrders = GetOpenOrders(
    repository: washOrderRepository,
  );

  late final GetOrderHistory getOrderHistory = GetOrderHistory(
    repository: washOrderRepository,
  );

  late final GetOrderReport getOrderReport = GetOrderReport(
    repository: washOrderRepository,
  );

  late final CreateOrder createOrder = CreateOrder(
    orderRepository: washOrderRepository,
    settingsRepository: businessSettingsRepository,
    ticketSequenceRepository: ticketSequenceRepository,
    clock: _clock,
  );

  late final StartOrder startOrder = StartOrder(
    repository: washOrderRepository,
    clock: _clock,
  );

  late final CompleteOrder completeOrder = CompleteOrder(
    repository: washOrderRepository,
    settingsRepository: businessSettingsRepository,
    clock: _clock,
  );

  late final CancelOrder cancelOrder = CancelOrder(
    repository: washOrderRepository,
    clock: _clock,
  );

  late final DeleteOrder deleteOrder = DeleteOrder(
    repository: washOrderRepository,
  );

  late final ClearOrders clearOrders = ClearOrders(
    repository: washOrderRepository,
  );

  late final GetBusinessSettings getBusinessSettings = GetBusinessSettings(
    repository: businessSettingsRepository,
  );

  late final SaveBusinessSettings saveBusinessSettings = SaveBusinessSettings(
    repository: businessSettingsRepository,
  );

  late final ExportBackup exportBackup = ExportBackup(
    settingsRepository: businessSettingsRepository,
    categoryRepository: vehicleCategoryRepository,
    serviceRepository: serviceRepository,
    orderRepository: washOrderRepository,
    backupCodecs: backupCodecs,
  );

  late final ImportBackup importBackup = ImportBackup(
    settingsRepository: businessSettingsRepository,
    categoryRepository: vehicleCategoryRepository,
    serviceRepository: serviceRepository,
    orderRepository: washOrderRepository,
    backupCodecs: backupCodecs,
    mergeRepository: backupMergeRepository,
  );

  late final RestoreBackup restoreBackup = RestoreBackup(
    repository: backupRestoreRepository,
    settingsRepository: businessSettingsRepository,
    backupCodecs: backupCodecs,
  );

  late final AutoBackupService autoBackup = AutoBackupService(
    exportBackup: exportBackup,
    restoreBackup: restoreBackup,
    backupCodecs: backupCodecs,
    repository: offDeviceBackupRepository,
    clock: _clock,
  );
}
