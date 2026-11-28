import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../repositories/vehicle_category_repository.dart';

/// Elimina una categoría de vehículo del catálogo.
class DeleteVehicleCategory {
  DeleteVehicleCategory({
    required VehicleCategoryRepository repository,
  }) : _repository = repository;

  final VehicleCategoryRepository _repository;

  Future<Result<void>> call(int id) async {
    try {
      await _repository.delete(id);
      return const Success(null);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo eliminar la categoría'),
      );
    }
  }
}
