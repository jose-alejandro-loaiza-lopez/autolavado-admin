import '../local/app_database.dart';

/// Acceso a las tablas `services` y `service_prices`.
class ServiceDao {
  ServiceDao(this._database);

  final AppDatabase _database;

  Future<List<Map<String, Object?>>> getAll() async {
    final db = await _database.database;
    return db.query('services', orderBy: 'sort_order ASC, name ASC');
  }

  Future<int> insert(Map<String, Object?> map) async {
    final db = await _database.database;
    return db.insert('services', map);
  }

  Future<int> update(Map<String, Object?> map, int id) async {
    final db = await _database.database;
    return db.update('services', map, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      await txn.delete(
        'service_prices',
        where: 'service_id = ?',
        whereArgs: [id],
      );
      return txn.delete('services', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<int>> insertBatch(List<Map<String, Object?>> maps) async {
    if (maps.isEmpty) return const [];
    final db = await _database.database;
    final batch = db.batch();
    for (final map in maps) {
      batch.insert('services', map);
    }
    final results = await batch.commit();
    return results.map((id) => id as int).toList();
  }

  Future<List<Map<String, Object?>>> getPrices() async {
    final db = await _database.database;
    return db.query('service_prices');
  }

  /// Inserta o reemplaza el precio de un servicio para una categoría.
  Future<void> upsertPrice(Map<String, Object?> map) async {
    final db = await _database.database;
    await db.rawInsert(
      'INSERT INTO service_prices (service_id, category_id, price) '
      'VALUES (?, ?, ?) '
      'ON CONFLICT(service_id, category_id) DO UPDATE SET price = excluded.price',
      [map['service_id'], map['category_id'], map['price']],
    );
  }

  Future<void> deletePrice({
    required int serviceId,
    required int categoryId,
  }) async {
    final db = await _database.database;
    await db.delete(
      'service_prices',
      where: 'service_id = ? AND category_id = ?',
      whereArgs: [serviceId, categoryId],
    );
  }
}
