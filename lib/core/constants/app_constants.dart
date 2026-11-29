/// Valores globales de configuración de la aplicación.
class AppConstants {
  const AppConstants._();

  static const String appName = 'Autolavado Admin';
  static const String appVersion = '1.0.0';

  static const String dbName = 'autolavado_admin.db';
  static const int dbVersion = 5;

  static const String themePreferenceKey = 'themeMode';
  static const String currencySymbol = r'$';

  /// Categorías de vehículo iniciales del catálogo de autolavado.
  static const List<String> defaultVehicleCategories = [
    'Moto',
    'Automóvil',
    'Camioneta',
  ];

  /// Servicios iniciales. El negocio puede editarlos o eliminarlos.
  static const List<
      ({
        String name,
        String description,
        double basePrice,
        int durationMinutes,
      })> defaultServices = [
    (
      name: 'Lavado básico',
      description: 'Lavado exterior y secado',
      basePrice: 8000,
      durationMinutes: 30,
    ),
    (
      name: 'Lavado completo',
      description: 'Exterior, aspirado y brillo',
      basePrice: 15000,
      durationMinutes: 60,
    ),
    (
      name: 'Aspirado',
      description: 'Aspirado interior de tapicería',
      basePrice: 5000,
      durationMinutes: 20,
    ),
    (
      name: 'Lavado de motor',
      description: 'Desengrase y limpieza de motor',
      basePrice: 12000,
      durationMinutes: 40,
    ),
  ];
}
