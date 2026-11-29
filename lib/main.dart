import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/di/app_dependencies.dart';
import 'presentation/controllers/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dependencies = AppDependencies.production();
  final themeController = ThemeController(dependencies.themeRepository);
  await themeController.initialize();

  runApp(
    AutolavadoApp(
      dependencies: dependencies,
      themeController: themeController,
    ),
  );
}
