import '../../domain/entities/service.dart';
import '../../domain/entities/service_price.dart';
import '../../domain/entities/vehicle_category.dart';

/// Traducción entre entidades de dominio y filas de SQLite.
///
/// Mantiene a las entidades libres de detalles de persistencia.
class VehicleCategoryMapper {
  const VehicleCategoryMapper._();

  static VehicleCategory fromMap(Map<String, Object?> map) {
    return VehicleCategory(
      id: map['id'] as int?,
      name: map['name'] as String,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      sortOrder: (map['sort_order'] as int? ?? 0),
    );
  }

  static Map<String, Object?> toMap(VehicleCategory category) {
    return {
      'id': category.id,
      'name': category.name,
      'is_active': category.isActive ? 1 : 0,
      'sort_order': category.sortOrder,
    };
  }
}

class ServiceMapper {
  const ServiceMapper._();

  static Service fromMap(Map<String, Object?> map) {
    return Service(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      basePrice: (map['base_price'] as num).toDouble(),
      durationMinutes: (map['duration_minutes'] as int? ?? 30),
      isActive: (map['is_active'] as int? ?? 1) == 1,
      sortOrder: (map['sort_order'] as int? ?? 0),
      colorValue: map['color_value'] as int?,
    );
  }

  static Map<String, Object?> toMap(Service service) {
    return {
      'id': service.id,
      'name': service.name,
      'description': service.description,
      'base_price': service.basePrice,
      'duration_minutes': service.durationMinutes,
      'is_active': service.isActive ? 1 : 0,
      'sort_order': service.sortOrder,
      'color_value': service.colorValue,
    };
  }
}

class ServicePriceMapper {
  const ServicePriceMapper._();

  static ServicePrice fromMap(Map<String, Object?> map) {
    return ServicePrice(
      id: map['id'] as int?,
      serviceId: map['service_id'] as int,
      categoryId: map['category_id'] as int,
      price: (map['price'] as num).toDouble(),
    );
  }

  static Map<String, Object?> toMap(ServicePrice price) {
    return {
      'id': price.id,
      'service_id': price.serviceId,
      'category_id': price.categoryId,
      'price': price.price,
    };
  }
}
