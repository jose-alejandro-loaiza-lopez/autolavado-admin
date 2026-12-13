import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Punto único de apertura y reconstrucción de la base SQLite local.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = '$dbPath/${AppConstants.dbName}';

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      // v2 cambia el esquema y se reconstruye desde cero: no hay datos de
      // producción que migrar todavía.
      onUpgrade: _recreate,
      onDowngrade: _recreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createCatalogTables(db);
    await _createOrderTables(db);
    await _createMetadataTables(db);
    await _createIndexes(db);
    await _seedDefaultCatalog(db);
  }

  Future<void> _recreate(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await _dropAll(db);
    await _onCreate(db, newVersion);
  }

  Future<void> _dropAll(Database db) async {
    await db.execute('DROP TABLE IF EXISTS wash_order_items');
    await db.execute('DROP TABLE IF EXISTS wash_orders');
    await db.execute('DROP TABLE IF EXISTS service_prices');
    await db.execute('DROP TABLE IF EXISTS services');
    await db.execute('DROP TABLE IF EXISTS vehicle_categories');
    await db.execute('DROP TABLE IF EXISTS ticket_sequence');
  }

  Future<void> _createCatalogTables(Database db) async {
    await db.execute('''
      CREATE TABLE vehicle_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE services (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        base_price REAL NOT NULL,
        duration_minutes INTEGER NOT NULL DEFAULT 30,
        is_active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0,
        color_value INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE service_prices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        service_id INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        price REAL NOT NULL,
        UNIQUE (service_id, category_id),
        FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES vehicle_categories(id)
          ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createOrderTables(Database db) async {
    await db.execute('''
      CREATE TABLE wash_orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ticket_number TEXT NOT NULL,
        customer_name TEXT NOT NULL DEFAULT '',
        customer_phone TEXT NOT NULL DEFAULT '',
        customer_id TEXT NOT NULL DEFAULT '',
        plate TEXT NOT NULL DEFAULT '',
        category_id INTEGER,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        started_at TEXT,
        completed_at TEXT,
        subtotal REAL NOT NULL DEFAULT 0,
        discount REAL NOT NULL DEFAULT 0,
        tax REAL NOT NULL DEFAULT 0,
        total REAL NOT NULL DEFAULT 0,
        payment_method TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (category_id) REFERENCES vehicle_categories(id)
          ON DELETE SET NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE wash_order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        service_id INTEGER,
        service_name TEXT NOT NULL,
        unit_price REAL NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (order_id) REFERENCES wash_orders(id) ON DELETE CASCADE,
        FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE SET NULL
      )
    ''');
  }

  Future<void> _createMetadataTables(Database db) async {
    await db.execute('''
      CREATE TABLE ticket_sequence (
        prefix TEXT PRIMARY KEY,
        next_value INTEGER NOT NULL DEFAULT 1 CHECK (next_value > 0)
      )
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX idx_orders_status_completed '
      'ON wash_orders(status, completed_at)',
    );
    await db.execute(
      'CREATE INDEX idx_orders_created ON wash_orders(created_at)',
    );
    await db.execute(
      'CREATE INDEX idx_items_order ON wash_order_items(order_id)',
    );
    // No se usa UNIQUE: un respaldo histórico puede contener el mismo ticket en
    // fechas distintas. La no reutilización la garantiza `ticket_sequence`.
    await db.execute(
      'CREATE INDEX idx_orders_ticket ON wash_orders(ticket_number)',
    );
  }

  Future<void> _seedDefaultCatalog(Database db) async {
    final categoryBatch = db.batch();
    for (var index = 0;
        index < AppConstants.defaultVehicleCategories.length;
        index++) {
      categoryBatch.insert('vehicle_categories', {
        'name': AppConstants.defaultVehicleCategories[index],
        'is_active': 1,
        'sort_order': index,
      });
    }
    await categoryBatch.commit(noResult: true);

    final serviceBatch = db.batch();
    for (var index = 0; index < AppConstants.defaultServices.length; index++) {
      final service = AppConstants.defaultServices[index];
      serviceBatch.insert('services', {
        'name': service.name,
        'description': service.description,
        'base_price': service.basePrice,
        'duration_minutes': service.durationMinutes,
        'is_active': 1,
        'sort_order': index,
      });
    }
    await serviceBatch.commit(noResult: true);
  }
}
