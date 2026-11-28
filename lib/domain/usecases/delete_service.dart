import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../repositories/service_repository.dart';

/// Elimina un servicio del catálogo junto con sus precios por categoría.
class DeleteService {
  DeleteService({required ServiceRepository repository})
      : _repository = repository;

  final ServiceRepository _repository;

  Future<Result<void>> call(int id) async {
    try {
      await _repository.delete(id);
      return const Success(null);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo eliminar el servicio'),
      );
    }
  }
}
