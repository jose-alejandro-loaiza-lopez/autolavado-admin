import '../entities/business_settings.dart';

/// Persistencia de la configuración del negocio.
abstract interface class BusinessSettingsRepository {
  Future<BusinessSettings> get();

  Future<void> save(BusinessSettings settings);
}
