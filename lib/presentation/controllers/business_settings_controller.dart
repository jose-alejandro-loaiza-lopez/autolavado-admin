import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/usecases/get_business_settings.dart';
import '../../domain/usecases/save_business_settings.dart';
import 'base_controller.dart';

/// Estado editable de la configuración del negocio.
class BusinessSettingsController extends BaseController {
  BusinessSettingsController({
    required GetBusinessSettings getBusinessSettings,
    required SaveBusinessSettings saveBusinessSettings,
  })  : _getBusinessSettings = getBusinessSettings,
        _saveBusinessSettings = saveBusinessSettings;

  final GetBusinessSettings _getBusinessSettings;
  final SaveBusinessSettings _saveBusinessSettings;

  BusinessSettings _settings = const BusinessSettings();
  bool _isSaving = false;

  BusinessSettings get settings => _settings;

  bool get isSaving => _isSaving;

  Future<void> load() async {
    beginLoad();
    try {
      _settings = await _getBusinessSettings();
      finishLoad();
    } catch (_) {
      failLoad('No se pudo cargar la configuración del negocio');
    }
  }

  Future<Result<void>> save(BusinessSettings settings) async {
    if (_isSaving) {
      return const Failure(
        StorageException('Hay otra operación en curso'),
      );
    }

    _isSaving = true;
    notify();

    final result = await _saveBusinessSettings(settings);
    if (result.isSuccess) {
      _settings = settings.normalized();
    }

    _isSaving = false;
    notify();
    return result;
  }
}
