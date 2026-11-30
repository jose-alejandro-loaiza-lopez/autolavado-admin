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

TestHarness _harness() {
  return TestHarness(
    categories: const [VehicleCategory(id: 1, name: 'Automóvil')],
    services: const [
      Service(id: 1, name: 'Lavado básico', basePrice: 8000),
    ],
  );
}

void main() {
  testWidgets('crea una orden con celular y muestra el recibo', (tester) async {
    final harness = _harness();
    await _pumpApp(tester, harness);

    await tester.tap(find.text('Nueva orden'));
    await tester.pumpAndSettle();

    expect(find.text('Nombre del cliente *'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana Pérez');
    await tester.enterText(find.byType(TextFormField).at(1), '3001234567');

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Crear orden'));
    await tester.pumpAndSettle();

    expect(find.text('Ticket de ingreso'), findsWidgets);
    expect(find.byType(SelectionArea), findsOneWidget);
    expect(find.text('Ana Pérez'), findsWidgets);
    expect(find.text('+573001234567'), findsOneWidget);
    expect(find.text('Enviar por WhatsApp'), findsOneWidget);
    expect(harness.washOrders.orders.single.customerPhone, '+573001234567');
  });

  testWidgets('solo exige el nombre del cliente', (tester) async {
    final harness = _harness();
    await _pumpApp(tester, harness);

    await tester.tap(find.text('Nueva orden'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Crear orden'));
    await tester.pumpAndSettle();

    expect(find.text('Ingrese el nombre del cliente'), findsOneWidget);
    expect(harness.washOrders.orders, isEmpty);
  });
}
