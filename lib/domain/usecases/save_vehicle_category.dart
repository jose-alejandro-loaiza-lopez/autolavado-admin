import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../entities/vehicle_category.dart';
import '../repositories/vehicle_category_repository.dart';

/// Crea o actualiza una categoría de vehículo validando sus datos.
class SaveVehicleCategory {
  SaveVehicleCategory({
    required VehicleCategoryRepository repository,
  }) : _repository = repository;

  final VehicleCategoryRepository _repository;

  Future<Result<VehicleCategory>> call(VehicleCategory category) async {
    final normalized = category.normalized();
    if (normalized.name.isEmpty) {
      return const Failure(
        ValidationException('Ingrese el nombre de la categoría'),
      );
    }

    try {
      if (normalized.id == null) {
        final id = await _repository.add(normalized);
        return Success(normalized.copyWith(id: id));
      }
      await _repository.update(normalized);
      return Success(normalized);
    } on AppException catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo guardar la categoría'),
      );
    }
  }
}
