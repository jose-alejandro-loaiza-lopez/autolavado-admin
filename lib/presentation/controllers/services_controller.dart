import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/service.dart';
import '../../domain/entities/service_price.dart';
import '../../domain/repositories/service_repository.dart';
import '../../domain/usecases/delete_service.dart';
import '../../domain/usecases/get_business_settings.dart';
import '../../domain/usecases/get_services.dart';
import '../../domain/usecases/save_service.dart';
import 'base_controller.dart';

/// Estado del catálogo de servicios y su matriz de precios.
class ServicesController extends BaseController {
  ServicesController({
    required GetServices getServices,
    required SaveService saveService,
    required DeleteService deleteService,
    required GetBusinessSettings getBusinessSettings,
    required ServiceRepository serviceRepository,
  })  : _getServices = getServices,
        _saveService = saveService,
        _deleteService = deleteService,
        _getBusinessSettings = getBusinessSettings,
        _serviceRepository = serviceRepository;

  final GetServices _getServices;
  final SaveService _saveService;
  final DeleteService _deleteService;
  final GetBusinessSettings _getBusinessSettings;
  final ServiceRepository _serviceRepository;

  List<Service> _services = [];
  List<ServicePrice> _prices = [];
  BusinessSettings _settings = const BusinessSettings();

  List<Service> get services => List.unmodifiable(_services);

  String formatCurrency(double amount) => Formatters.currency(
        amount,
        symbol: _settings.currencySymbol,
        locale: _settings.currencyLocale,
        decimalDigits: _settings.currencyDecimals,
        symbolOnLeft: _settings.currencySymbolOnLeft,
      );

  Future<void> load() async {
    beginLoad();
    try {
      final results = await Future.wait([
        _getServices(),
        _serviceRepository.getPrices(),
        _getBusinessSettings(),
      ]);
      _services = results[0] as List<Service>;
      _prices = results[1] as List<ServicePrice>;
      _settings = results[2] as BusinessSettings;
      _sort();
      finishLoad();
    } catch (_) {
      failLoad('No se pudieron cargar los servicios');
    }
  }

  Future<Result<Service>> save(Service service) async {
    // Un servicio nuevo se agrega al final del catálogo; el orden se ajusta
    // luego arrastrando las tarjetas.
    final toSave = service.id == null
        ? service.copyWith(sortOrder: _nextSortOrder)
        : service;
    final result = await _saveService(toSave);
    if (result case Success<Service>(:final value)) {
      final index = _services.indexWhere((item) => item.id == value.id);
      if (index >= 0) {
        _services[index] = value;
      } else {
        _services.add(value);
      }
      _sort();
      notify();
    }
    return result;
  }

  /// Reordena el catálogo y guarda la nueva posición de cada servicio.
  ///
  /// [newIndex] es el índice final ya ajustado (semántica de
  /// `ReorderableListView.onReorderItem`).
  Future<Result<void>> reorder(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _services.length) {
      return const Success(null);
    }
    final target = newIndex.clamp(0, _services.length - 1);
    if (target == oldIndex) return const Success(null);

    final reordered = List<Service>.from(_services);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(target, moved);

    final updated = <Service>[];
    for (var index = 0; index < reordered.length; index++) {
      updated.add(reordered[index].copyWith(sortOrder: index));
    }

    try {
      for (final service in updated) {
        final current = _services.firstWhere((item) => item.id == service.id);
        if (current.sortOrder == service.sortOrder) continue;
        final result = await _saveService(service);
        if (result case Failure<Service>(:final error)) {
          await load();
          return Failure(error);
        }
      }
      _services = updated;
      notify();
      return const Success(null);
    } catch (_) {
      await load();
      return const Failure(
        StorageException('No se pudo guardar el orden de los servicios'),
      );
    }
  }

  int get _nextSortOrder {
    var maxOrder = -1;
    for (final service in _services) {
      if (service.sortOrder > maxOrder) maxOrder = service.sortOrder;
    }
    return maxOrder + 1;
  }

  Future<Result<void>> delete(Service service) async {
    final id = service.id;
    if (id == null) {
      return const Failure(
        ValidationException('El servicio no tiene identificador'),
      );
    }
    final result = await _deleteService(id);
    if (result.isSuccess) {
      _services.removeWhere((item) => item.id == id);
      _prices.removeWhere((price) => price.serviceId == id);
      notify();
    }
    return result;
  }

  /// Precio efectivo de un servicio para una categoría.
  ///
  /// Si no hay precio específico se usa el precio base del servicio.
  double priceFor(Service service, int? categoryId) {
    if (categoryId == null) return service.basePrice;
    for (final price in _prices) {
      if (price.serviceId == service.id && price.categoryId == categoryId) {
        return price.price;
      }
    }
    return service.basePrice;
  }

  bool hasSpecificPrice(Service service, int? categoryId) {
    if (categoryId == null) return false;
    return _prices.any(
      (price) =>
          price.serviceId == service.id && price.categoryId == categoryId,
    );
  }

  Future<Result<void>> setPrice({
    required Service service,
    required int categoryId,
    required double price,
  }) async {
    final serviceId = service.id;
    if (serviceId == null) {
      return const Failure(
        ValidationException('Guarde el servicio antes de asignar precios'),
      );
    }
    if (price < 0) {
      return const Failure(ValidationException('Ingrese un precio válido'));
    }

    try {
      await _serviceRepository.setPrice(
        ServicePrice(
          serviceId: serviceId,
          categoryId: categoryId,
          price: price,
        ),
      );
      _prices = await _serviceRepository.getPrices();
      notify();
      return const Success(null);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo guardar el precio'),
      );
    }
  }

  Future<Result<void>> clearPrice({
    required Service service,
    required int categoryId,
  }) async {
    final serviceId = service.id;
    if (serviceId == null) return const Success(null);

    try {
      await _serviceRepository.deletePrice(
        serviceId: serviceId,
        categoryId: categoryId,
      );
      _prices = await _serviceRepository.getPrices();
      notify();
      return const Success(null);
    } catch (_) {
      return const Failure(
        StorageException('No se pudo quitar el precio'),
      );
    }
  }

  void _sort() {
    _services.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
    });
  }
}
