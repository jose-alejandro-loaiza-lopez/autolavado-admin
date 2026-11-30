import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// Formato centralizado de moneda, fechas y duraciones.
class Formatters {
  const Formatters._();

  static final Map<String, NumberFormat> _currencyCache = {};
  static final Map<String, NumberFormat> _numberCache = {};

  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _date = DateFormat('dd/MM/yyyy');

  /// Formatea un monto. Los parámetros permiten usar la moneda configurada por
  /// el negocio sin perder los valores por defecto de la aplicación.
  ///
  /// [symbolOnLeft] permite mostrar `$ 12.500` o `12.500 $` según la
  /// preferencia regional del negocio.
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

    if (!symbolOnLeft) {
      final key = 'number|$effectiveLocale|$effectiveDigits';
      final number = _numberCache.putIfAbsent(
        key,
        () => NumberFormat.decimalPatternDigits(
          locale: effectiveLocale,
          decimalDigits: effectiveDigits,
        ),
      );
      return '${number.format(amount)} $effectiveSymbol';
    }

    final key = '$effectiveLocale|$effectiveSymbol|$effectiveDigits';
    final formatter = _currencyCache.putIfAbsent(
      key,
      () => NumberFormat.currency(
        locale: effectiveLocale,
        symbol: effectiveSymbol,
        decimalDigits: effectiveDigits,
      ),
    );

    return formatter.format(amount);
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
