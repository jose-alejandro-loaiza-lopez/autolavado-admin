import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/wash_order.dart';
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
  })  : _getOrderHistory = getOrderHistory,
        _deleteOrder = deleteOrder,
        _getBusinessSettings = getBusinessSettings {
    final now = initialDate ?? DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  final GetOrderHistory _getOrderHistory;
  final DeleteOrder _deleteOrder;
  final GetBusinessSettings _getBusinessSettings;

  late DateTime _startDate;
  late DateTime _endDate;
  List<WashOrder> _orders = [];
  String _query = '';
  BusinessSettings _settings = const BusinessSettings();

  DateTime get startDate => _startDate;

  DateTime get endDate => _endDate;

  String get query => _query;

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
    if (_query.trim().isEmpty) return orders;
    return _orders.where((order) => order.matchesQuery(_query)).toList();
  }

  double get total => _orders.fold<double>(0, (sum, o) => sum + o.total);

  Future<void> load() async {
    beginLoad();
    try {
      final results = await Future.wait([
        _getOrderHistory(start: _startDate, end: _endDate),
        _getBusinessSettings(),
      ]);
      _orders = results[0] as List<WashOrder>;
      _settings = results[1] as BusinessSettings;
      if (isDisposed) return;
      finishLoad();
    } catch (_) {
      failLoad('No se pudo cargar el historial');
    }
  }

  void setStartDate(DateTime date) {
    _startDate = DateTime(date.year, date.month, date.day);
    if (_startDate.isAfter(_endDate)) {
      _endDate = DateTime(date.year, date.month, date.day, 23, 59, 59);
    }
    load();
  }

  void setEndDate(DateTime date) {
    _endDate = DateTime(date.year, date.month, date.day, 23, 59, 59);
    load();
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
    if (result.isSuccess) await load();
    return result;
  }
}
