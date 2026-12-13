import '../services/backup_codec.dart';

/// Persistencia atómica de un snapshot completo para una restauración exacta.
///
/// A diferencia de la importación por combinación, esta operación reemplaza
/// todo el contenido de la base de datos local dentro de una sola transacción.
abstract interface class BackupRestoreRepository {
  Future<void> replaceAll(BackupPayload payload);
}
