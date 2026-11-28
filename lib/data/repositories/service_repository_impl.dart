import '../../domain/entities/service.dart';
import '../../domain/entities/service_price.dart';
import '../../domain/repositories/service_repository.dart';
import '../local/service_dao.dart';
import '../mappers/entity_mappers.dart';

/// Implementación SQLite del catálogo de servicios.
class ServiceRepositoryImpl implements ServiceRepository {
  ServiceRepositoryImpl(this._dao);

  final ServiceDao _dao;

  @override
  Future<List<Service>> getAll() async {
    final rows = await _dao.getAll();
    return rows.map(ServiceMapper.fromMap).toList();
  }

  @override
  Future<int> add(Service service) {
    return _dao.insert(ServiceMapper.toMap(service));
  }

  @override
  Future<void> update(Service service) async {
    final id = service.id;
    if (id == null) {
      throw ArgumentError('El servicio debe tener id para actualizarse');
    }
    await _dao.update(ServiceMapper.toMap(service), id);
  }

  @override
  Future<void> delete(int id) => _dao.delete(id);

  @override
  Future<List<int>> addAll(List<Service> services) {
    return _dao.insertBatch(services.map(ServiceMapper.toMap).toList());
  }

  @override
  Future<List<ServicePrice>> getPrices() async {
    final rows = await _dao.getPrices();
    return rows.map(ServicePriceMapper.fromMap).toList();
  }

  @override
  Future<void> setPrice(ServicePrice price) {
    return _dao.upsertPrice(ServicePriceMapper.toMap(price));
  }

  @override
  Future<void> deletePrice({
    required int serviceId,
    required int categoryId,
  }) {
    return _dao.deletePrice(serviceId: serviceId, categoryId: categoryId);
  }
}
