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
      final categories = await _getVehicleCategories();
      _categories = categories..sort(_compare);
      finishLoad();
    } catch (_) {
      failLoad('No se pudieron cargar las categorías');
    }
  }

  Future<Result<VehicleCategory>> save(VehicleCategory category) async {
    // Una categoría nueva se agrega al final; el orden se ajusta arrastrando.
    final toSave = category.id == null
        ? category.copyWith(sortOrder: _nextSortOrder)
        : category;
    final result = await _saveVehicleCategory(toSave);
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

  /// Reordena las categorías y guarda la nueva posición de cada una.
  ///
  /// [newIndex] es el índice final ya ajustado (semántica de
  /// `ReorderableListView.onReorderItem`).
  Future<Result<void>> reorder(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _categories.length) {
      return const Success(null);
    }
    final target = newIndex.clamp(0, _categories.length - 1);
    if (target == oldIndex) return const Success(null);

    final reordered = List<VehicleCategory>.from(_categories);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(target, moved);

    final updated = <VehicleCategory>[];
    for (var index = 0; index < reordered.length; index++) {
      updated.add(reordered[index].copyWith(sortOrder: index));
    }

    try {
      for (final category in updated) {
        final current =
            _categories.firstWhere((item) => item.id == category.id);
        if (current.sortOrder == category.sortOrder) continue;
        final result = await _saveVehicleCategory(category);
        if (result case Failure<VehicleCategory>(:final error)) {
          await load();
          return Failure(error);
        }
      }
      _categories = updated;
      notify();
      return const Success(null);
    } catch (_) {
      await load();
      return const Failure(
        StorageException('No se pudo guardar el orden de las categorías'),
      );
    }
  }

  int get _nextSortOrder {
    var maxOrder = -1;
    for (final category in _categories) {
      if (category.sortOrder > maxOrder) maxOrder = category.sortOrder;
    }
    return maxOrder + 1;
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
    _categories.sort(_compare);
  }

  static int _compare(VehicleCategory a, VehicleCategory b) {
    final byOrder = a.sortOrder.compareTo(b.sortOrder);
    return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
  }
}
