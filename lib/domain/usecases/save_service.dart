import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../entities/service.dart';
import '../repositories/service_repository.dart';

/// Crea o actualiza un servicio validando nombre, precio y duración.
class SaveService {
  SaveService({required ServiceRepository repository})
      : _repository = repository;

  final ServiceRepository _repository;

  Future<Result<Service>> call(Service service) async {
    final normalized = service.normalized();

    if (normalized.name.isEmpty) {
      return const Failure(ValidationException('Ingrese el nombre'));
    }
    if (normalized.basePrice < 0) {
      return const Failure(ValidationException('Ingrese un precio válido'));
    }
    if (normalized.durationMinutes < 0) {
      return const Failure(
        ValidationException('La duración no puede ser negativa'),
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
        StorageException('No se pudo guardar el servicio'),
      );
    }
  }
}
