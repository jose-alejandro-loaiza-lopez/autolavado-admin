import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/repositories/backup_file_repository.dart';

/// Adaptador de plugins del sistema para leer y compartir archivos de respaldo.
class BackupFileRepositoryImpl implements BackupFileRepository {
  @override
  Future<String?> pickBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'csv'],
    );

    final path = result?.files.single.path;
    if (path == null) return null;

    return File(path).readAsString();
  }

  @override
  Future<void> shareBackupFile(String content, String fileName) async {
    final directory = await getTemporaryDirectory();
    await _cleanOldBackups(directory);
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(content);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Respaldo Autolavado Admin',
    );
  }

  /// Elimina exportaciones temporales antiguas para no conservar datos
  /// personales ni llenar el almacenamiento del dispositivo.
  Future<void> _cleanOldBackups(Directory directory) async {
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    try {
      await for (final entity in directory.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (!name.startsWith('autolavado_backup_')) continue;
        final modified = await entity.lastModified();
        if (modified.isBefore(cutoff)) {
          try {
            await entity.delete();
          } catch (_) {
            // La limpieza es best-effort.
          }
        }
      }
    } catch (_) {
      // Si no se puede listar, la exportación actual sigue funcionando.
    }
  }
}
