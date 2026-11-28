/// Forma de pago registrada al cerrar una orden.
enum PaymentMethod {
  cash('cash', 'Efectivo'),
  card('card', 'Tarjeta'),
  transfer('transfer', 'Transferencia'),
  other('other', 'Otro'),
  unknown('', 'Sin definir');

  const PaymentMethod(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static PaymentMethod fromDb(String? value) {
    for (final method in values) {
      if (method != unknown && method.dbValue == value) return method;
    }
    return unknown;
  }
}
