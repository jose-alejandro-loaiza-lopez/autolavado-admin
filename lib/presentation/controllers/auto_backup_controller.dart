import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../domain/entities/auto_backup_settings.dart';
import '../../domain/entities/remote_backup_file.dart';
import '../../domain/services/auto_backup_service.dart';
import 'base_controller.dart';

/// Estado de la pantalla de respaldo automático.
class AutoBackupController extends BaseController {
  AutoBackupController({required AutoBackupService service})
    : _service = service;

  final AutoBackupService _service;

  AutoBackupSettings _settings = const AutoBackupSettings();
  List<RemoteBackupFile> _files = const [];
  bool _busy = false;

  AutoBackupSettings get settings => _settings;

  List<RemoteBackupFile> get files => List.unmodifiable(_files);

  bool get isBusy => _busy;

  int get retentionDays => _service.retentionDays;

  Future<void> load() async {
    beginLoad();
    try {
      await _reload();
      if (isDisposed) return;
      finishLoad();
    } catch (_) {
      failLoad('No se pudo cargar el respaldo automático');
    }
  }

  Future<Result<void>> setEnabled(bool enabled) async {
    if (_busy) return _busyFailure();
    _busy = true;
    notify();

    try {
      final result = await _service.setEnabled(enabled);
      await _reload();
      return result;
    } finally {
      _busy = false;
      notify();
    }
  }

  Future<Result<AutoBackupFolder?>> chooseFolder() async {
    if (_busy) {
      return const Failure(BackupException('Hay otra operación en curso'));
    }
    _busy = true;
    notify();

    try {
      final result = await _service.selectFolder();
      if (result.isSuccess) await _service.flush();
      await _reload();
      return result;
    } finally {
      _busy = false;
      notify();
    }
  }

  Future<Result<void>> backupNow() async {
    if (_busy) return _busyFailure();
    _busy = true;
    notify();

    try {
      final result = await _service.backupNow(force: true);
      await _reload();
      return result;
    } finally {
      _busy = false;
      notify();
    }
  }

  Future<Result<List<RemoteBackupFile>>> refreshFiles() async {
    if (_busy) {
      return const Failure(BackupException('Hay otra operación en curso'));
    }
    _busy = true;
    notify();

    try {
      final result = await _service.listBackups();
      _files = result.valueOrNull ?? _files;
      return result;
    } finally {
      _busy = false;
      notify();
    }
  }

  Future<Result<int>> restore(String fileName) async {
    if (_busy) {
      return const Failure(BackupException('Hay otra operación en curso'));
    }
    _busy = true;
    notify();

    try {
      final result = await _service.restore(fileName);
      await _reload();
      return result;
    } finally {
      _busy = false;
      notify();
    }
  }

  Future<void> _reload() async {
    _settings = await _service.loadSettings();
    final files = await _service.listBackups();
    _files = files.valueOrNull ?? _files;
  }

  Failure<void> _busyFailure() =>
      const Failure(BackupException('Hay otra operación en curso'));
}
