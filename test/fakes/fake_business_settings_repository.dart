import 'package:autolavado_admin/domain/entities/business_settings.dart';
import 'package:autolavado_admin/domain/repositories/business_settings_repository.dart';

class FakeBusinessSettingsRepository implements BusinessSettingsRepository {
  FakeBusinessSettingsRepository({
    this.settings = const BusinessSettings(),
  });

  BusinessSettings settings;
  int saveCalls = 0;

  @override
  Future<BusinessSettings> get() async => settings;

  @override
  Future<void> save(BusinessSettings newSettings) async {
    saveCalls++;
    settings = newSettings;
  }
}
