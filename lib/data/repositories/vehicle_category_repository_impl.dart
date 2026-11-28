import '../../domain/entities/vehicle_category.dart';
import '../../domain/repositories/vehicle_category_repository.dart';
import '../local/vehicle_category_dao.dart';
import '../mappers/entity_mappers.dart';

/// Implementación SQLite del catálogo de categorías de vehículo.
class VehicleCategoryRepositoryImpl implements VehicleCategoryRepository {
  VehicleCategoryRepositoryImpl(this._dao);

  final VehicleCategoryDao _dao;

  @override
  Future<List<VehicleCategory>> getAll() async {
    final rows = await _dao.getAll();
    return rows.map(VehicleCategoryMapper.fromMap).toList();
  }

  @override
  Future<int> add(VehicleCategory category) {
    return _dao.insert(VehicleCategoryMapper.toMap(category));
  }

  @override
  Future<void> update(VehicleCategory category) async {
    final id = category.id;
    if (id == null) {
      throw ArgumentError('La categoría debe tener id para actualizarse');
    }
    await _dao.update(VehicleCategoryMapper.toMap(category), id);
  }

  @override
  Future<void> delete(int id) => _dao.delete(id);

  @override
  Future<List<int>> addAll(List<VehicleCategory> categories) {
    return _dao.insertBatch(
      categories.map(VehicleCategoryMapper.toMap).toList(),
    );
  }
}
