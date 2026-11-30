import 'order_status.dart';
import 'payment_method.dart';
import 'wash_order_item.dart';

/// Totales calculados de una orden.
class OrderTotals {
  const OrderTotals({
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
  });

  final double subtotal;
  final double discount;
  final double tax;
  final double total;
}

/// Una visita o turno de lavado.
///
/// Agrupa uno o más servicios aplicados a un vehículo. Guarda los totales ya
/// calculados para que los reportes no dependan de la configuración actual.
class WashOrder {
  const WashOrder({
    this.id,
    required this.ticketNumber,
    this.customerName = '',
    this.customerPhone = '',
    this.customerId = '',
    this.plate = '',
    this.categoryId,
    this.status = OrderStatus.pending,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    this.subtotal = 0,
    this.discount = 0,
    this.tax = 0,
    this.total = 0,
    this.paymentMethod = PaymentMethod.unknown,
    this.notes = '',
    this.items = const [],
  });

  final int? id;
  final String ticketNumber;
  final String customerName;

  /// Celular del cliente en formato internacional (por ejemplo `+573001234567`).
  final String customerPhone;

  /// Documento de identidad del cliente (cédula, DNI, etc.).
  final String customerId;
  final String plate;
  final int? categoryId;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final double subtotal;
  final double discount;
  final double tax;
  final double total;
  final PaymentMethod paymentMethod;
  final String notes;
  final List<WashOrderItem> items;

  bool get isOpen => status.isOpen;

  /// Texto normalizado usado por el buscador de la interfaz.
  String get searchableText => [
        ticketNumber,
        customerName,
        customerPhone,
        customerId,
        plate,
      ].join(' ').toLowerCase();

  bool matchesQuery(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return searchableText.contains(normalized);
  }

  /// Calcula los totales a partir de los ítems, el descuento y el impuesto.
  static OrderTotals calculateTotals({
    required List<WashOrderItem> items,
    double discount = 0,
    double taxRate = 0,
  }) {
    final subtotal = items.fold<double>(0, (sum, item) => sum + item.lineTotal);
    final safeDiscount = discount.clamp(0, subtotal).toDouble();
    final taxable = subtotal - safeDiscount;
    final tax = taxable * (taxRate / 100);
    return OrderTotals(
      subtotal: subtotal,
      discount: safeDiscount,
      tax: tax,
      total: taxable + tax,
    );
  }

  WashOrder copyWith({
    int? id,
    String? ticketNumber,
    String? customerName,
    String? customerPhone,
    String? customerId,
    String? plate,
    int? categoryId,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    double? subtotal,
    double? discount,
    double? tax,
    double? total,
    PaymentMethod? paymentMethod,
    String? notes,
    List<WashOrderItem>? items,
  }) {
    return WashOrder(
      id: id ?? this.id,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerId: customerId ?? this.customerId,
      plate: plate ?? this.plate,
      categoryId: categoryId ?? this.categoryId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      tax: tax ?? this.tax,
      total: total ?? this.total,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      items: items ?? this.items,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WashOrder &&
        other.id == id &&
        other.ticketNumber == ticketNumber &&
        other.customerName == customerName &&
        other.customerPhone == customerPhone &&
        other.customerId == customerId &&
        other.plate == plate &&
        other.categoryId == categoryId &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.startedAt == startedAt &&
        other.completedAt == completedAt &&
        other.subtotal == subtotal &&
        other.discount == discount &&
        other.tax == tax &&
        other.total == total &&
        other.paymentMethod == paymentMethod &&
        other.notes == notes &&
        _sameItems(other.items, items);
  }

  static bool _sameItems(List<WashOrderItem> a, List<WashOrderItem> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        id,
        ticketNumber,
        customerName,
        customerPhone,
        customerId,
        plate,
        categoryId,
        status,
        createdAt,
        startedAt,
        completedAt,
        subtotal,
        discount,
        tax,
        total,
        paymentMethod,
        notes,
        Object.hashAll(items),
      );
}
