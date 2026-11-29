import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/service_price.dart';
import 'package:autolavado_admin/domain/repositories/service_repository.dart';

class FakeServiceRepository implements ServiceRepository {
  FakeServiceRepository({List<Service> services = const []})
      : _services = [...services];

  final List<Service> _services;
  final List<ServicePrice> prices = [];
  int _nextId = 100;

  List<Service> get services => List.unmodifiable(_services);

  @override
  Future<List<Service>> getAll() async => [..._services];

  @override
  Future<int> add(Service service) async {
    final id = _nextId++;
    _services.add(service.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(Service service) async {
    final index = _services.indexWhere((item) => item.id == service.id);
    if (index >= 0) _services[index] = service;
  }

  @override
  Future<void> delete(int id) async {
    _services.removeWhere((item) => item.id == id);
    prices.removeWhere((price) => price.serviceId == id);
  }

  @override
  Future<List<int>> addAll(List<Service> services) async {
    final ids = <int>[];
    for (final service in services) {
      ids.add(await add(service));
    }
    return ids;
  }

  @override
  Future<List<ServicePrice>> getPrices() async => [...prices];

  @override
  Future<void> setPrice(ServicePrice price) async {
    prices.removeWhere(
      (item) =>
          item.serviceId == price.serviceId &&
          item.categoryId == price.categoryId,
    );
    prices.add(price);
  }

  @override
  Future<void> deletePrice({
    required int serviceId,
    required int categoryId,
  }) async {
    prices.removeWhere(
      (item) => item.serviceId == serviceId && item.categoryId == categoryId,
    );
  }
}
