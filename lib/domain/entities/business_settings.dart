/// Configuración editable del negocio.
///
/// Todo lo que cambia entre un autolavado y otro vive aquí: nombre, moneda,
/// impuesto y prefijo de factura. La interfaz y los reportes deben leer estos
/// valores en lugar de tenerlos codificados.
class BusinessSettings {
  const BusinessSettings({
    this.businessName = 'Autolavado Admin',
    this.address = '',
    this.phone = '',
    this.currencySymbol = r'$',
    this.currencyLocale = 'es_CO',
    this.currencyDecimals = 0,
    this.taxRate = 0,
    this.ticketPrefix = 'AL',
  });

  final String businessName;
  final String address;
  final String phone;

  /// Símbolo que se muestra antes del monto (por ejemplo `$`).
  final String currencySymbol;

  /// Locale usado por `intl` para separadores y formato.
  final String currencyLocale;

  /// Cantidad de decimales de la moneda (0 para pesos colombianos).
  final int currencyDecimals;

  /// Impuesto en porcentaje (0 a 100). `0` significa sin impuesto.
  final double taxRate;

  /// Prefijo de los números de factura (por ejemplo `AL-0001`).
  final String ticketPrefix;

  /// Factor para aplicar el impuesto a un subtotal.
  double get taxFactor => 1 + taxRate / 100;

  /// Devuelve una copia con los textos recortados y normalizados.
  BusinessSettings normalized() {
    return BusinessSettings(
      businessName: businessName.trim(),
      address: address.trim(),
      phone: phone.trim(),
      currencySymbol: currencySymbol.trim(),
      currencyLocale: currencyLocale.trim(),
      currencyDecimals: currencyDecimals,
      taxRate: taxRate,
      ticketPrefix: ticketPrefix.trim().toUpperCase(),
    );
  }

  BusinessSettings copyWith({
    String? businessName,
    String? address,
    String? phone,
    String? currencySymbol,
    String? currencyLocale,
    int? currencyDecimals,
    double? taxRate,
    String? ticketPrefix,
  }) {
    return BusinessSettings(
      businessName: businessName ?? this.businessName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      currencyLocale: currencyLocale ?? this.currencyLocale,
      currencyDecimals: currencyDecimals ?? this.currencyDecimals,
      taxRate: taxRate ?? this.taxRate,
      ticketPrefix: ticketPrefix ?? this.ticketPrefix,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BusinessSettings &&
        other.businessName == businessName &&
        other.address == address &&
        other.phone == phone &&
        other.currencySymbol == currencySymbol &&
        other.currencyLocale == currencyLocale &&
        other.currencyDecimals == currencyDecimals &&
        other.taxRate == taxRate &&
        other.ticketPrefix == ticketPrefix;
  }

  @override
  int get hashCode => Object.hash(
        businessName,
        address,
        phone,
        currencySymbol,
        currencyLocale,
        currencyDecimals,
        taxRate,
        ticketPrefix,
      );
}
