import '../../domain/entities/order_report.dart';
import '../../domain/usecases/get_order_report.dart';
import 'base_controller.dart';

/// Estado de la pantalla de reportes.
class OrderReportController extends BaseController {
  OrderReportController({
    required GetOrderReport getOrderReport,
    DateTime? initialDate,
  }) : _getOrderReport = getOrderReport {
    final now = initialDate ?? DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  final GetOrderReport _getOrderReport;

  late DateTime _startDate;
  late DateTime _endDate;
  OrderReport? _report;

  DateTime get startDate => _startDate;

  DateTime get endDate => _endDate;

  OrderReport? get report => _report;

  Future<void> load() async {
    beginLoad();
    try {
      _report = await _getOrderReport(start: _startDate, end: _endDate);
      if (isDisposed) return;
      finishLoad();
    } catch (_) {
      failLoad('No se pudo cargar el reporte');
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
}
