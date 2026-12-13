import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../repositories/business_settings_repository.dart';
import '../repositories/service_repository.dart';
import '../repositories/vehicle_category_repository.dart';
import '../repositories/wash_order_repository.dart';
import '../services/backup_codec.dart';
import '../services/backup_isolate.dart';

/// Genera el contenido de un respaldo en el formato indicado.
///
/// Incluye la configuración del negocio, el catálogo y las órdenes. Si se
/// indica un rango, exporta las órdenes completadas en ese rango.
class ExportBackup {
  ExportBackup({
    required BusinessSettingsRepository settingsRepository,
    required VehicleCategoryRepository categoryRepository,
    required ServiceRepository serviceRepository,
    required WashOrderRepository orderRepository,
    required BackupCodecRegistry backupCodecs,
  }) : _settingsRepository = settingsRepository,
       _categoryRepository = categoryRepository,
       _serviceRepository = serviceRepository,
       _orderRepository = orderRepository,
       _backupCodecs = backupCodecs;

  final BusinessSettingsRepository _settingsRepository;
  final VehicleCategoryRepository _categoryRepository;
  final ServiceRepository _serviceRepository;
  final WashOrderRepository _orderRepository;
  final BackupCodecRegistry _backupCodecs;

  Future<Result<BackupPayload>> buildPayload({
    DateTime? start,
    DateTime? end,
  }) async {
    try {
      final settings = await _settingsRepository.get();
      final categories = await _categoryRepository.getAll();
      final services = await _serviceRepository.getAll();
      final prices = await _serviceRepository.getPrices();
      final orders = start != null && end != null
          ? await _orderRepository.getCompletedInRange(start, end)
          : await _orderRepository.getAll();

      return Success(
        BackupPayload(
          settings: settings,
          categories: categories,
          services: services,
          prices: prices,
          orders: orders,
        ),
      );
    } on AppException catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(BackupException('No se pudo exportar el respaldo'));
    }
  }

  Future<Result<String>> call({
    DateTime? start,
    DateTime? end,
    BackupFormat format = BackupFormat.json,
  }) async {
    try {
      final payload = await buildPayload(start: start, end: end);
      switch (payload) {
        case Failure(:final error):
          return Failure(error);
        case Success(:final value):
          final codec = _backupCodecs.forFormat(format);
          return Success(await encodeBackupInIsolate(codec, value));
      }
    } on AppException catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(BackupException('No se pudo exportar el respaldo'));
    }
  }
}
