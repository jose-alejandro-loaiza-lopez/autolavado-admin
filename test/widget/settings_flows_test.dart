import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:autolavado_admin/app.dart';
import 'package:autolavado_admin/domain/entities/service.dart';
import 'package:autolavado_admin/domain/entities/vehicle_category.dart';
import 'package:autolavado_admin/presentation/controllers/theme_controller.dart';

import '../support/test_harness.dart';

Future<void> _pumpApp(WidgetTester tester, TestHarness harness) async {
  final themeController = ThemeController(harness.theme);
  await tester.pumpWidget(
    AutolavadoApp(
      dependencies: harness.dependencies,
      themeController: themeController,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openSettingsSection(
  WidgetTester tester,
  String section,
) async {
  await tester.tap(find.text('Ajustes'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(section));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('edita el precio de una categoría sin errores', (tester) async {
    final harness = TestHarness(
      categories: const [
        VehicleCategory(id: 1, name: 'Automóvil'),
      ],
      services: const [
        Service(id: 1, name: 'Lavado básico', basePrice: 8000),
      ],
    );
    await _pumpApp(tester, harness);

    await _openSettingsSection(tester, 'Servicios');
    await tester.tap(find.byTooltip('Precios por categoría'));
    await tester.pumpAndSettle();

    expect(find.text('Precios · Lavado básico'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '9500');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('9.500'), findsOneWidget);
  });

  testWidgets('edita un servicio sin errores', (tester) async {
    final harness = TestHarness(
      services: const [
        Service(id: 1, name: 'Lavado básico', basePrice: 8000),
      ],
    );
    await _pumpApp(tester, harness);

    await _openSettingsSection(tester, 'Servicios');
    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    expect(find.text('Editar servicio'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(2), '9500');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('9.500'), findsOneWidget);
  });

  testWidgets('edita una categoría sin errores', (tester) async {
    final harness = TestHarness(
      categories: const [
        VehicleCategory(id: 1, name: 'Automóvil'),
      ],
    );
    await _pumpApp(tester, harness);

    await _openSettingsSection(tester, 'Categorías de vehículo');
    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    expect(find.text('Editar categoría'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Camioneta');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Camioneta'), findsOneWidget);
  });

  testWidgets('reordena los servicios arrastrando el ícono', (tester) async {
    final harness = TestHarness(
      services: const [
        Service(id: 1, name: 'Lavado básico', basePrice: 8000),
        Service(id: 2, name: 'Lavado completo', basePrice: 15000, sortOrder: 1),
      ],
    );
    await _pumpApp(tester, harness);

    await _openSettingsSection(tester, 'Servicios');

    final firstCard = find.text('Lavado básico');
    final secondCard = find.text('Lavado completo');
    final initialTop = tester.getTopLeft(firstCard).dy;
    expect(initialTop, lessThan(tester.getTopLeft(secondCard).dy));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_indicator).first),
    );
    await tester.pump();
    for (var step = 0; step < 6; step++) {
      await gesture.moveBy(const Offset(0, 25));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(firstCard).dy,
      greaterThan(tester.getTopLeft(secondCard).dy),
    );
    final saved = {
      for (final service in harness.services.services) service.name:
          service.sortOrder,
    };
    expect(saved, {'Lavado completo': 0, 'Lavado básico': 1});
  });

  testWidgets('guarda los datos del negocio sin errores', (tester) async {
    final harness = TestHarness();
    await _pumpApp(tester, harness);

    await _openSettingsSection(tester, 'Datos del negocio');

    await tester.enterText(
      find.byType(TextFormField).first,
      'Autolavado El Brillo',
    );

    final saveButton = find.text('Guardar cambios');
    await tester.scrollUntilVisible(
      saveButton,
      400,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(saveButton);
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Configuración guardada'), findsOneWidget);
  });
}
