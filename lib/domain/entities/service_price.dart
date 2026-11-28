/// Precio de un servicio para una categoría de vehículo concreta.
///
/// Si no existe una fila para la combinación servicio + categoría, se usa el
/// precio base del servicio.
class ServicePrice {
  const ServicePrice({
    this.id,
    required this.serviceId,
    required this.categoryId,
    required this.price,
  });

  final int? id;
  final int serviceId;
  final int categoryId;
  final double price;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ServicePrice &&
        other.id == id &&
        other.serviceId == serviceId &&
        other.categoryId == categoryId &&
        other.price == price;
  }

  @override
  int get hashCode => Object.hash(id, serviceId, categoryId, price);
}
