import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Punto único de apertura y migración de la base SQLite local.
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
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createCatalogTables(db);
    await _createOrderTables(db);
    await _seedDefaultCatalog(db);
  }

  /// Migraciones incrementales del esquema local.
  ///
  /// La versión 2 agrega el celular y la cédula del cliente a las órdenes y
  /// completa el catálogo con los datos por defecto que aún no existan.
  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE wash_orders ADD COLUMN customer_phone "
        "TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        "ALTER TABLE wash_orders ADD COLUMN customer_id "
        "TEXT NOT NULL DEFAULT ''",
      );
      await _seedMissingDefaults(db);
    }
  }

  /// Agrega las categorías y servicios iniciales que falten por nombre.
  ///
  /// Se usa al actualizar una instalación existente para que el usuario reciba
  /// los datos nuevos sin duplicar ni borrar los que ya tenía.
  Future<void> _seedMissingDefaults(Database db) async {
    final categoryBatch = db.batch();
    for (var index = 0;
        index < AppConstants.defaultVehicleCategories.length;
        index++) {
      final name = AppConstants.defaultVehicleCategories[index];
      categoryBatch.rawInsert(
        'INSERT INTO vehicle_categories (name, is_active, sort_order) '
        'SELECT ?, 1, ? WHERE NOT EXISTS '
        '(SELECT 1 FROM vehicle_categories WHERE name = ?)',
        [name, index, name],
      );
    }
    await categoryBatch.commit(noResult: true);

    final serviceBatch = db.batch();
    for (var index = 0; index < AppConstants.defaultServices.length; index++) {
      final service = AppConstants.defaultServices[index];
      serviceBatch.rawInsert(
        'INSERT INTO services '
        '(name, description, base_price, duration_minutes, is_active, '
        'sort_order) '
        'SELECT ?, ?, ?, ?, 1, ? WHERE NOT EXISTS '
        '(SELECT 1 FROM services WHERE name = ?)',
        [
          service.name,
          service.description,
          service.basePrice,
          service.durationMinutes,
          index,
          service.name,
        ],
      );
    }
    await serviceBatch.commit(noResult: true);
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
        FOREIGN KEY (service_id) REFERENCES services(id),
        FOREIGN KEY (category_id) REFERENCES vehicle_categories(id)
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
        FOREIGN KEY (order_id) REFERENCES wash_orders(id)
      )
    ''');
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
