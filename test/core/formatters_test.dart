import 'package:flutter_test/flutter_test.dart';
import 'package:autolavado_admin/core/utils/formatters.dart';

void main() {
  group('Formatters.duration', () {
    test('muestra solo segundos cuando es menor a un minuto', () {
      expect(Formatters.duration(const Duration(seconds: 0)), '0s');
      expect(Formatters.duration(const Duration(seconds: 45)), '45s');
    });

    test('compone minutos y segundos', () {
      expect(Formatters.duration(const Duration(seconds: 65)), '1m 5s');
    });

    test('compone días, horas, minutos y segundos', () {
      expect(
        Formatters.duration(
          const Duration(days: 1, hours: 2, minutes: 3, seconds: 4),
        ),
        '1d 2h 3m 4s',
      );
    });

    test('omite las unidades en cero', () {
      expect(Formatters.duration(const Duration(hours: 2)), '2h');
    });
  });

  group('Formatters de fecha', () {
    test('formatea fecha corta', () {
      expect(Formatters.date(DateTime(2026, 1, 5)), '05/01/2026');
    });

    test('formatea fecha y hora', () {
      expect(
        Formatters.dateTime(DateTime(2026, 1, 5, 9, 7)),
        '05/01/2026 09:07',
      );
    });
  });

  test('formatea moneda sin decimales', () {
    final formatted = Formatters.currency(5000);
    expect(formatted, contains('5.000'));
    expect(formatted, isNot(contains(',00')));
  });

  test('permite colocar el símbolo a la derecha', () {
    final formatted = Formatters.currency(
      12500,
      symbol: r'$',
      locale: 'es_CO',
      symbolOnLeft: false,
    );

    expect(formatted, '12.500\$');
  });

  test('coloca el símbolo a la izquierda aunque el locale lo ponga a la '
      'derecha', () {
    final formatted = Formatters.currency(12500, symbol: r'$', locale: 'es_CO');

    expect(formatted, r'$12.500');
    expect(formatted.indexOf(r'$'), 0);
  });

  test('respeta los separadores del locale aunque el símbolo esté pegado', () {
    final formatted = Formatters.currency(
      12500,
      symbol: r'$',
      locale: 'en_US',
      symbolOnLeft: true,
    );

    expect(formatted, r'$12,500');
  });

  test('interpreta montos con separadores regionales', () {
    expect(Formatters.parseDecimal('10,5', locale: 'es_CO'), 10.5);
    expect(Formatters.parseDecimal('10.500', locale: 'es_CO'), 10500);
    expect(Formatters.parseDecimal('10,500.25', locale: 'en_US'), 10500.25);
    expect(Formatters.parseDecimal('', locale: 'es_CO'), isNull);
    expect(Formatters.parseDecimal('abc', locale: 'es_CO'), isNull);
  });
}
