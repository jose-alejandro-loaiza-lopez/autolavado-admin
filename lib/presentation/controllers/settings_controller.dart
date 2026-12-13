import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../domain/repositories/backup_file_repository.dart';
import '../../domain/services/auto_backup_service.dart';
import '../../domain/services/backup_codec.dart';
import '../../domain/usecases/clear_orders.dart';
import '../../domain/usecases/export_backup.dart';
import '../../domain/usecases/import_backup.dart';
import 'base_controller.dart';

/// Estado de la pantalla de configuración.
class SettingsController extends BaseController {
  SettingsController({
    required ExportBackup exportBackup,
    required ImportBackup importBackup,
    required ClearOrders clearOrders,
    required BackupFileRepository backupFileRepository,
    AutoBackupService? autoBackup,
  }) : _exportBackup = exportBackup,
       _importBackup = importBackup,
       _clearOrders = clearOrders,
       _backupFiles = backupFileRepository,
       _autoBackup = autoBackup;

  final ExportBackup _exportBackup;
  final ImportBackup _importBackup;
  final ClearOrders _clearOrders;
  final BackupFileRepository _backupFiles;
  final AutoBackupService? _autoBackup;

  bool _isBusy = false;

  bool get isBusy => _isBusy;

  Future<Result<String>> exportBackup({
    DateTime? start,
    DateTime? end,
    BackupFormat format = BackupFormat.json,
  }) async {
    if (_isBusy) {
      return const Failure(BackupException('Hay otra operación en curso'));
    }
    _isBusy = true;
    notify();

    try {
      final result = await _exportBackup(
        start: start,
        end: end,
        format: format,
      );

      switch (result) {
        case Success(:final value):
          try {
            await _backupFiles.shareBackupFile(
              value,
              'autolavado_backup_${DateTime.now().millisecondsSinceEpoch}'
              '.${format.extension}',
            );
            return const Success('Archivo exportado correctamente');
          } catch (_) {
            return const Failure(
              BackupException('No se pudo compartir el archivo'),
            );
          }
        case Failure(:final error):
          return Failure(error);
      }
    } catch (_) {
      return const Failure(BackupException('No se pudo exportar el respaldo'));
    } finally {
      _isBusy = false;
      notify();
    }
  }

  /// Devuelve `null` si el usuario cancela la selección del archivo.
  Future<Result<int>?> importBackup() async {
    if (_isBusy) {
      return const Failure(BackupException('Hay otra operación en curso'));
    }

    _isBusy = true;
    notify();

    try {
      final content = await _backupFiles.pickBackupFile();
      if (content == null) return null;
      final result = await _importBackup(content);
      if (result.isSuccess) _autoBackup?.notifyChange('importacion');
      return result;
    } catch (_) {
      return const Failure(
        BackupException('No se pudo leer el archivo seleccionado'),
      );
    } finally {
      _isBusy = false;
      notify();
    }
  }

  Future<Result<void>> clearAllOrders({bool skipBackup = false}) async {
    if (_isBusy) {
      return const Failure(BackupException('Hay otra operación en curso'));
    }
    _isBusy = true;
    notify();

    try {
      if (!skipBackup && _autoBackup != null) {
        final backup = await _autoBackup.backupNow(
          reason: 'antes de borrar historial',
          force: true,
        );
        if (backup.isFailure) {
          return Failure(
            BackupException(
              'No se pudo crear la copia de seguridad antes de borrar: '
              '${backup.errorOrNull?.message ?? 'error desconocido'}',
            ),
          );
        }
      }
      return await _clearOrders();
    } finally {
      _isBusy = false;
      notify();
    }
  }
}
