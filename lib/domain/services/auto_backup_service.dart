import 'dart:async';

import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/clock.dart';
import '../entities/auto_backup_settings.dart';
import '../entities/remote_backup_file.dart';
import '../repositories/off_device_backup_repository.dart';
import '../services/backup_codec.dart';
import '../services/backup_isolate.dart';
import '../usecases/export_backup.dart';
import '../usecases/restore_backup.dart';

/// Respaldo completo automático fuera del dispositivo.
///
/// Cada movimiento importante (ingreso, despacho, cancelación, eliminación o
/// importación) genera un snapshot JSON completo y lo guarda en una carpeta
/// externa elegida por el usuario (normalmente Google Drive u OneDrive).
///
/// Se conserva la **última revisión de cada día** y se eliminan las copias más
/// antiguas después de [retentionDays] días. Así el respaldo no satura la nube
/// y siempre existe una copia reciente para recuperar la aplicación si el
/// teléfono deja de funcionar.
class AutoBackupService {
  AutoBackupService({
    required ExportBackup exportBackup,
    required RestoreBackup restoreBackup,
    required BackupCodecRegistry backupCodecs,
    required OffDeviceBackupRepository repository,
    Clock clock = systemClock,
    this.retentionDays = 7,
  }) : assert(retentionDays > 0, 'La retención debe ser al menos de un día'),
       _exportBackup = exportBackup,
       _restoreBackup = restoreBackup,
       _backupCodecs = backupCodecs,
       _repository = repository,
       _clock = clock;

  static const String fileNamePrefix = 'autolavado_';

  /// Cantidad de días (incluido hoy) que se conservan en la carpeta externa.
  final int retentionDays;

  final ExportBackup _exportBackup;
  final RestoreBackup _restoreBackup;
  final BackupCodecRegistry _backupCodecs;
  final OffDeviceBackupRepository _repository;
  final Clock _clock;

  Future<void> _queue = Future<void>.value();
  String? _pendingReason;
  bool _notificationWorker = false;
  int _changeGeneration = 0;
  int _revisionCounter = 0;

  /// Reintenta un respaldo pendiente al abrir la aplicación.
  ///
  /// Si la app se cerró entre el movimiento y el respaldo, o si el archivo
  /// quedó pendiente por falta de conexión, se vuelve a intentar en el
  /// siguiente arranque. También crea el primer snapshot del día.
  Future<void> initialize() async {
    try {
      final settings = await _repository.loadSettings();
      if (!settings.enabled || !settings.isConfigured) return;

      // Se crea una copia al iniciar aunque ya exista una del día: así se
      // recupera cualquier movimiento que no alcanzó a persistirse antes de
      // que Android cerrara el proceso.
      await backupNow(reason: settings.pendingReason ?? 'inicio');
    } catch (_) {
      // El respaldo nunca debe impedir que la aplicación arranque.
    }
  }

  Future<AutoBackupSettings> loadSettings() => _repository.loadSettings();

  /// Abre el selector de carpeta y activa el respaldo automático si el usuario
  /// elige una.
  Future<Result<AutoBackupFolder?>> selectFolder() async {
    try {
      final folder = await _repository.pickFolder();
      if (folder == null) return const Success(null);

      await _repository.updateSettings(
        (current) => current.copyWith(
          folderUri: folder.uri,
          folderLabel: folder.label,
          enabled: true,
          lastBackupAt: null,
          lastError: null,
          pendingReason: 'carpeta configurada',
        ),
      );

      // Deja una primera copia disponible de inmediato.
      unawaited(backupNow(reason: 'carpeta configurada', force: true));
      return Success(folder);
    } catch (error) {
      return Failure(BackupException(_messageFor(error)));
    }
  }

  Future<Result<void>> setEnabled(bool enabled) async {
    try {
      final settings = await _repository.loadSettings();
      if (enabled && !settings.isConfigured) {
        return const Failure(
          BackupException('Primero seleccione la carpeta de respaldo'),
        );
      }

      await _repository.updateSettings(
        (current) => current.copyWith(
          enabled: enabled,
          pendingReason: enabled ? 'reactivacion' : current.pendingReason,
        ),
      );
      if (enabled) {
        unawaited(backupNow(reason: 'reactivacion', force: true));
      }
      return const Success(null);
    } catch (error) {
      return Failure(BackupException(_messageFor(error)));
    }
  }

