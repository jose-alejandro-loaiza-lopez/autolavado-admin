import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../repositories/backup_restore_repository.dart';
import '../repositories/business_settings_repository.dart';
import '../services/backup_codec.dart';
import '../services/backup_isolate.dart';

/// Restaura un snapshot reemplazando por completo el estado actual.
///
/// La base SQLite se reemplaza en una sola transacción. La configuración vive
/// en `SharedPreferences`, así que se intenta compensar si la transacción
/// falla después de guardarla.
class RestoreBackup {
  RestoreBackup({
    required BackupRestoreRepository repository,
    required BusinessSettingsRepository settingsRepository,
    required BackupCodecRegistry backupCodecs,
  }) : _repository = repository,
       _settingsRepository = settingsRepository,
       _backupCodecs = backupCodecs;

  final BackupRestoreRepository _repository;
  final BusinessSettingsRepository _settingsRepository;
  final BackupCodecRegistry _backupCodecs;

  Future<Result<int>> call(String content) async {
    try {
      final payload = await decodeBackupInIsolate(
        _backupCodecs.detect(content),
        content,
      );
      if (payload.isEmpty) {
        return const Failure(
          BackupException('El archivo no contiene datos para restaurar'),
        );
      }

      final previousSettings = await _settingsRepository.get();
      final newSettings = payload.settings;
      if (newSettings != null) {
        await _settingsRepository.save(newSettings);
      }

      try {
        await _repository.replaceAll(payload);
      } catch (error) {
        if (newSettings != null) {
          try {
            await _settingsRepository.save(previousSettings);
          } catch (_) {
            // La base no cambió; se conserva al menos el error original.
          }
        }
        rethrow;
      }

      return Success(payload.orders.length);
    } on AppException catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(
        BackupException('No se pudo restaurar el respaldo'),
      );
    }
  }
}
