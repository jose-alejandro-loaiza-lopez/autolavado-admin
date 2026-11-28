import '../entities/service.dart';
import '../entities/service_price.dart';

/// Persistencia del catálogo de servicios y su matriz de precios.
abstract interface class ServiceRepository {
  Future<List<Service>> getAll();

  Future<int> add(Service service);

  Future<void> update(Service service);

  Future<void> delete(int id);

  Future<List<int>> addAll(List<Service> services);

  /// Precios específicos por categoría. Las combinaciones ausentes usan el
  /// precio base del servicio.
  Future<List<ServicePrice>> getPrices();

  Future<void> setPrice(ServicePrice price);

  Future<void> deletePrice({
    required int serviceId,
    required int categoryId,
  });
}
