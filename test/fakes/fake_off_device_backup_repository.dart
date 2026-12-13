import 'dart:async';

import 'package:autolavado_admin/core/error/app_exception.dart';
import 'package:autolavado_admin/domain/entities/auto_backup_settings.dart';
import 'package:autolavado_admin/domain/entities/remote_backup_file.dart';
import 'package:autolavado_admin/domain/repositories/off_device_backup_repository.dart';

/// Doble en memoria de la carpeta externa de respaldos.
class FakeOffDeviceBackupRepository implements OffDeviceBackupRepository {
  FakeOffDeviceBackupRepository({
    this.settings = const AutoBackupSettings(
      enabled: true,
      folderUri: 'fake://respaldo',
      folderLabel: 'Carpeta de prueba',
    ),
    DateTime? now,
  }) : now = now ?? DateTime(2026, 6, 15, 10);

  AutoBackupSettings settings;
  AutoBackupFolder? folderToPick;
  DateTime now;

  final Map<String, String> files = {};
  final Map<String, DateTime> modifiedAt = {};

  bool failWrites = false;
  bool failReads = false;
  int pickCalls = 0;
  int writeCalls = 0;
  Completer<void>? writeBlocker;

  @override
  Future<AutoBackupSettings> loadSettings() async => settings;

  @override
  Future<void> saveSettings(AutoBackupSettings settings) async {
    this.settings = settings;
  }

  @override
  Future<void> updateSettings(
    AutoBackupSettings Function(AutoBackupSettings current) update,
  ) async {
    settings = update(settings);
  }

  @override
  Future<AutoBackupFolder?> pickFolder() async {
    pickCalls++;
    final folder = folderToPick;
    if (folder == null) return null;
    settings = settings.copyWith(
      folderUri: folder.uri,
      folderLabel: folder.label,
      enabled: true,
    );
    return folder;
  }

  @override
  Future<List<RemoteBackupFile>> listFiles() async {
    return [
      for (final entry in files.entries)
        RemoteBackupFile(
          name: entry.key,
          size: entry.value.length,
          modifiedAt: modifiedAt[entry.key],
        ),
    ];
  }

  @override
  Future<void> writeFile(String name, String content) async {
    writeCalls++;
    if (failWrites) {
      throw const BackupException('No hay conexión con la carpeta externa');
    }
    await writeBlocker?.future;
    files[name] = content;
    modifiedAt[name] = now;
  }

  @override
  Future<String> readFile(String name) async {
    if (failReads) {
      throw const BackupException('No se pudo leer el respaldo');
    }
    final content = files[name];
    if (content == null) {
      throw const BackupException('El respaldo no existe');
    }
    return content;
  }

  @override
  Future<void> deleteFile(String name) async {
    files.remove(name);
    modifiedAt.remove(name);
  }
}
