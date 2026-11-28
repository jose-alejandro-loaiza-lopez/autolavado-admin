/// Categoría de vehículo configurable por el negocio.
///
/// No lleva tarifa propia: el precio vive en los servicios, lo que permite que
/// un mismo servicio cueste distinto según la categoría del vehículo.
class VehicleCategory {
  const VehicleCategory({
    this.id,
    required this.name,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final int? id;
  final String name;
  final bool isActive;
  final int sortOrder;

  VehicleCategory normalized() {
    return VehicleCategory(
      id: id,
      name: name.trim(),
      isActive: isActive,
      sortOrder: sortOrder,
    );
  }

  VehicleCategory copyWith({
    int? id,
    String? name,
    bool? isActive,
    int? sortOrder,
  }) {
    return VehicleCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VehicleCategory &&
        other.id == id &&
        other.name == name &&
        other.isActive == isActive &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(id, name, isActive, sortOrder);
}
