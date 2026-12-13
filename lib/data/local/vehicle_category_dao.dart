import '../local/app_database.dart';

/// Acceso a la tabla `vehicle_categories`.
class VehicleCategoryDao {
  VehicleCategoryDao(this._database);

  final AppDatabase _database;

  Future<List<Map<String, Object?>>> getAll() async {
    final db = await _database.database;
    return db.query(
      'vehicle_categories',
      orderBy: 'sort_order ASC, name ASC',
    );
  }

  Future<int> insert(Map<String, Object?> map) async {
    final db = await _database.database;
    return db.insert('vehicle_categories', map);
  }

  Future<int> update(Map<String, Object?> map, int id) async {
    final db = await _database.database;
    return db.update(
      'vehicle_categories',
      map,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      // Sin claves foráneas activas, se limpian las referencias manualmente
      // para no dejar precios huérfanos ni órdenes apuntando a una categoría
      // inexistente.
      await txn.delete(
        'service_prices',
        where: 'category_id = ?',
        whereArgs: [id],
      );
      await txn.update(
        'wash_orders',
        {'category_id': null},
        where: 'category_id = ?',
        whereArgs: [id],
      );
      return txn.delete(
        'vehicle_categories',
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<List<int>> insertBatch(List<Map<String, Object?>> maps) async {
    if (maps.isEmpty) return const [];
    final db = await _database.database;
    final batch = db.batch();
    for (final map in maps) {
      batch.insert('vehicle_categories', map);
    }
    final results = await batch.commit();
    return results.map((id) => id as int).toList();
  }
}
