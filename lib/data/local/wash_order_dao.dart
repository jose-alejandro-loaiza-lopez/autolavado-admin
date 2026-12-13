import '../local/app_database.dart';

/// Acceso a las tablas `wash_orders` y `wash_order_items`.
class WashOrderDao {
  WashOrderDao(this._database);

  final AppDatabase _database;

  Future<List<Map<String, Object?>>> getOpen() async {
    final db = await _database.database;
    return db.query(
      'wash_orders',
      where: "status IN ('pending', 'in_progress')",
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, Object?>>> getAll() async {
    final db = await _database.database;
    return db.query('wash_orders', orderBy: 'created_at DESC');
  }

  Future<List<Map<String, Object?>>> getCompletedInRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _database.database;
    return db.query(
      'wash_orders',
      where:
          "status = 'completed' AND completed_at >= ? "
          'AND completed_at <= ?',
      whereArgs: _rangeArgs(start, end),
      orderBy: 'completed_at DESC',
    );
  }

  /// Órdenes cerradas (completadas o canceladas) dentro de un rango.
  Future<List<Map<String, Object?>>> getHistoryInRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _database.database;
    return db.query(
      'wash_orders',
      where:
          "status IN ('completed', 'canceled') AND completed_at >= ? "
          'AND completed_at <= ?',
      whereArgs: _rangeArgs(start, end),
      orderBy: 'completed_at DESC',
    );
  }

  Future<Map<String, Object?>?> getById(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'wash_orders',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Ítems de varias órdenes en una sola consulta.
  Future<List<Map<String, Object?>>> getItemsForOrders(
    List<int> orderIds,
  ) async {
    if (orderIds.isEmpty) return const [];
    final db = await _database.database;

    // SQLite tiene un límite de variables por consulta (999 en versiones
    // antiguas). Se consulta por lotes para que el historial grande no rompa
    // la exportación ni la creación de órdenes.
    const batchSize = 900;
    final rows = <Map<String, Object?>>[];
    for (var start = 0; start < orderIds.length; start += batchSize) {
      final end = (start + batchSize < orderIds.length)
          ? start + batchSize
          : orderIds.length;
      final batch = orderIds.sublist(start, end);
      final placeholders = List.filled(batch.length, '?').join(',');
      rows.addAll(
        await db.rawQuery(
          'SELECT * FROM wash_order_items WHERE order_id IN ($placeholders) '
          'ORDER BY id ASC',
          batch,
        ),
      );
    }

    rows.sort((a, b) {
      final idA = a['id'] as int? ?? 0;
      final idB = b['id'] as int? ?? 0;
      return idA.compareTo(idB);
    });
    return rows;
  }

  Future<List<Map<String, Object?>>> getItems(int orderId) async {
    final db = await _database.database;
    return db.query(
      'wash_order_items',
      where: 'order_id = ?',
      whereArgs: [orderId],
      orderBy: 'id ASC',
    );
  }

  /// Inserta la orden y sus ítems en una sola transacción.
  Future<int> insert(
    Map<String, Object?> orderMap,
    List<Map<String, Object?>> itemMaps,
  ) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      final orderId = await txn.insert('wash_orders', orderMap);
      for (final item in itemMaps) {
        await txn.insert('wash_order_items', {...item, 'order_id': orderId});
      }
      return orderId;
    });
  }

  /// Actualiza la orden y reemplaza sus ítems en una sola transacción.
  Future<void> update(
    Map<String, Object?> orderMap,
    int id,
    List<Map<String, Object?>> itemMaps,
  ) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.update(
        'wash_orders',
        orderMap,
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'wash_order_items',
        where: 'order_id = ?',
        whereArgs: [id],
      );
      for (final item in itemMaps) {
        await txn.insert('wash_order_items', {...item, 'order_id': id});
      }
    });
  }

  Future<void> delete(int id) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete(
        'wash_order_items',
        where: 'order_id = ?',
        whereArgs: [id],
      );
      await txn.delete('wash_orders', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> clearAll() async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM wash_order_items');
      await txn.rawDelete('DELETE FROM wash_orders');
    });
  }

  Future<Map<String, Object?>> getSummary(DateTime start, DateTime end) async {
    final db = await _database.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count, '
      'COALESCE(SUM(subtotal), 0) AS subtotal, '
      'COALESCE(SUM(tax), 0) AS tax, '
      'COALESCE(SUM(total), 0) AS total '
      "FROM wash_orders WHERE status = 'completed' "
      'AND completed_at >= ? AND completed_at <= ?',
      [start.toUtc().toIso8601String(), end.toUtc().toIso8601String()],
    );
    return result.first;
  }

  Future<List<Map<String, Object?>>> getIncomeByService(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _database.database;
    return db.rawQuery(
      'SELECT i.service_name AS name, '
      'COALESCE(SUM(i.quantity), 0) AS count, '
      'COALESCE(SUM(i.unit_price * i.quantity), 0) AS total '
      'FROM wash_order_items i '
      'JOIN wash_orders o ON i.order_id = o.id '
      "WHERE o.status = 'completed' "
      'AND o.completed_at >= ? AND o.completed_at <= ? '
      'GROUP BY i.service_name ORDER BY total DESC',
      [start.toUtc().toIso8601String(), end.toUtc().toIso8601String()],
    );
  }

  Future<List<Map<String, Object?>>> getIncomeByCategory(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _database.database;
    return db.rawQuery(
      "SELECT COALESCE(c.name, 'Sin categoría') AS name, "
      'COUNT(o.id) AS count, '
      'COALESCE(SUM(o.total), 0) AS total '
      'FROM wash_orders o '
      'LEFT JOIN vehicle_categories c ON o.category_id = c.id '
      "WHERE o.status = 'completed' "
      'AND o.completed_at >= ? AND o.completed_at <= ? '
      'GROUP BY c.name ORDER BY total DESC',
      [start.toUtc().toIso8601String(), end.toUtc().toIso8601String()],
    );
  }

  Future<List<Map<String, Object?>>> getIncomeByPaymentMethod(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _database.database;
    return db.rawQuery(
      'SELECT payment_method AS name, COUNT(id) AS count, '
      'COALESCE(SUM(total), 0) AS total '
      "FROM wash_orders WHERE status = 'completed' "
      'AND completed_at >= ? AND completed_at <= ? '
      'GROUP BY payment_method ORDER BY total DESC',
      [start.toUtc().toIso8601String(), end.toUtc().toIso8601String()],
    );
  }

  List<String> _rangeArgs(DateTime start, DateTime end) => [
    start.toUtc().toIso8601String(),
    end.toUtc().toIso8601String(),
  ];
}
