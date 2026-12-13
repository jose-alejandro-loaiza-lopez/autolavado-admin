import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/wash_order.dart';
import '../../domain/services/auto_backup_service.dart';
import '../../domain/usecases/delete_order.dart';
import '../../domain/usecases/get_business_settings.dart';
import '../../domain/usecases/get_order_history.dart';
import 'base_controller.dart';

/// Estado de la pantalla de historial de órdenes.
class OrderHistoryController extends BaseController {
  OrderHistoryController({
    required GetOrderHistory getOrderHistory,
    required DeleteOrder deleteOrder,
    required GetBusinessSettings getBusinessSettings,
    DateTime? initialDate,
    AutoBackupService? autoBackup,
  }) : _getOrderHistory = getOrderHistory,
       _deleteOrder = deleteOrder,
       _getBusinessSettings = getBusinessSettings,
       _autoBackup = autoBackup {
    final now = initialDate ?? DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
  }

  final GetOrderHistory _getOrderHistory;
  final DeleteOrder _deleteOrder;
  final GetBusinessSettings _getBusinessSettings;
  final AutoBackupService? _autoBackup;

  late DateTime _startDate;
  late DateTime _endDate;
  List<WashOrder> _orders = [];
  String _query = '';
  BusinessSettings _settings = const BusinessSettings();
  OrderStatus? _statusFilter;
  int _loadSequence = 0;

  DateTime get startDate => _startDate;

  DateTime get endDate => _endDate;

  String get query => _query;

  OrderStatus? get statusFilter => _statusFilter;

  BusinessSettings get settings => _settings;

  String formatCurrency(double amount) => Formatters.currency(
    amount,
    symbol: _settings.currencySymbol,
    locale: _settings.currencyLocale,
    decimalDigits: _settings.currencyDecimals,
    symbolOnLeft: _settings.currencySymbolOnLeft,
  );

  List<WashOrder> get orders => List.unmodifiable(_orders);

  List<WashOrder> get visibleOrders {
    var result = _orders;
    final status = _statusFilter;
    if (status != null) {
      result = result.where((order) => order.status == status).toList();
    }
    if (_query.trim().isEmpty) return result;
    return result.where((order) => order.matchesQuery(_query)).toList();
  }

  double get total => _orders.fold<double>(0, (sum, o) => sum + o.total);

  /// Total de las órdenes que coinciden con la búsqueda actual.
  double get visibleTotal =>
      visibleOrders.fold<double>(0, (sum, o) => sum + o.total);

  Future<void> load() async {
    final sequence = ++_loadSequence;
    beginLoad();
    try {
      final results = await Future.wait([
        _getOrderHistory(start: _startDate, end: _endDate),
        _getBusinessSettings(),
      ]);
      if (isDisposed || sequence != _loadSequence) return;
      _orders = results[0] as List<WashOrder>;
      _settings = results[1] as BusinessSettings;
      finishLoad();
    } catch (_) {
      if (isDisposed || sequence != _loadSequence) return;
      failLoad('No se pudo cargar el historial');
    }
  }

  void setStartDate(DateTime date) {
    _startDate = DateTime(date.year, date.month, date.day);
    if (_startDate.isAfter(_endDate)) {
      _endDate = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
    }
    load();
  }

  void setEndDate(DateTime date) {
    _endDate = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
    load();
  }

  void setStatusFilter(OrderStatus? status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    notify();
  }

  void search(String value) {
    if (_query == value) return;
    _query = value;
    notify();
  }

  Future<Result<void>> delete(WashOrder order) async {
    final id = order.id;
    if (id == null) {
      return const Failure(
        ValidationException('La orden no se puede eliminar'),
      );
    }
    final result = await _deleteOrder(id);
    if (result.isSuccess) {
      _autoBackup?.notifyChange('eliminacion');
      await load();
    }
    return result;
  }
}
