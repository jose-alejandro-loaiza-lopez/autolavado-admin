import '../entities/service.dart';
import '../repositories/service_repository.dart';

/// Devuelve el catálogo de servicios.
class GetServices {
  GetServices({required ServiceRepository repository})
      : _repository = repository;

  final ServiceRepository _repository;

  Future<List<Service>> call() => _repository.getAll();
}