  /// Registra un movimiento y programa el respaldo sin bloquear la operación.
  ///
  /// Si llegan varios movimientos mientras un respaldo está en curso, se
  /// agrupan en una sola copia más: el snapshot siempre refleja el último
  /// estado, así que no hace falta escribir varias veces el mismo archivo.
  void notifyChange(String reason) {
    _changeGeneration++;
    _pendingReason = reason;
    // La marca se persiste de inmediato, sin esperar a que termine la cola de
    // escritura. Si el proceso muere ahora, el arranque siguiente reintenta.
    unawaited(_markPending(reason));
    if (_notificationWorker) return;
    _notificationWorker = true;
    unawaited(_drainNotifications());
  }

  Future<void> _markPending(String reason) async {
    try {
      await _repository.updateSettings((current) {
        if (!current.enabled || !current.isConfigured) return current;
        return current.copyWith(pendingReason: reason);
      });
    } catch (_) {
      // El respaldo sigue siendo best-effort; no debe romper la operación.
    }
  }

  Future<void> _drainNotifications() async {
    while (true) {
      final reason = _pendingReason;
      _pendingReason = null;
      if (reason == null) break;
      await backupNow(reason: reason);
    }
    _notificationWorker = false;
  }

  /// Genera y guarda el snapshot completo si el respaldo está configurado.
  ///
  /// [force] permite ejecutar un respaldo manual aunque el respaldo automático
  /// esté desactivado. Las llamadas se serializan: si llegan dos movimientos
  /// seguidos, el segundo espera a que termine el primero. La retención
  /// conserva únicamente la revisión más reciente de cada día.
  Future<Result<void>> backupNow({
    String reason = 'manual',
    bool force = false,
  }) {
    final completer = Completer<Result<void>>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await _runBackup(reason, force: force));
      } catch (error) {
        completer.complete(Failure(BackupException(_messageFor(error))));
      }
    });
    return completer.future;
  }

  /// Espera a que termine la cola de respaldos (útil en pruebas).
  Future<void> flush() async {
    do {
      await _queue;
      await Future<void>.delayed(Duration.zero);
    } while (_notificationWorker || _pendingReason != null);
  }

  Future<Result<List<RemoteBackupFile>>> listBackups() async {
    try {
      final files = await _repository.listFiles();
      final sorted = [...files]..sort((a, b) => _compareNewest(b, a));
      return Success(sorted);
    } catch (error) {
      return Failure(BackupException(_messageFor(error)));
    }
  }

  /// Restaura un snapshot reemplazando el estado actual.
  ///
  /// Se ejecuta en la misma cola que los respaldos para que una exportación no
  /// capture una mezcla del estado anterior y el restaurado.
  Future<Result<int>> restore(String fileName) {
    final completer = Completer<Result<int>>();
    _queue = _queue.then((_) async {
      try {
        final content = await _repository.readFile(fileName);
        final result = await _restoreBackup(content);
        completer.complete(result);
        if (result.isSuccess) {
          unawaited(backupNow(reason: 'restauracion', force: true));
        }
      } catch (error) {
        completer.complete(Failure(BackupException(_messageFor(error))));
      }
    });
    return completer.future;
  }

  Future<Result<void>> _runBackup(String reason, {bool force = false}) async {
    AutoBackupSettings settings;
    try {
      settings = await _repository.loadSettings();
    } catch (error) {
      return Failure(BackupException(_messageFor(error)));
    }

    if (!settings.isConfigured) {
      return force
          ? const Failure(
              BackupException('No hay una carpeta de respaldo configurada'),
            )
          : const Success(null);
    }
    if (!settings.enabled && !force) {
      return const Success(null);
    }

    final generationAtStart = _changeGeneration;

    // Se marca el pendiente antes de exportar para poder reintentar si la app
    // se cierra a mitad del proceso.
    try {
      await _repository.updateSettings(
        (current) => current.copyWith(pendingReason: reason),
      );
    } catch (_) {
      // Continuamos: el snapshot todavía puede guardarse.
    }

    try {
      final payload = await _exportBackup.buildPayload();
      switch (payload) {
        case Failure(:final error):
          await _rememberFailure(reason, error.message);
          return Failure(error);
        case Success(:final value):
          // La codificación JSON se hace fuera del hilo de UI para que la
          // aplicación no se congele aunque el historial sea grande.
          final codec = _backupCodecs.forFormat(BackupFormat.json);
          final content = await encodeBackupInIsolate(
            codec,
            value,
            compact: true,
          );
          await _repository.writeFile(revisionFileNameFor(_clock()), content);
      }

      // La limpieza de copias viejas es best-effort: si falla, el snapshot
      // recién guardado sigue siendo válido.
      try {
        await _pruneOldSnapshots();
      } catch (_) {}

      await _repository.updateSettings((current) {
        final stillPending = _changeGeneration != generationAtStart;
        return current.copyWith(
          lastBackupAt: _clock(),
          lastError: null,
          pendingReason: stillPending
              ? _pendingReason ?? current.pendingReason ?? 'cambio'
              : null,
        );
      });
      return const Success(null);
    } catch (error) {
      final message = _messageFor(error);
      await _rememberFailure(reason, message);
      return Failure(BackupException(message));
    }
  }

  Future<void> _rememberFailure(String reason, String message) async {
    try {
      await _repository.updateSettings(
        (current) => current.copyWith(lastError: message, pendingReason: reason),
      );
    } catch (_) {
      // Si ni siquiera se puede guardar el error, no hay nada más que hacer.
    }
  }

  /// Elimina las copias que ya no corresponden a los últimos [retentionDays]
  /// días y los duplicados de un mismo día.
  Future<void> _pruneOldSnapshots() async {
    final files = await _repository.listFiles();
    if (files.isEmpty) return;

    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final cutoff = today.subtract(Duration(days: retentionDays - 1));

    final newestByDay = <DateTime, RemoteBackupFile>{};
    for (final file in files) {
      final day = file.day;
      if (day == null) continue;
      final previous = newestByDay[day];
      if (previous == null || _compareNewest(file, previous) > 0) {
        newestByDay[day] = file;
      }
    }

    for (final file in files) {
      final day = file.day;
      if (day == null) continue;

      final withinRetention = !day.isBefore(cutoff);
      final isNewestOfDay = newestByDay[day]?.name == file.name;
      if (withinRetention && isNewestOfDay) continue;

      try {
        await _repository.deleteFile(file.name);
      } catch (_) {
        // Si no se puede borrar una copia vieja, no se interrumpe el respaldo.
      }
    }
  }

  /// Nombre base del archivo para un día: `autolavado_AAAA-MM-DD.json`.
  String fileNameFor(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$fileNamePrefix$year-$month-$day.json';
  }

  /// Nombre versionado: `autolavado_AAAA-MM-DD_<revision>.json`.
  ///
  /// Cada movimiento crea una revisión nueva. La anterior solo se elimina
  /// después de que la nueva se escribió correctamente, de modo que un fallo
  /// del proveedor SAF no destruye la última copia válida.
  String revisionFileNameFor(DateTime date) {
    final base = fileNameFor(date).replaceFirst('.json', '');
    final revision = '${date.microsecondsSinceEpoch}_${_revisionCounter++}';
    return '${base}_$revision.json';
  }

  static DateTime _modifiedAt(RemoteBackupFile file) =>
      file.modifiedAt ?? file.day ?? DateTime(0);

  static int _compareNewest(RemoteBackupFile a, RemoteBackupFile b) {
    final byModified = _modifiedAt(a).compareTo(_modifiedAt(b));
    if (byModified != 0) return byModified;
    return a.name.compareTo(b.name);
  }

  static String _messageFor(Object error) {
    if (error is AppException) return error.message;
    return 'No se pudo guardar el respaldo fuera del dispositivo';
  }
}
