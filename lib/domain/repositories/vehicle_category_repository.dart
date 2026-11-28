import '../entities/vehicle_category.dart';

/// Persistencia de las categorías de vehículo.
abstract interface class VehicleCategoryRepository {
  Future<List<VehicleCategory>> getAll();

  Future<int> add(VehicleCategory category);

  Future<void> update(VehicleCategory category);

  Future<void> delete(int id);

  Future<List<int>> addAll(List<VehicleCategory> categories);
}
