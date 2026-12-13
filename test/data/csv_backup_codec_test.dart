import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/data/backup/csv_backup_codec.dart';
import 'package:autolavado_admin/domain/entities/business_settings.dart';
import 'package:autolavado_admin/domain/entities/messaging_app.dart';
import 'package:autolavado_admin/domain/entities/order_status.dart';
import 'package:autolavado_admin/domain/entities/payment_method.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/service_price.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/domain/entities/wash_order.dart';
import 'package:autolavado_admin/domain/entities/wash_order_item.dart';
import 'package:autolavado_admin/domain/services/backup_codec.dart';

void main() {
  const codec = CsvBackupCodec();

  final createdAt = DateTime(2026, 6, 15, 8, 30);
  final completedAt = DateTime(2026, 6, 15, 10, 45);

  BackupPayload buildPayload() => BackupPayload(
        settings: const BusinessSettings(
          businessName: 'Lavado, "El Brillo"',
          address: 'Calle 1 #2-3',
          phone: '3001234567',
          currencySymbol: r'$',
          currencyLocale: 'es_CO',
          currencyDecimals: 0,
          currencySymbolOnLeft: false,
          taxRate: 19,
          ticketPrefix: 'LB',
          messagingApp: MessagingApp.telegram,
          defaultCountryCode: '+52',
          logoBase64: 'aGVsbG8=',
        ),
        categories: const [
          VehicleCategory(id: 1, name: 'Moto', sortOrder: 0),
          VehicleCategory(id: 2, name: 'Automóvil', sortOrder: 1),
        ],
        services: const [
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
        ],
        prices: const [
          ServicePrice(serviceId: 1, categoryId: 2, price: 9000),
        ],
        orders: [
          WashOrder(
            ticketNumber: 'LB-0001',
            customerName: 'Ana, "La Jefa"',
            customerPhone: '+573001234567',
            customerId: '1020304050',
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
              ),
            ],
          ),
        ],
      );

  test('codifica y decodifica un respaldo completo', () {
    final csv = codec.encode(buildPayload());
    final payload = codec.decode(csv);

    expect(payload.settings?.businessName, 'Lavado, "El Brillo"');
    expect(payload.settings?.taxRate, 19);
    expect(payload.settings?.currencySymbolOnLeft, isFalse);
    expect(payload.settings?.messagingApp, MessagingApp.telegram);
    expect(payload.settings?.defaultCountryCode, '+52');
    expect(payload.settings?.logoBase64, 'aGVsbG8=');

    expect(payload.categories, hasLength(2));
    expect(payload.categories.last.name, 'Automóvil');

    expect(payload.services, hasLength(2));
    expect(payload.services.last.colorValue, 0xFF00AA00);

    expect(payload.prices.single.price, 9000);

    expect(payload.orders, hasLength(1));
    final order = payload.orders.single;
    expect(order.ticketNumber, 'LB-0001');
    expect(order.customerName, 'Ana, "La Jefa"');
    expect(order.customerPhone, '+573001234567');
    expect(order.customerId, '1020304050');
    expect(order.status, OrderStatus.completed);
    expect(order.paymentMethod, PaymentMethod.cash);
    expect(order.completedAt, completedAt);
    expect(order.items, hasLength(2));
    expect(order.items.first.serviceName, 'Lavado básico');
  });

  test('ignora filas incompletas o inválidas', () {
    const csv = '__CATEGORIA__,id,name,is_active,sort_order\r\n'
        '__CATEGORIA__,1,Moto,1,0\r\n'
        '__CATEGORIA__,2,,1,1\r\n'
        '__ORDEN__,ticket_number,customer_name,plate,category_id,status,'
        'created_at,started_at,completed_at,subtotal,discount,tax,total,'
        'payment_method,notes\r\n'
        '__ORDEN__,AL-1,Ana,,,completed,2026-06-15T10:00:00.000,,,,1000,0,0,1000,cash,\r\n'
        '__ORDEN__,AL-2,,,fecha-invalida,,,,,1000,0,0,1000,cash,\r\n';

    final payload = codec.decode(csv);

    expect(payload.categories, hasLength(1));
    expect(payload.orders, hasLength(1));
    expect(payload.orders.single.ticketNumber, 'AL-1');
  });

  test('un CSV vacío produce un respaldo vacío', () {
    final payload = codec.decode('');

    expect(payload.isEmpty, isTrue);
  });

  test('no mezcla ítems de órdenes con el mismo ticket', () {
    final first = DateTime(2026, 6, 15, 8);
    final second = DateTime(2026, 6, 16, 8);
    final csv = codec.encode(
      BackupPayload(
        orders: [
          WashOrder(
            ticketNumber: 'LB-0001',
            customerName: 'Ana',
            createdAt: first,
            status: OrderStatus.completed,
            completedAt: first,
            items: const [
              WashOrderItem(serviceName: 'Lavado básico', unitPrice: 8000),
            ],
          ),
          WashOrder(
            ticketNumber: 'LB-0001',
            customerName: 'Luis',
            createdAt: second,
            status: OrderStatus.completed,
            completedAt: second,
            items: const [
              WashOrderItem(serviceName: 'Lavado completo', unitPrice: 15000),
            ],
          ),
        ],
      ),
    );

    final payload = codec.decode(csv);

    expect(payload.orders, hasLength(2));
    final restored = {
      for (final order in payload.orders) order.customerName: order.items.single,
    };
    expect(restored['Ana']?.serviceName, 'Lavado básico');
    expect(restored['Luis']?.serviceName, 'Lavado completo');
  });
}
