import '../entities/order_report.dart';
import '../repositories/wash_order_repository.dart';

/// Construye el reporte consolidado de un periodo.
class GetOrderReport {
  GetOrderReport({required WashOrderRepository repository})
      : _repository = repository;

  final WashOrderRepository _repository;

  Future<OrderReport> call({
    required DateTime start,
    required DateTime end,
  }) async {
    final summary = await _repository.getSummary(start, end);
    final byService = await _repository.getIncomeByService(start, end);
    final byCategory = await _repository.getIncomeByCategory(start, end);
    final byPaymentMethod = await _repository.getIncomeByPaymentMethod(
      start,
      end,
    );

    return OrderReport(
      start: start,
      end: end,
      summary: summary,
      byService: byService,
      byCategory: byCategory,
      byPaymentMethod: byPaymentMethod,
    );
  }
}
