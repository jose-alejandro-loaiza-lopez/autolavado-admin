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
