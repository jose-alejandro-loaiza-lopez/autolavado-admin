/// Estado del ciclo de vida de una orden de lavado.
enum OrderStatus {
  pending('pending', 'Pendiente'),
  inProgress('in_progress', 'En proceso'),
  completed('completed', 'Completada'),
  canceled('canceled', 'Cancelada'),
  unknown('', 'Desconocido');

  const OrderStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  bool get isOpen => this == pending || this == inProgress;

  static OrderStatus fromDb(String? value) {
    for (final status in values) {
      if (status != unknown && status.dbValue == value) return status;
    }
    return unknown;
  }
}
