import '../../domain/entities/business_settings.dart';

/// Traducción entre la configuración del negocio y JSON.
class BusinessSettingsMapper {
  const BusinessSettingsMapper._();

  static BusinessSettings fromJson(Map<String, dynamic> json) {
    const defaults = BusinessSettings();

    return BusinessSettings(
      businessName:
          json['businessName'] as String? ?? defaults.businessName,
      address: json['address'] as String? ?? defaults.address,
      phone: json['phone'] as String? ?? defaults.phone,
      currencySymbol:
          json['currencySymbol'] as String? ?? defaults.currencySymbol,
      currencyLocale:
          json['currencyLocale'] as String? ?? defaults.currencyLocale,
      currencyDecimals:
          (json['currencyDecimals'] as num?)?.toInt() ??
              defaults.currencyDecimals,
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? defaults.taxRate,
      ticketPrefix:
          json['ticketPrefix'] as String? ?? defaults.ticketPrefix,
    );
  }

  static Map<String, dynamic> toJson(BusinessSettings settings) {
    return {
      'businessName': settings.businessName,
      'address': settings.address,
      'phone': settings.phone,
      'currencySymbol': settings.currencySymbol,
      'currencyLocale': settings.currencyLocale,
      'currencyDecimals': settings.currencyDecimals,
      'taxRate': settings.taxRate,
      'ticketPrefix': settings.ticketPrefix,
    };
  }
}
