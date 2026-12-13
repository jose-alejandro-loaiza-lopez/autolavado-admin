import '../services/backup_codec.dart';

/// Importación por combinación ejecutada en una sola transacción SQLite.
///
/// Reutiliza categorías y servicios por nombre, remapea referencias y evita
/// duplicar órdenes. A diferencia de la restauración exacta, no elimina los
/// datos existentes.
abstract interface class BackupMergeRepository {
  /// Devuelve la cantidad de órdenes nuevas insertadas.
  Future<int> merge(BackupPayload payload);
}
