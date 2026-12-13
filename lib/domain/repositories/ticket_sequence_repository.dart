/// Consecutivo persistente de tickets.
///
/// Se guarda fuera de SQLite para no cambiar el esquema v1. El valor nunca
/// retrocede, incluso si se elimina la última orden o se borra el historial.
abstract interface class TicketSequenceRepository {
  /// Devuelve el siguiente consecutivo para [prefix].
  ///
  /// [minimum] es el mayor consecutivo ya usado en las órdenes existentes; se
  /// usa para inicializar instalaciones antiguas que aún no tienen el contador.
  Future<int> next({required String prefix, required int minimum});
}
