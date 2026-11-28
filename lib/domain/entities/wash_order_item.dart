/// Línea de una orden: servicio aplicado con su precio y cantidad.
///
/// Guarda una instantánea del nombre y del precio para que los cambios
/// posteriores del catálogo no alteren el historial.
class WashOrderItem {
  const WashOrderItem({
    this.id,
    this.orderId,
    this.serviceId,
    required this.serviceName,
    required this.unitPrice,
    this.quantity = 1,
  });

  final int? id;
  final int? orderId;
  final int? serviceId;
  final String serviceName;
  final double unitPrice;
  final int quantity;

  double get lineTotal => unitPrice * quantity;

  WashOrderItem copyWith({
    int? id,
    int? orderId,
    int? serviceId,
    String? serviceName,
    double? unitPrice,
    int? quantity,
  }) {
    return WashOrderItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      serviceId: serviceId ?? this.serviceId,
      serviceName: serviceName ?? this.serviceName,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WashOrderItem &&
        other.id == id &&
        other.orderId == orderId &&
        other.serviceId == serviceId &&
        other.serviceName == serviceName &&
        other.unitPrice == unitPrice &&
        other.quantity == quantity;
  }

  @override
  int get hashCode =>
      Object.hash(id, orderId, serviceId, serviceName, unitPrice, quantity);
}
