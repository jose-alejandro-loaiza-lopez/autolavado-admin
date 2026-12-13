import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/order_report.dart';
import '../../domain/usecases/get_business_settings.dart';
import '../../domain/usecases/get_order_report.dart';
import 'base_controller.dart';

/// Estado de la pantalla de reportes.
class OrderReportController extends BaseController {
  OrderReportController({
    required GetOrderReport getOrderReport,
    required GetBusinessSettings getBusinessSettings,
    DateTime? initialDate,
  }) : _getOrderReport = getOrderReport,
       _getBusinessSettings = getBusinessSettings {
    final now = initialDate ?? DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
  }

  final GetOrderReport _getOrderReport;
  final GetBusinessSettings _getBusinessSettings;

  late DateTime _startDate;
  late DateTime _endDate;
  OrderReport? _report;
  BusinessSettings _settings = const BusinessSettings();
  int _loadSequence = 0;

  DateTime get startDate => _startDate;

  DateTime get endDate => _endDate;

  OrderReport? get report => _report;

  String formatCurrency(double amount) => Formatters.currency(
    amount,
    symbol: _settings.currencySymbol,
    locale: _settings.currencyLocale,
    decimalDigits: _settings.currencyDecimals,
    symbolOnLeft: _settings.currencySymbolOnLeft,
  );

  Future<void> load() async {
    final sequence = ++_loadSequence;
    beginLoad();
    try {
      final results = await Future.wait([
        _getOrderReport(start: _startDate, end: _endDate),
        _getBusinessSettings(),
      ]);
      if (isDisposed || sequence != _loadSequence) return;
      _report = results[0] as OrderReport;
      _settings = results[1] as BusinessSettings;
      finishLoad();
    } catch (_) {
      if (isDisposed || sequence != _loadSequence) return;
      failLoad('No se pudo cargar el reporte');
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
}
