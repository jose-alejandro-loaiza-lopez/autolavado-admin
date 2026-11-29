import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/domain/repositories/vehicle_category_repository.dart';

class FakeVehicleCategoryRepository implements VehicleCategoryRepository {
  FakeVehicleCategoryRepository({List<VehicleCategory> categories = const []})
      : _categories = [...categories];

  final List<VehicleCategory> _categories;
  int _nextId = 100;

  List<VehicleCategory> get categories => List.unmodifiable(_categories);

  @override
  Future<List<VehicleCategory>> getAll() async => [..._categories];

  @override
  Future<int> add(VehicleCategory category) async {
    final id = _nextId++;
    _categories.add(category.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(VehicleCategory category) async {
    final index = _categories.indexWhere((item) => item.id == category.id);
    if (index >= 0) _categories[index] = category;
  }

  @override
  Future<void> delete(int id) async {
    _categories.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<int>> addAll(List<VehicleCategory> categories) async {
    final ids = <int>[];
    for (final category in categories) {
      ids.add(await add(category));
    }
    return ids;
  }
}
