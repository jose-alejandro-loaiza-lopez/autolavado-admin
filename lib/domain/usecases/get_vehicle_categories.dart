import '../entities/vehicle_category.dart';
import '../repositories/vehicle_category_repository.dart';

/// Devuelve el catálogo de categorías de vehículo.
class GetVehicleCategories {
  GetVehicleCategories({
    required VehicleCategoryRepository repository,
  }) : _repository = repository;

  final VehicleCategoryRepository _repository;

  Future<List<VehicleCategory>> call() => _repository.getAll();
}
