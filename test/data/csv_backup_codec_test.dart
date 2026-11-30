import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/data/backup/csv_backup_codec.dart';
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
          taxRate: 19,
          ticketPrefix: 'LB',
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

    expect(payload.categories, hasLength(2));
    expect(payload.categories.last.name, 'Automóvil');

    expect(payload.services, hasLength(2));
    expect(payload.services.last.colorValue, 0xFF00AA00);

    expect(payload.prices.single.price, 9000);

    expect(payload.orders, hasLength(1));
    final order = payload.orders.single;
    expect(order.ticketNumber, 'LB-0001');
    expect(order.customerName, 'Ana, "La Jefa"');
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

  test('convierte los registros del respaldo antiguo de parqueadero', () {
    const csv = '__TIPO__,id,name,pricing_type,price,is_custom,is_default\r\n'
        '__TIPO__,1,Carro,per_hour,5000,0,1\r\n'
        '__REG__,vehicle_type_id,plate,person_name,cedula,check_in,check_out,'
        'total\r\n'
        '__REG__,1,abc123,Ana,999,2026-06-15T08:00:00.000,'
        '2026-06-15T09:00:00.000,5000\r\n';

    final payload = codec.decode(csv);

    expect(payload.orders, hasLength(1));
    final order = payload.orders.single;
    expect(order.ticketNumber, startsWith('LEG-'));
    expect(order.customerName, 'Ana');
    expect(order.plate, 'ABC123');
    expect(order.status, OrderStatus.completed);
    expect(order.completedAt, DateTime(2026, 6, 15, 9));
    expect(order.total, 5000);
  });

  test('un CSV vacío produce un respaldo vacío', () {
    final payload = codec.decode('');

    expect(payload.isEmpty, isTrue);
  });
}
