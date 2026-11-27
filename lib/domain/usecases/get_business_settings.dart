import '../entities/business_settings.dart';
import '../repositories/business_settings_repository.dart';

/// Obtiene la configuración actual del negocio.
class GetBusinessSettings {
  GetBusinessSettings({required BusinessSettingsRepository repository})
      : _repository = repository;

  final BusinessSettingsRepository _repository;

  Future<BusinessSettings> call() => _repository.get();
}
