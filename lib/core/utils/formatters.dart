import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// Formato centralizado de moneda, fechas y duraciones.
class Formatters {
  const Formatters._();

  static final Map<String, NumberFormat> _numberCache = {};

  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _date = DateFormat('dd/MM/yyyy');

  /// Formatea un monto. Los parámetros permiten usar la moneda configurada por
  /// el negocio sin perder los valores por defecto de la aplicación.
  ///
  /// [symbolOnLeft] permite mostrar `$12.500` o `12.500$` según la preferencia
  /// del negocio. El locale solo aporta los separadores y los decimales.
  ///
  /// `intl` no incluye datos numéricos para `es_CO` (ni para la mayoría de
  /// locales de Latinoamérica) y los resuelve con el patrón de `es` (España),
  /// que ubica el símbolo a la derecha. Es un vacío conocido del paquete:
  /// https://github.com/dart-lang/i18n/issues/854. Por eso la posición se
  /// aplica explícitamente y no se usa `NumberFormat.currency`.
  static String currency(
    double amount, {
    String? symbol,
    String? locale,
    int? decimalDigits,
    bool symbolOnLeft = true,
  }) {
    final effectiveSymbol = symbol ?? AppConstants.currencySymbol;
    final effectiveLocale = locale ?? 'es_CO';
    final effectiveDigits = decimalDigits ?? 0;

    final number = _decimalFormat(effectiveLocale, effectiveDigits)
        .format(amount);
    if (effectiveSymbol.isEmpty) return number;

    return symbolOnLeft
        ? '$effectiveSymbol$number'
        : '$number$effectiveSymbol';
  }

  static NumberFormat _decimalFormat(String locale, int decimalDigits) {
    final key = 'number|$locale|$decimalDigits';
    return _numberCache.putIfAbsent(
      key,
      () => NumberFormat.decimalPatternDigits(
        locale: locale,
        decimalDigits: decimalDigits,
      ),
    );
  }

  static String dateTime(DateTime date) => _dateTime.format(date);

  static String date(DateTime date) => _date.format(date);

  static String duration(Duration duration) {
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    final parts = <String>[];
    if (days > 0) parts.add('${days}d');
    if (hours > 0) parts.add('${hours}h');
    if (minutes > 0) parts.add('${minutes}m');
    if (seconds > 0 || parts.isEmpty) parts.add('${seconds}s');

    return parts.join(' ');
  }

  static String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
