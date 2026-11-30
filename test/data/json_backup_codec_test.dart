import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/core/error/app_exception.dart';
import 'package:autolavado_admin/data/backup/csv_backup_codec.dart';
import 'package:autolavado_admin/data/backup/json_backup_codec.dart';
import 'package:autolavado_admin/domain/entities/business_settings.dart';
import 'package:autolavado_admin/domain/entities/order_status.dart';
import 'package:autolavado_admin/domain/entities/payment_method.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/service_price.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/entities/wash_order_item.dart';
import 'package:autolavado_admin/domain/services/backup_codec.dart';

void main() {
  const codec = JsonBackupCodec();

  final createdAt = DateTime(2026, 6, 15, 8, 30);
  final completedAt = DateTime(2026, 6, 15, 10, 45);

  const settings = BusinessSettings(
    businessName: 'Lavado El Brillo',
    address: 'Calle 1 #2-3',
    phone: '3001234567',
    currencySymbol: r'$',
    currencyLocale: 'es_CO',
    currencyDecimals: 0,
    taxRate: 19,
    ticketPrefix: 'LB',
  );

  const categories = [
    VehicleCategory(id: 1, name: 'Moto', sortOrder: 0),
    VehicleCategory(id: 2, name: 'Automóvil', sortOrder: 1),
  ];

  const services = [
    Service(
      id: 1,
      name: 'Lavado básico',
      description: 'Exterior y secado',
      basePrice: 8000,
      durationMinutes: 30,
    ),
    Service(
      id: 2,
      name: 'Lavado completo',
      description: 'Exterior, aspirado y brillo',
      basePrice: 15000,
      durationMinutes: 60,
      colorValue: 0xFF00AA00,
    ),
  ];

  const prices = [
    ServicePrice(serviceId: 1, categoryId: 2, price: 9000),
  ];

  final orders = [
    WashOrder(
      ticketNumber: 'LB-0001',
      customerName: 'Ana, "La Jefa"',
      plate: 'ABC123',
      categoryId: 2,
      status: OrderStatus.completed,
      createdAt: createdAt,
      startedAt: createdAt,
      completedAt: completedAt,
      subtotal: 23000,
      discount: 0,
      tax: 4370,
      total: 27370,
      paymentMethod: PaymentMethod.cash,
      notes: 'Cliente frecuente',
      items: const [
        WashOrderItem(
          serviceId: 1,
          serviceName: 'Lavado básico',
          unitPrice: 8000,
        ),
        WashOrderItem(
          serviceId: 2,
          serviceName: 'Lavado completo',
          unitPrice: 15000,
          quantity: 1,
        ),
      ],
    ),
    WashOrder(
      ticketNumber: 'LB-0002',
      customerName: 'Luis',
      plate: 'XYZ987',
      status: OrderStatus.pending,
      createdAt: createdAt,
      subtotal: 9000,
      total: 9000,
      items: const [
        WashOrderItem(
          serviceId: 1,
          serviceName: 'Lavado básico',
          unitPrice: 9000,
        ),
      ],
    ),
  ];

  BackupPayload buildPayload() => BackupPayload(
        settings: settings,
        categories: categories,
        services: services,
        prices: prices,
        orders: orders,
      );

  test('codifica y decodifica un respaldo completo', () {
    final json = codec.encode(buildPayload());
    final payload = codec.decode(json);

    final root = jsonDecode(json) as Map<String, dynamic>;
    expect(root['format'], JsonBackupCodec.formatMarker);
    expect(root['schemaVersion'], JsonBackupCodec.schemaVersion);
    expect(root['exportedAt'], isA<String>());

    expect(payload.settings?.businessName, 'Lavado El Brillo');
    expect(payload.settings?.taxRate, 19);
    expect(payload.settings?.ticketPrefix, 'LB');

    expect(payload.categories, hasLength(2));
    expect(payload.categories.last.name, 'Automóvil');

    expect(payload.services, hasLength(2));
    expect(payload.services.last.colorValue, 0xFF00AA00);
    expect(payload.services.last.durationMinutes, 60);

    expect(payload.prices.single.price, 9000);

    expect(payload.orders, hasLength(2));
    final first = payload.orders.first;
    expect(first.ticketNumber, 'LB-0001');
    expect(first.customerName, 'Ana, "La Jefa"');
    expect(first.status, OrderStatus.completed);
    expect(first.paymentMethod, PaymentMethod.cash);
    expect(first.completedAt, completedAt);
    expect(first.items, hasLength(2));
    expect(first.items.first.serviceName, 'Lavado básico');
    // El id original no se conserva: la base asigna uno nuevo al importar.
    expect(first.id, isNull);

    final second = payload.orders.last;
    expect(second.status, OrderStatus.pending);
    expect(second.completedAt, isNull);
  });

  test('ignora filas inválidas y campos faltantes', () {
    const json = '''
{
  "categories": [
    { "id": 1, "name": "Moto" },
    { "id": 2, "name": "  " }
  ],
  "services": [
    { "id": 1, "name": "Lavado", "basePrice": 8000 },
    { "id": 2, "name": "Sin precio" }
  ],
  "orders": [
    {
      "ticketNumber": "AL-1",
      "createdAt": "2026-06-15T10:00:00.000",
      "items": [
        { "serviceName": "Lavado", "unitPrice": 8000, "quantity": 1 },
        { "serviceName": "  ", "unitPrice": 1000 }
      ]
    },
    { "ticketNumber": "  ", "createdAt": "2026-06-15" }
  ]
}
''';

    final payload = codec.decode(json);

    expect(payload.categories, hasLength(1));
    expect(payload.services, hasLength(1));
    expect(payload.orders, hasLength(1));
    expect(payload.orders.single.items, hasLength(1));
  });

  test('mantiene estados y pagos desconocidos', () {
    const json = '''
{
  "orders": [
    {
      "ticketNumber": "AL-1",
      "createdAt": "2026-06-15T10:00:00.000",
      "status": "estado_viejo",
      "paymentMethod": "pago_viejo"
    }
  ]
}
''';

    final payload = codec.decode(json);

    expect(payload.orders.single.status, OrderStatus.unknown);
    expect(payload.orders.single.paymentMethod, PaymentMethod.unknown);
  });

  test('acepta números y booleanos como texto', () {
    const json = '''
{
  "categories": [
    { "id": "7", "name": "Moto", "isActive": 1, "sortOrder": "3" }
  ],
  "services": [
    { "id": "7", "name": "Lavado", "basePrice": "100", "isActive": 1 }
  ]
}
''';

    final payload = codec.decode(json);

    expect(payload.categories.single.id, 7);
    expect(payload.categories.single.isActive, isTrue);
    expect(payload.categories.single.sortOrder, 3);
    expect(payload.services.single.basePrice, 100);
    expect(payload.services.single.isActive, isTrue);
  });

  test('convierte los registros del respaldo de parqueadero', () {
    const json = '''
{
  "format": "autolavado_admin_backup",
  "schemaVersion": 2,
  "vehicleTypes": [],
  "records": [
    {
      "vehicleTypeId": 1,
      "plate": "abc123",
      "personName": "Ana",
      "checkIn": "2026-06-15T08:00:00.000",
      "checkOut": "2026-06-15T09:00:00.000",
      "totalAmount": 5000,
      "isActive": false
    },
    {
      "vehicleTypeId": 1,
      "personName": "",
      "checkIn": "2026-06-15T08:00:00.000"
    }
  ]
}
''';

    final payload = codec.decode(json);

    expect(payload.orders, hasLength(1));
    final order = payload.orders.single;
    expect(order.ticketNumber, startsWith('LEG-'));
    expect(order.customerName, 'Ana');
    expect(order.plate, 'ABC123');
    expect(order.status, OrderStatus.completed);
    expect(order.total, 5000);
    expect(order.items.single.serviceName, 'Registro de parqueadero');
  });

  test('un objeto sin datos produce un respaldo vacío', () {
    final payload = codec.decode('{}');

    expect(payload.isEmpty, isTrue);
  });

  test('falla si el contenido no es un JSON válido', () {
    expect(
      () => codec.decode('{ "orders": [ '),
      throwsA(isA<BackupException>()),
    );
  });

  test('falla si la raíz no es un objeto', () {
    expect(
      () => codec.decode('[1, 2, 3]'),
      throwsA(isA<BackupException>()),
    );
  });

  group('BackupCodecRegistry', () {
    final registry = BackupCodecRegistry([
      const JsonBackupCodec(),
      const CsvBackupCodec(),
    ]);

    test('resuelve el codec por formato', () {
      expect(registry.forFormat(BackupFormat.json), isA<JsonBackupCodec>());
      expect(registry.forFormat(BackupFormat.csv), isA<CsvBackupCodec>());
    });

    test('detecta JSON, CSV y BOM', () {
      expect(registry.detect('{"orders": []}'), isA<JsonBackupCodec>());
      expect(registry.detect('  {"orders": []}'), isA<JsonBackupCodec>());
      expect(registry.detect('\uFEFF{"orders": []}'), isA<JsonBackupCodec>());
      expect(registry.detect('__ORDEN__,ticket'), isA<CsvBackupCodec>());
      expect(registry.detect('contenido,libre'), isA<CsvBackupCodec>());
    });
  });

  test('los formatos exponen extensión y etiqueta', () {
    expect(BackupFormat.json.extension, 'json');
    expect(BackupFormat.json.label, 'JSON');
    expect(BackupFormat.csv.extension, 'csv');
    expect(BackupFormat.csv.label, 'CSV');
  });
}
