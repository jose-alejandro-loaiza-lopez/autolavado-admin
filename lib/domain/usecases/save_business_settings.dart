import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../entities/business_settings.dart';
import '../repositories/business_settings_repository.dart';

/// Valida y guarda la configuración del negocio.
class SaveBusinessSettings {
  SaveBusinessSettings({required BusinessSettingsRepository repository})
      : _repository = repository;

  final BusinessSettingsRepository _repository;

  Future<Result<void>> call(BusinessSettings settings) async {
    final normalized = settings.normalized();

    if (normalized.businessName.isEmpty) {
      return const Failure(
        ValidationException('Ingrese el nombre del negocio'),
      );
    }
    if (normalized.currencySymbol.isEmpty) {
      return const Failure(
        ValidationException('Ingrese el símbolo de la moneda'),
      );
    }
    if (normalized.currencyLocale.isEmpty) {
      return const Failure(
        ValidationException('Ingrese el formato regional de la moneda'),
      );
    }
    if (normalized.currencyDecimals < 0 ||
        normalized.currencyDecimals > 2) {
      return const Failure(
        ValidationException('Los decimales deben estar entre 0 y 2'),
      );
    }
    if (normalized.taxRate < 0 || normalized.taxRate > 100) {
      return const Failure(
        ValidationException('El impuesto debe estar entre 0 y 100'),
      );
    }
    if (normalized.ticketPrefix.isEmpty) {
      return const Failure(
        ValidationException('Ingrese el prefijo de factura'),
      );
    }
    if (normalized.ticketPrefix.length > 6) {
      return const Failure(
        ValidationException('El prefijo no puede superar 6 caracteres'),
      );
    }

    try {
      await _repository.save(normalized);
      return const Success(null);
    } on AppException catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo guardar la configuración'),
      );
    }
  }
}
