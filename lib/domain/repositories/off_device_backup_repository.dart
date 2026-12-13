import '../entities/auto_backup_settings.dart';
import '../entities/remote_backup_file.dart';

/// Acceso a una carpeta externa (Google Drive, OneDrive, etc.) a través del
/// selector de carpetas del sistema.
///
/// Se abstrae para que el servicio de respaldo y la interfaz no dependan de
/// plugins del sistema operativo y puedan probarse con dobles.
abstract interface class OffDeviceBackupRepository {
  Future<AutoBackupSettings> loadSettings();

  Future<void> saveSettings(AutoBackupSettings settings);

  /// Actualiza la configuración a partir del valor más reciente.
  ///
  /// Permite cambiar un campo (pendiente, último éxito, carpeta) sin
  /// sobrescribir con un objeto cargado antes de otra operación concurrente.
  Future<void> updateSettings(
    AutoBackupSettings Function(AutoBackupSettings current) update,
  );

  /// Abre el selector de carpetas y devuelve la carpeta elegida.
  ///
  /// Devuelve `null` si el usuario cancela.
  Future<AutoBackupFolder?> pickFolder();

  /// Lista los archivos de respaldo de la carpeta configurada.
  Future<List<RemoteBackupFile>> listFiles();

  /// Escribe (o reemplaza) un archivo en la carpeta configurada.
  Future<void> writeFile(String name, String content);

  Future<String> readFile(String name);

  Future<void> deleteFile(String name);
}
