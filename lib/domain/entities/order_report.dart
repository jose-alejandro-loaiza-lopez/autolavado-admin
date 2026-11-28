import '../repositories/wash_order_repository.dart';

/// Reporte consolidado de un periodo.
class OrderReport {
  const OrderReport({
    required this.start,
    required this.end,
    required this.summary,
    required this.byService,
    required this.byCategory,
    required this.byPaymentMethod,
  });

  final DateTime start;
  final DateTime end;
  final OrderSummary summary;
  final List<OrderIncomeGroup> byService;
  final List<OrderIncomeGroup> byCategory;
  final List<OrderIncomeGroup> byPaymentMethod;
}
