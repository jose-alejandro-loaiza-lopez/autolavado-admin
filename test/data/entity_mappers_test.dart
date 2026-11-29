import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/data/mappers/entity_mappers.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/service_price.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';

void main() {
  test('mapea una categoría de vehículo de ida y vuelta', () {
    const category = VehicleCategory(
      id: 3,
      name: 'Camioneta',
      isActive: false,
      sortOrder: 2,
    );

    final map = VehicleCategoryMapper.toMap(category);
    final restored = VehicleCategoryMapper.fromMap(map);

    expect(map['is_active'], 0);
    expect(restored, category);
  });

  test('mapea un servicio completo', () {
    const service = Service(
      id: 5,
      name: 'Lavado completo',
      description: 'Exterior y aspirado',
      basePrice: 15000,
      durationMinutes: 60,
      sortOrder: 1,
      colorValue: 0xFF00AA00,
    );

    final map = ServiceMapper.toMap(service);
    final restored = ServiceMapper.fromMap(map);

    expect(restored, service);
    expect(map['base_price'], 15000);
    expect(map['color_value'], 0xFF00AA00);
  });

  test('mapea un precio por categoría', () {
    const price = ServicePrice(
      id: 7,
      serviceId: 5,
      categoryId: 3,
      price: 18000,
    );

    final map = ServicePriceMapper.toMap(price);
    final restored = ServicePriceMapper.fromMap(map);

    expect(restored, price);
    expect(map['service_id'], 5);
    expect(map['category_id'], 3);
  });
}
