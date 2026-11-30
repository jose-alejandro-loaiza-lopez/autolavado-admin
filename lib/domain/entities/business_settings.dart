import 'messaging_app.dart';

/// Configuración editable del negocio.
///
/// Todo lo que cambia entre un autolavado y otro vive aquí: nombre, moneda,
/// impuesto, prefijo de factura y preferencias de mensajería. La interfaz y los
/// reportes deben leer estos valores en lugar de tenerlos codificados.
class BusinessSettings {
  const BusinessSettings({
    this.businessName = 'Autolavado Admin',
    this.address = '',
    this.phone = '',
    this.currencySymbol = r'$',
    this.currencyLocale = 'es_CO',
    this.currencyDecimals = 0,
    this.currencySymbolOnLeft = true,
    this.taxRate = 0,
    this.ticketPrefix = 'AL',
    this.messagingApp = MessagingApp.whatsapp,
    this.defaultCountryCode = '+57',
    this.logoBase64 = '',
  });

  final String businessName;
  final String address;
  final String phone;

  /// Símbolo de la moneda (por ejemplo `$`).
  final String currencySymbol;

  /// Locale usado por `intl` para separadores y formato.
  final String currencyLocale;

  /// Cantidad de decimales de la moneda (0 para pesos colombianos).
  final int currencyDecimals;

  /// Si el símbolo se muestra a la izquierda (`$ 12.500`) o a la derecha
  /// (`12.500 $`). En Colombia el valor por defecto es a la izquierda.
  final bool currencySymbolOnLeft;

  /// Impuesto en porcentaje (0 a 100). `0` significa sin impuesto.
  final double taxRate;

  /// Prefijo de los números de factura (por ejemplo `AL-0001`).
  final String ticketPrefix;

  /// Aplicación que se abre desde el recibo para escribirle al cliente.
  final MessagingApp messagingApp;

  /// Código de país que se antepone al celular del cliente (`+57`).
  final String defaultCountryCode;

  /// Logo del negocio codificado en base64.
  ///
  /// Se guarda dentro de la configuración para que viaje en los respaldos. Si
  /// está vacío, la interfaz usa el ícono de la aplicación.
  final String logoBase64;

  /// Factor para aplicar el impuesto a un subtotal.
  double get taxFactor => 1 + taxRate / 100;

  /// Devuelve una copia con los textos recortados y normalizados.
  BusinessSettings normalized() {
    final code = defaultCountryCode.trim();
    return BusinessSettings(
      businessName: businessName.trim(),
      address: address.trim(),
      phone: phone.trim(),
      currencySymbol: currencySymbol.trim(),
      currencyLocale: currencyLocale.trim(),
      currencyDecimals: currencyDecimals,
      currencySymbolOnLeft: currencySymbolOnLeft,
      taxRate: taxRate,
      ticketPrefix: ticketPrefix.trim().toUpperCase(),
      messagingApp: messagingApp,
      defaultCountryCode: code.isEmpty
          ? '+57'
          : (code.startsWith('+') ? code : '+$code'),
      logoBase64: logoBase64.trim(),
    );
  }

  BusinessSettings copyWith({
    String? businessName,
    String? address,
    String? phone,
    String? currencySymbol,
    String? currencyLocale,
    int? currencyDecimals,
    bool? currencySymbolOnLeft,
    double? taxRate,
    String? ticketPrefix,
    MessagingApp? messagingApp,
    String? defaultCountryCode,
    String? logoBase64,
  }) {
    return BusinessSettings(
      businessName: businessName ?? this.businessName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      currencyLocale: currencyLocale ?? this.currencyLocale,
      currencyDecimals: currencyDecimals ?? this.currencyDecimals,
      currencySymbolOnLeft:
          currencySymbolOnLeft ?? this.currencySymbolOnLeft,
      taxRate: taxRate ?? this.taxRate,
      ticketPrefix: ticketPrefix ?? this.ticketPrefix,
      messagingApp: messagingApp ?? this.messagingApp,
      defaultCountryCode: defaultCountryCode ?? this.defaultCountryCode,
      logoBase64: logoBase64 ?? this.logoBase64,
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
        other.currencySymbolOnLeft == currencySymbolOnLeft &&
        other.taxRate == taxRate &&
        other.ticketPrefix == ticketPrefix &&
        other.messagingApp == messagingApp &&
        other.defaultCountryCode == defaultCountryCode &&
        other.logoBase64 == logoBase64;
  }

  @override
  int get hashCode => Object.hash(
        businessName,
        address,
        phone,
        currencySymbol,
        currencyLocale,
        currencyDecimals,
        currencySymbolOnLeft,
        taxRate,
        ticketPrefix,
        messagingApp,
        defaultCountryCode,
        logoBase64,
      );
}
