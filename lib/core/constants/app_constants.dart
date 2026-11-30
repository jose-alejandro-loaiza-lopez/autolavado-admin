/// Valores globales de configuración de la aplicación.
class AppConstants {
  const AppConstants._();

  static const String appName = 'Autolavado Admin';
  static const String appVersion = '1.0.0';

  static const String dbName = 'autolavado_admin.db';
  static const int dbVersion = 1;

  static const String themePreferenceKey = 'themeMode';
  static const String currencySymbol = r'$';

  /// Formatos regionales disponibles en Ajustes. El locale define separadores
  /// de miles, decimales y el orden de la moneda que entiende `intl`.
  static const List<({String locale, String label})> regionalFormats = [
    (locale: 'es_CO', label: 'Colombia (es_CO)'),
    (locale: 'es_MX', label: 'México (es_MX)'),
    (locale: 'es_AR', label: 'Argentina (es_AR)'),
    (locale: 'es_CL', label: 'Chile (es_CL)'),
    (locale: 'es_PE', label: 'Perú (es_PE)'),
    (locale: 'es_EC', label: 'Ecuador (es_EC)'),
    (locale: 'es_VE', label: 'Venezuela (es_VE)'),
    (locale: 'es_UY', label: 'Uruguay (es_UY)'),
    (locale: 'es_PY', label: 'Paraguay (es_PY)'),
    (locale: 'es_BO', label: 'Bolivia (es_BO)'),
    (locale: 'es_CR', label: 'Costa Rica (es_CR)'),
    (locale: 'es_PA', label: 'Panamá (es_PA)'),
    (locale: 'es_DO', label: 'República Dominicana (es_DO)'),
    (locale: 'es_GT', label: 'Guatemala (es_GT)'),
    (locale: 'es_HN', label: 'Honduras (es_HN)'),
    (locale: 'es_SV', label: 'El Salvador (es_SV)'),
    (locale: 'es_NI', label: 'Nicaragua (es_NI)'),
    (locale: 'es_PR', label: 'Puerto Rico (es_PR)'),
    (locale: 'es_ES', label: 'España (es_ES)'),
    (locale: 'en_US', label: 'Estados Unidos (en_US)'),
  ];

  /// Categorías de vehículo iniciales del catálogo de autolavado.
  static const List<String> defaultVehicleCategories = [
    'Moto',
    'Automóvil',
    'Camioneta',
    'SUV',
    'Pickup',
    'Van',
    'Bus',
    'Camión',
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
      name: 'Lavado premium',
      description: 'Exterior, interior, encerado y brillo',
      basePrice: 25000,
      durationMinutes: 90,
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
    (
      name: 'Lavado de tapicería',
      description: 'Limpieza profunda de sillas y alfombras',
      basePrice: 20000,
      durationMinutes: 90,
    ),
    (
      name: 'Encerado',
      description: 'Protección y brillo de la pintura',
      basePrice: 18000,
      durationMinutes: 60,
    ),
    (
      name: 'Polichado',
      description: 'Pulido de pintura y corrección de rayones',
      basePrice: 35000,
      durationMinutes: 120,
    ),
    (
      name: 'Lavado de chasis',
      description: 'Limpieza de bajos y chasis',
      basePrice: 10000,
      durationMinutes: 30,
    ),
    (
      name: 'Lavado de rines',
      description: 'Limpieza profunda de rines y llantas',
      basePrice: 6000,
      durationMinutes: 20,
    ),
    (
      name: 'Desinfección',
      description: 'Desinfección de cabina con ozono',
      basePrice: 15000,
      durationMinutes: 45,
    ),
    (
      name: 'Lavado de vidrios',
      description: 'Limpieza de vidrios y espejos',
      basePrice: 4000,
      durationMinutes: 15,
    ),
  ];
}
