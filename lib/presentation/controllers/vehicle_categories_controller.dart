import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../domain/entities/vehicle_category.dart';
import '../../domain/usecases/delete_vehicle_category.dart';
import '../../domain/usecases/get_vehicle_categories.dart';
import '../../domain/usecases/save_vehicle_category.dart';
import 'base_controller.dart';

/// Estado del catálogo de categorías de vehículo.
class VehicleCategoriesController extends BaseController {
  VehicleCategoriesController({
    required GetVehicleCategories getVehicleCategories,
    required SaveVehicleCategory saveVehicleCategory,
    required DeleteVehicleCategory deleteVehicleCategory,
  })  : _getVehicleCategories = getVehicleCategories,
        _saveVehicleCategory = saveVehicleCategory,
        _deleteVehicleCategory = deleteVehicleCategory;

  final GetVehicleCategories _getVehicleCategories;
  final SaveVehicleCategory _saveVehicleCategory;
  final DeleteVehicleCategory _deleteVehicleCategory;

  List<VehicleCategory> _categories = [];

  List<VehicleCategory> get categories => List.unmodifiable(_categories);

  Future<void> load() async {
    beginLoad();
    try {
      _categories = await _getVehicleCategories();
      finishLoad();
    } catch (_) {
      failLoad('No se pudieron cargar las categorías');
    }
  }

  Future<Result<VehicleCategory>> save(VehicleCategory category) async {
    final result = await _saveVehicleCategory(category);
    if (result case Success<VehicleCategory>(:final value)) {
      final index = _categories.indexWhere((item) => item.id == value.id);
      if (index >= 0) {
        _categories[index] = value;
      } else {
        _categories.add(value);
      }
      _sort();
      notify();
    }
    return result;
  }

  Future<Result<void>> delete(VehicleCategory category) async {
    final id = category.id;
    if (id == null) {
      return const Failure(
        ValidationException('La categoría no tiene identificador'),
      );
    }
    final result = await _deleteVehicleCategory(id);
    if (result.isSuccess) {
      _categories.removeWhere((item) => item.id == id);
      notify();
    }
    return result;
  }

  void _sort() {
    _categories.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
    });
  }
}
