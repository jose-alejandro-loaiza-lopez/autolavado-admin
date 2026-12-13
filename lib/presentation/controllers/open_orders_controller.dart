import '../../core/error/app_exception.dart';
import '../../core/result/result.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/wash_order.dart';
import '../../domain/services/auto_backup_service.dart';
import '../../domain/usecases/cancel_order.dart';
import '../../domain/usecases/complete_order.dart';
import '../../domain/usecases/delete_order.dart';
import '../../domain/usecases/get_business_settings.dart';
import '../../domain/usecases/get_open_orders.dart';
import '../../domain/usecases/start_order.dart';
import 'base_controller.dart';

/// Estado de la pantalla de órdenes abiertas.
class OpenOrdersController extends BaseController {
  OpenOrdersController({
    required GetOpenOrders getOpenOrders,
    required StartOrder startOrder,
    required CompleteOrder completeOrder,
    required CancelOrder cancelOrder,
    required DeleteOrder deleteOrder,
    required GetBusinessSettings getBusinessSettings,
    Clock clock = systemClock,
    AutoBackupService? autoBackup,
  }) : _getOpenOrders = getOpenOrders,
       _startOrder = startOrder,
       _completeOrder = completeOrder,
       _cancelOrder = cancelOrder,
       _deleteOrder = deleteOrder,
       _getBusinessSettings = getBusinessSettings,
       _clock = clock,
       _autoBackup = autoBackup;

  final GetOpenOrders _getOpenOrders;
  final StartOrder _startOrder;
  final CompleteOrder _completeOrder;
  final CancelOrder _cancelOrder;
  final DeleteOrder _deleteOrder;
  final GetBusinessSettings _getBusinessSettings;
  final Clock _clock;
  final AutoBackupService? _autoBackup;

  List<WashOrder> _orders = [];
  String _query = '';
  BusinessSettings _settings = const BusinessSettings();

  List<WashOrder> get orders => List.unmodifiable(_orders);

  BusinessSettings get settings => _settings;

  double get taxRate => _settings.taxRate;

  String formatCurrency(double amount) => Formatters.currency(
    amount,
    symbol: _settings.currencySymbol,
    locale: _settings.currencyLocale,
    decimalDigits: _settings.currencyDecimals,
    symbolOnLeft: _settings.currencySymbolOnLeft,
  );

  String get query => _query;

  bool get isSearching => _query.trim().isNotEmpty;

  List<WashOrder> get visibleOrders {
    if (!isSearching) return orders;
    return _orders.where((order) => order.matchesQuery(_query)).toList();
  }

  int get pendingCount => _orders.where((order) => order.status.isOpen).length;

  double get openTotal =>
      _orders.fold<double>(0, (sum, order) => sum + order.total);

  Duration elapsedFor(WashOrder order) =>
      _clock().difference(order.startedAt ?? order.createdAt);

  Future<void> load() async {
    beginLoad();
    try {
      _orders = await _getOpenOrders();
      _settings = await _getBusinessSettings();
      if (isDisposed) return;
      finishLoad();
    } catch (_) {
      failLoad('No se pudieron cargar las órdenes');
    }
  }

  void search(String value) {
    if (_query == value) return;
    _query = value;
    notify();
  }

  Future<Result<WashOrder>> start(WashOrder order) async {
    final id = order.id;
    if (id == null) {
      return const Failure(
        ValidationException('La orden no tiene identificador'),
      );
    }
    final result = await _startOrder(id);
    if (result.isSuccess) await load();
    return result;
  }

  Future<Result<WashOrder>> complete(
    WashOrder order, {
    required PaymentMethod paymentMethod,
    double discount = 0,
    String notes = '',
  }) async {
    final id = order.id;
    if (id == null) {
      return const Failure(
        ValidationException('La orden no tiene identificador'),
      );
    }
    final result = await _completeOrder(
      id: id,
      paymentMethod: paymentMethod,
      discount: discount,
      notes: notes,
    );
    if (result.isSuccess) {
      _autoBackup?.notifyChange('despacho');
      await load();
    }
    return result;
  }

  Future<Result<WashOrder>> cancel(WashOrder order) async {
    final id = order.id;
    if (id == null) {
      return const Failure(
        ValidationException('La orden no tiene identificador'),
      );
    }
    final result = await _cancelOrder(id);
    if (result.isSuccess) {
      _autoBackup?.notifyChange('cancelacion');
      await load();
    }
    return result;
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
