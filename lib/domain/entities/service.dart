/// Servicio facturable del negocio (lavado, aspirado, motor, etc.).
///
/// El precio base se usa cuando no hay un precio específico para la categoría
/// del vehículo. La duración permite estimar el tiempo de atención.
class Service {
  const Service({
    this.id,
    required this.name,
    this.description = '',
    required this.basePrice,
    this.durationMinutes = 30,
    this.isActive = true,
    this.sortOrder = 0,
    this.colorValue,
  });

  final int? id;
  final String name;
  final String description;
  final double basePrice;
  final int durationMinutes;
  final bool isActive;
  final int sortOrder;

  /// Color opcional (ARGB) para identificar el servicio en la interfaz.
  final int? colorValue;

  Service normalized() {
    return Service(
      id: id,
      name: name.trim(),
      description: description.trim(),
      basePrice: basePrice,
      durationMinutes: durationMinutes,
      isActive: isActive,
      sortOrder: sortOrder,
      colorValue: colorValue,
    );
  }

  Service copyWith({
    int? id,
    String? name,
    String? description,
    double? basePrice,
    int? durationMinutes,
    bool? isActive,
    int? sortOrder,
    int? colorValue,
  }) {
    return Service(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      basePrice: basePrice ?? this.basePrice,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Service &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.basePrice == basePrice &&
        other.durationMinutes == durationMinutes &&
        other.isActive == isActive &&
        other.sortOrder == sortOrder &&
        other.colorValue == colorValue;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        description,
        basePrice,
        durationMinutes,
        isActive,
        sortOrder,
        colorValue,
      );
}
