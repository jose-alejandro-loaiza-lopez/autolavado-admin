import '../../domain/entities/order_status.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/wash_order.dart';
import '../../domain/entities/wash_order_item.dart';

/// Traducción entre órdenes de lavado y filas de SQLite.
///
/// Las fechas se guardan en UTC y se convierten a la zona local al leerlas.
class WashOrderMapper {
  const WashOrderMapper._();

  static WashOrder fromMap(
    Map<String, Object?> map, {
    List<WashOrderItem> items = const [],
  }) {
    final startedAt = map['started_at'] as String?;
    final completedAt = map['completed_at'] as String?;

    return WashOrder(
      id: map['id'] as int?,
      ticketNumber: map['ticket_number'] as String,
      customerName: map['customer_name'] as String? ?? '',
      customerPhone: map['customer_phone'] as String? ?? '',
      customerId: map['customer_id'] as String? ?? '',
      plate: map['plate'] as String? ?? '',
      categoryId: map['category_id'] as int?,
      status: OrderStatus.fromDb(map['status'] as String?),
      createdAt: _localDate(map['created_at'] as String),
      startedAt: startedAt == null ? null : _localDate(startedAt),
      completedAt: completedAt == null ? null : _localDate(completedAt),
      subtotal: (map['subtotal'] as num? ?? 0).toDouble(),
      discount: (map['discount'] as num? ?? 0).toDouble(),
      tax: (map['tax'] as num? ?? 0).toDouble(),
      total: (map['total'] as num? ?? 0).toDouble(),
      paymentMethod: PaymentMethod.fromDb(map['payment_method'] as String?),
      notes: map['notes'] as String? ?? '',
      items: items,
    );
  }

  static Map<String, Object?> toMap(WashOrder order) {
    return {
      'id': order.id,
      'ticket_number': order.ticketNumber,
      'customer_name': order.customerName,
      'customer_phone': order.customerPhone,
      'customer_id': order.customerId,
      'plate': order.plate,
      'category_id': order.categoryId,
      'status': order.status.dbValue,
      'created_at': _utcDate(order.createdAt),
      'started_at': order.startedAt == null
          ? null
          : _utcDate(order.startedAt!),
      'completed_at': order.completedAt == null
          ? null
          : _utcDate(order.completedAt!),
      'subtotal': order.subtotal,
      'discount': order.discount,
      'tax': order.tax,
      'total': order.total,
      'payment_method': order.paymentMethod.dbValue,
      'notes': order.notes,
    };
  }

  static DateTime _localDate(String value) => DateTime.parse(value).toLocal();

  static String _utcDate(DateTime value) => value.toUtc().toIso8601String();
}

class WashOrderItemMapper {
  const WashOrderItemMapper._();

  static WashOrderItem fromMap(Map<String, Object?> map) {
    return WashOrderItem(
      id: map['id'] as int?,
      orderId: map['order_id'] as int?,
      serviceId: map['service_id'] as int?,
      serviceName: map['service_name'] as String,
      unitPrice: (map['unit_price'] as num).toDouble(),
      quantity: map['quantity'] as int? ?? 1,
    );
  }

  static Map<String, Object?> toMap(WashOrderItem item) {
    return {
      'id': item.id,
      'order_id': item.orderId,
      'service_id': item.serviceId,
      'service_name': item.serviceName,
      'unit_price': item.unitPrice,
      'quantity': item.quantity,
    };
  }
}
