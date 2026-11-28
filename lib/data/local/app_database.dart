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
    await _createVehicleTypesTable(db);
    await _createParkingRecordsTable(db);
    await _createCatalogTables(db);
    await _createOrderTables(db);
    await _seedDefaultVehicleTypes(db);
    await _seedDefaultCatalog(db);
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE parking_records RENAME TO parking_records_old',
      );
      await _createParkingRecordsTable(db);
      await db.execute('''
        INSERT INTO parking_records (
          id, vehicle_type_id, plate, person_name, cedula,
          check_in, check_out, total_amount, is_active
        )
        SELECT
          id, vehicle_type_id, plate, person_name, cedula,
          check_in, check_out, total_amount, is_active
        FROM parking_records_old
      ''');
      await db.execute('DROP TABLE parking_records_old');
    }
    if (oldVersion < 3) {
      await _createCatalogTables(db);
      await _seedDefaultCatalog(db);
    }
    if (oldVersion < 4) {
      await _createOrderTables(db);
    }
  }

  Future<void> _createVehicleTypesTable(Database db) async {
    await db.execute('''
      CREATE TABLE vehicle_types (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        pricing_type TEXT NOT NULL,
        price REAL NOT NULL,
        is_custom INTEGER NOT NULL DEFAULT 0,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _createParkingRecordsTable(Database db) async {
    await db.execute('''
      CREATE TABLE parking_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_type_id INTEGER NOT NULL,
        plate TEXT,
        person_name TEXT NOT NULL,
        cedula TEXT,
        check_in TEXT NOT NULL,
        check_out TEXT,
        total_amount REAL,
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (vehicle_type_id) REFERENCES vehicle_types(id)
      )
    ''');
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

  Future<void> _seedDefaultVehicleTypes(Database db) async {
    final batch = db.batch();
    for (final type in AppConstants.defaultVehicleTypes) {
      batch.insert('vehicle_types', {
        'name': type.name,
        'pricing_type': type.pricingType,
        'price': type.price,
        'is_custom': 0,
        'is_default': 1,
      });
    }
    await batch.commit(noResult: true);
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
