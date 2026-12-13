import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/service.dart';
import '../../domain/entities/service_price.dart';
import '../../domain/entities/vehicle_category.dart';
import '../../domain/entities/wash_order.dart';
import '../../domain/entities/wash_order_item.dart';
import '../../domain/repositories/service_repository.dart';
import '../../domain/services/auto_backup_service.dart';
import '../../domain/usecases/create_order.dart';
import '../../domain/usecases/get_business_settings.dart';
import '../../domain/usecases/get_services.dart';
import '../../domain/usecases/get_vehicle_categories.dart';
import 'base_controller.dart';

/// Estado del formulario de una nueva orden.
class NewOrderController extends BaseController {
  NewOrderController({
    required GetServices getServices,
    required GetVehicleCategories getVehicleCategories,
    required GetBusinessSettings getBusinessSettings,
    required CreateOrder createOrder,
    required ServiceRepository serviceRepository,
    AutoBackupService? autoBackup,
  }) : _getServices = getServices,
       _getVehicleCategories = getVehicleCategories,
       _getBusinessSettings = getBusinessSettings,
       _createOrder = createOrder,
       _serviceRepository = serviceRepository,
       _autoBackup = autoBackup;

  final GetServices _getServices;
  final GetVehicleCategories _getVehicleCategories;
  final GetBusinessSettings _getBusinessSettings;
  final CreateOrder _createOrder;
  final ServiceRepository _serviceRepository;
  final AutoBackupService? _autoBackup;

  List<Service> _services = [];
  List<VehicleCategory> _categories = [];
  List<ServicePrice> _prices = [];
  BusinessSettings _settings = const BusinessSettings();

  final Map<int, int> _selected = {};
  String _customerName = '';
  String _customerPhone = '';
  String _customerId = '';
  String _plate = '';
  int? _categoryId;
  String _notes = '';
  double _discount = 0;
  bool _discountIsPercentage = false;

  List<Service> get services =>
      _services.where((service) => service.isActive).toList();

  List<VehicleCategory> get categories =>
      _categories.where((category) => category.isActive).toList();

  BusinessSettings get settings => _settings;

  String formatCurrency(double amount) => Formatters.currency(
    amount,
    symbol: _settings.currencySymbol,
    locale: _settings.currencyLocale,
    decimalDigits: _settings.currencyDecimals,
    symbolOnLeft: _settings.currencySymbolOnLeft,
  );

  int? get categoryId => _categoryId;

  String get customerName => _customerName;

  String get customerPhone => _customerPhone;

  String get customerId => _customerId;

  /// Celular completo con el código de país configurado.
  ///
  /// El formulario muestra el código como prefijo y el usuario escribe el
  /// número local; si escribe el número completo con `+`, se respeta.
  String get fullCustomerPhone {
    final raw = _customerPhone.trim();
    if (raw.isEmpty) return '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (raw.startsWith('+')) return '+$digits';
    final code = _settings.defaultCountryCode.replaceAll(RegExp(r'\D'), '');
    if (code.isNotEmpty && digits.startsWith(code)) return '+$digits';
    return '+$code$digits';
  }

  String get plate => _plate;

  String get notes => _notes;

  double get discount => _discount;

  /// Indica si el descuento escrito se interpreta como porcentaje.
  bool get discountIsPercentage => _discountIsPercentage;

  bool get hasSelection => _selected.isNotEmpty;

  int quantityFor(Service service) => _selected[service.id] ?? 0;

  double priceFor(Service service) {
    for (final price in _prices) {
      if (price.serviceId == service.id && price.categoryId == _categoryId) {
        return price.price;
      }
    }
    return service.basePrice;
  }

  List<WashOrderItem> get items {
    final result = <WashOrderItem>[];
    for (final service in _services) {
      final quantity = _selected[service.id] ?? 0;
      if (quantity <= 0) continue;
      result.add(
        WashOrderItem(
          serviceId: service.id,
          serviceName: service.name,
          unitPrice: priceFor(service),
          quantity: quantity,
        ),
      );
    }
    return result;
  }

  OrderTotals get totals => WashOrder.calculateTotals(
    items: items,
    discount: discountAmount,
    taxRate: _settings.taxRate,
  );

  /// Suma de los servicios seleccionados, sin descuentos ni impuestos.
  double get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  /// Descuento efectivo en dinero, ya sea absoluto o porcentual.
  double get discountAmount {
    final base = subtotal;
    final raw = _discountIsPercentage ? base * _discount / 100 : _discount;
    return raw.clamp(0, base).toDouble();
  }

  Future<void> load() async {
    beginLoad();
    try {
      _settings = await _getBusinessSettings();
      _services = await _getServices();
      _categories = await _getVehicleCategories();
      _prices = await _serviceRepository.getPrices();
      if (isDisposed) return;
      if (_categoryId == null && categories.isNotEmpty) {
        _categoryId = categories.first.id;
      }
      finishLoad();
    } catch (_) {
      failLoad('No se pudo cargar el catálogo');
    }
  }

  void setCategory(int? value) {
    if (_categoryId == value) return;
    _categoryId = value;
    notify();
  }

  void setCustomerName(String value) {
    _customerName = value;
    notify();
  }

  void setCustomerPhone(String value) {
    _customerPhone = value;
    notify();
  }

  void setCustomerId(String value) {
    _customerId = value;
    notify();
  }

  void setPlate(String value) {
    _plate = value;
    notify();
  }

  void setNotes(String value) {
    _notes = value;
    notify();
  }

  void setDiscount(double value) {
    _discount = value < 0 ? 0 : value;
    notify();
  }

  /// Actualiza el descuento desde el texto del formulario respetando el locale.
  ///
  /// Si el texto está vacío se vuelve a cero. Un valor inválido se ignora para
  /// no reemplazar el último descuento válido por cero.
  void setDiscountFromText(String value) {
    if (value.trim().isEmpty) {
      setDiscount(0);
      return;
    }
    final parsed = Formatters.parseDecimal(
      value,
      locale: _settings.currencyLocale,
    );
    if (parsed != null) setDiscount(parsed);
  }

  void setDiscountIsPercentage(bool value) {
    if (_discountIsPercentage == value) return;
    _discountIsPercentage = value;
    notify();
  }

  void toggle(Service service) {
    final id = service.id;
    if (id == null) return;
    if ((_selected[id] ?? 0) > 0) {
      _selected.remove(id);
    } else {
      _selected[id] = 1;
    }
    notify();
  }

  Future<Result<WashOrder>> submit() async {
    if (!hasSelection) {
      return const Failure(
        ValidationException('Seleccione al menos un servicio'),
      );
    }

    return _createOrder(
      items: items,
      customerName: _customerName,
      customerPhone: fullCustomerPhone,
      customerId: _customerId,
      plate: _plate,
      categoryId: _categoryId,
      notes: _notes,
      discount: discountAmount,
    ).then((result) {
      if (result.isSuccess) _autoBackup?.notifyChange('ingreso');
      return result;
    });
  }
}
