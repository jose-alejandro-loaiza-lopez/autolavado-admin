import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/error/app_exception.dart';
import '../../domain/entities/auto_backup_settings.dart';
import '../../domain/entities/remote_backup_file.dart';
import '../../domain/repositories/off_device_backup_repository.dart';

/// Implementación del respaldo externo usando el selector de carpetas del
/// sistema (Storage Access Framework en Android).
///
/// El usuario elige una carpeta de Google Drive, OneDrive, etc. una sola vez;
/// el permiso se conserva entre sesiones y la aplicación puede escribir en
/// ella sin volver a pedir confirmación.
class SafBackupRepository implements OffDeviceBackupRepository {
  static const MethodChannel _channel = MethodChannel(
    'com.josefo.autolavado_admin/backup',
  );

  static const String _enabledKey = 'autoBackup.enabled';
  static const String _folderUriKey = 'autoBackup.folderUri';
  static const String _folderLabelKey = 'autoBackup.folderLabel';
  static const String _lastBackupKey = 'autoBackup.lastBackupAt';
  static const String _lastErrorKey = 'autoBackup.lastError';
  static const String _pendingReasonKey = 'autoBackup.pendingReason';

  Future<SharedPreferences> get _preferences => SharedPreferences.getInstance();

  Future<void> _settingsQueue = Future<void>.value();

  /// Serializa la lectura y escritura de la configuración para que dos
  /// operaciones simultáneas no dejen una combinación de valores viejos.
  Future<T> _serializeSettings<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _settingsQueue = _settingsQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  @override
  Future<AutoBackupSettings> loadSettings() {
    return _serializeSettings(_readSettings);
  }

  @override
  Future<void> saveSettings(AutoBackupSettings settings) {
    return _serializeSettings(() => _writeSettings(settings));
  }

  @override
  Future<void> updateSettings(
    AutoBackupSettings Function(AutoBackupSettings current) update,
  ) {
    return _serializeSettings(() async {
      final current = await _readSettings();
      await _writeSettings(update(current));
    });
  }

  Future<AutoBackupSettings> _readSettings() async {
    final prefs = await _preferences;
    return AutoBackupSettings(
      enabled: prefs.getBool(_enabledKey) ?? false,
      folderUri: prefs.getString(_folderUriKey),
      folderLabel: prefs.getString(_folderLabelKey),
      lastBackupAt: _parseDate(prefs.getString(_lastBackupKey)),
      lastError: prefs.getString(_lastErrorKey),
      pendingReason: prefs.getString(_pendingReasonKey),
    );
  }

  Future<void> _writeSettings(AutoBackupSettings settings) async {
    final prefs = await _preferences;
    await prefs.setBool(_enabledKey, settings.enabled);
    await _writeOrRemove(prefs, _folderUriKey, settings.folderUri);
    await _writeOrRemove(prefs, _folderLabelKey, settings.folderLabel);
    await _writeOrRemove(
      prefs,
      _lastBackupKey,
      settings.lastBackupAt?.toIso8601String(),
    );
    await _writeOrRemove(prefs, _lastErrorKey, settings.lastError);
    await _writeOrRemove(prefs, _pendingReasonKey, settings.pendingReason);
  }

  @override
  Future<AutoBackupFolder?> pickFolder() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'pickFolder',
      );
      if (result == null) return null;

      final uri = (result['uri'] as String?)?.trim();
      if (uri == null || uri.isEmpty) return null;

      final label = (result['label'] as String?)?.trim();
      return AutoBackupFolder(
        uri: uri,
        label: label == null || label.isEmpty ? 'Carpeta de respaldo' : label,
      );
    } on PlatformException catch (error) {
      throw _asBackupException(error);
    }
  }

  @override
  Future<List<RemoteBackupFile>> listFiles() async {
    final settings = await loadSettings();
    final uri = settings.folderUri;
    if (uri == null || uri.isEmpty) return const [];

    try {
      final rows = await _channel.invokeListMethod<dynamic>(
        'listFiles',
        <String, Object>{'uri': uri},
      );
      if (rows == null) return const [];

      return [
        for (final row in rows)
          if (row is Map)
            RemoteBackupFile(
              name: (row['name'] as String?) ?? '',
              size: (row['size'] as num?)?.toInt() ?? 0,
              modifiedAt: _parseEpoch(row['modifiedAt']),
            ),
      ].where((file) => file.name.isNotEmpty).toList();
    } on PlatformException catch (error) {
      throw _asBackupException(error);
    }
  }

  @override
  Future<void> writeFile(String name, String content) async {
    final uri = await _requiredFolderUri();
    final directory = await getTemporaryDirectory();
    final temp = File(
      '${directory.path}/backup_upload_'
      '${DateTime.now().microsecondsSinceEpoch}.json',
    );

    try {
      // Se escribe el contenido a un archivo temporal para no enviar una
      // cadena enorme por el canal nativo ni bloquear el hilo de UI.
      await temp.writeAsString(content, flush: true);
      await _channel.invokeMethod<void>('writeFileFromPath', <String, Object>{
        'uri': uri,
        'name': name,
        'path': temp.path,
      });
    } on PlatformException catch (error) {
      throw _asBackupException(error);
    } finally {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {
        // El archivo temporal es best-effort; el sistema lo limpia después.
      }
    }
  }

  @override
  Future<String> readFile(String name) async {
    final uri = await _requiredFolderUri();
    try {
      final content = await _channel.invokeMethod<String>(
        'readFile',
        <String, Object>{'uri': uri, 'name': name},
      );
      if (content == null) {
        throw const BackupException('El archivo de respaldo está vacío');
      }
      return content;
    } on PlatformException catch (error) {
      throw _asBackupException(error);
    }
  }

  @override
  Future<void> deleteFile(String name) async {
    final uri = await _requiredFolderUri();
    try {
      await _channel.invokeMethod<void>('deleteFile', <String, Object>{
        'uri': uri,
        'name': name,
      });
    } on PlatformException catch (error) {
      throw _asBackupException(error);
    }
  }

  Future<String> _requiredFolderUri() async {
    final settings = await loadSettings();
    final uri = settings.folderUri;
    if (uri == null || uri.isEmpty) {
      throw const BackupException('No hay una carpeta de respaldo configurada');
    }
    return uri;
  }

  BackupException _asBackupException(PlatformException error) {
    if (error.code == 'permission_denied' || error.code == 'folder_missing') {
      return const BackupException(
        'La carpeta de respaldo ya no está disponible. Vuelva a seleccionarla.',
      );
    }
    final message = error.message?.trim();
    return BackupException(
      message == null || message.isEmpty
          ? 'No se pudo acceder a la carpeta de respaldo'
          : message,
    );
  }

  static Future<void> _writeOrRemove(
    SharedPreferences prefs,
    String key,
    String? value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  }

  static DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static DateTime? _parseEpoch(Object? value) {
    if (value is! num || value <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }
}
