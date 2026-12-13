import '../../core/error/app_exception.dart';
import '../entities/business_settings.dart';
import '../entities/service.dart';
import '../entities/service_price.dart';
import '../entities/vehicle_category.dart';
import '../entities/wash_order.dart';

/// Formatos de archivo de respaldo soportados.
enum BackupFormat {
  json('json', 'JSON'),
  csv('csv', 'CSV');

  const BackupFormat(this.extension, this.label);

  /// Extensión del archivo (sin punto).
  final String extension;

  /// Nombre para mostrar en la interfaz.
  final String label;
}

/// Formato serializado de un respaldo.
///
/// Incluye la configuración del negocio, el catálogo y las órdenes para que el
/// respaldo sea suficiente para restaurar la aplicación completa.
class BackupPayload {
  const BackupPayload({
    this.settings,
    this.categories = const [],
    this.services = const [],
    this.prices = const [],
    this.orders = const [],
  });

  final BusinessSettings? settings;
  final List<VehicleCategory> categories;
  final List<Service> services;
  final List<ServicePrice> prices;
  final List<WashOrder> orders;

  bool get isEmpty =>
      settings == null &&
      categories.isEmpty &&
      services.isEmpty &&
      prices.isEmpty &&
      orders.isEmpty;
}

/// Contrato de codificación/decodificación de respaldos.
///
/// Patrón Adapter: el dominio define el formato lógico y la capa de datos lo
/// materializa en JSON o CSV sin que los casos de uso cambien.
abstract interface class BackupCodec {
  BackupFormat get format;

  /// Codifica el respaldo.
  ///
  /// [compact] evita el formateo con sangría (solo aplica a JSON) para reducir
  /// el tamaño y el tiempo de codificación de los respaldos automáticos.
  String encode(BackupPayload payload, {bool compact = false});

  BackupPayload decode(String content);
}

/// Registro de codecs disponibles.
///
/// Patrón Registry: resuelve el codec por formato al exportar y detecta el
/// formato del contenido al importar. Los archivos que no son JSON se tratan
/// como CSV.
class BackupCodecRegistry {
  BackupCodecRegistry(List<BackupCodec> codecs)
    : _codecs = {for (final codec in codecs) codec.format: codec};

  final Map<BackupFormat, BackupCodec> _codecs;

  BackupCodec forFormat(BackupFormat format) {
    final codec = _codecs[format];
    if (codec == null) {
      throw const BackupException('Formato de respaldo no soportado');
    }
    return codec;
  }

  BackupCodec detect(String content) {
    final trimmed = content.replaceFirst('\uFEFF', '').trimLeft();
    return trimmed.startsWith('{')
        ? forFormat(BackupFormat.json)
        : forFormat(BackupFormat.csv);
  }
}
