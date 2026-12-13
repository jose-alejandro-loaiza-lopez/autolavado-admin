import 'dart:convert';

import '../../core/error/app_exception.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/messaging_app.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/service.dart';
import '../../domain/entities/service_price.dart';
import '../../domain/entities/vehicle_category.dart';
import '../../domain/entities/wash_order.dart';
import '../../domain/entities/wash_order_item.dart';
import '../../domain/services/backup_codec.dart';

/// Codificador JSON de respaldos.
///
/// Conserva los tipos nativos (números, booleanos y nulos) y permite versionar
/// el esquema con [schemaVersion].
class JsonBackupCodec implements BackupCodec {
  const JsonBackupCodec();

  /// Versión del esquema de respaldo.
  static const int schemaVersion = 2;

  /// Marca que identifica un archivo de respaldo de la aplicación.
  static const String formatMarker = 'autolavado_admin_backup';

  static const JsonEncoder _encoder = JsonEncoder.withIndent('  ');

  @override
  BackupFormat get format => BackupFormat.json;

  @override
  String encode(BackupPayload payload, {bool compact = false}) {
    final map = _toMap(payload);
    return compact ? jsonEncode(map) : _encoder.convert(map);
  }

  /// Representación JSON-ready del respaldo, sin convertirlo a texto.
  ///
  /// Permite codificar en un isolate sin mover la lógica de negocio.
  Map<String, dynamic> _toMap(BackupPayload payload) {
    return {
      'format': formatMarker,
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      if (payload.settings != null)
        'settings': {
          'businessName': payload.settings!.businessName,
          'address': payload.settings!.address,
          'phone': payload.settings!.phone,
          'currencySymbol': payload.settings!.currencySymbol,
          'currencyLocale': payload.settings!.currencyLocale,
          'currencyDecimals': payload.settings!.currencyDecimals,
          'currencySymbolOnLeft': payload.settings!.currencySymbolOnLeft,
          'taxRate': payload.settings!.taxRate,
          'ticketPrefix': payload.settings!.ticketPrefix,
          'messagingApp': payload.settings!.messagingApp.dbValue,
          'defaultCountryCode': payload.settings!.defaultCountryCode,
          'logoBase64': payload.settings!.logoBase64,
        },
      'categories': [
        for (final category in payload.categories)
          {
            'id': category.id,
            'name': category.name,
            'isActive': category.isActive,
            'sortOrder': category.sortOrder,
          },
      ],
      'services': [
        for (final service in payload.services)
          {
            'id': service.id,
            'name': service.name,
            'description': service.description,
            'basePrice': service.basePrice,
            'durationMinutes': service.durationMinutes,
            'isActive': service.isActive,
            'sortOrder': service.sortOrder,
            'colorValue': service.colorValue,
          },
      ],
      'prices': [
        for (final price in payload.prices)
          {
            'serviceId': price.serviceId,
            'categoryId': price.categoryId,
            'price': price.price,
          },
      ],
      'orders': [
        for (final order in payload.orders)
          {
            'ticketNumber': order.ticketNumber,
            'customerName': order.customerName,
            'customerPhone': order.customerPhone,
            'customerId': order.customerId,
            'plate': order.plate,
            'categoryId': order.categoryId,
            'status': order.status.dbValue,
            'createdAt': order.createdAt.toUtc().toIso8601String(),
            'startedAt': order.startedAt?.toUtc().toIso8601String(),
            'completedAt': order.completedAt?.toUtc().toIso8601String(),
            'subtotal': order.subtotal,
            'discount': order.discount,
            'tax': order.tax,
            'total': order.total,
            'paymentMethod': order.paymentMethod.dbValue,
            'notes': order.notes,
            'items': [
              for (final item in order.items)
                {
                  'serviceId': item.serviceId,
                  'serviceName': item.serviceName,
                  'unitPrice': item.unitPrice,
                  'quantity': item.quantity,
                },
            ],
          },
      ],
    };
  }

  @override
  BackupPayload decode(String content) {
    final Object? decoded;
    try {
      decoded = jsonDecode(content.replaceFirst('\uFEFF', ''));
    } on FormatException {
      throw const BackupException('El archivo no contiene un JSON válido');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupException(
        'El respaldo no tiene la estructura esperada',
      );
    }

    final format = _string(decoded['format']);
    if (format != null && format != formatMarker) {
      throw const BackupException(
        'El archivo no corresponde a un respaldo de esta aplicación',
      );
    }
    final version = _int(decoded['schemaVersion']);
    if (version != null && version > schemaVersion) {
      throw const BackupException(
        'El respaldo fue creado por una versión más reciente de la aplicación',
      );
    }

    return BackupPayload(
      settings: _parseSettings(decoded['settings']),
      categories: _parseList(decoded['categories'], _parseCategory),
      services: _parseList(decoded['services'], _parseService),
      prices: _parseList(decoded['prices'], _parsePrice),
      orders: _parseList(decoded['orders'], _parseOrder),
    );
  }

  List<T> _parseList<T>(Object? rows, T? Function(Object?) parse) {
    if (rows is! List) return const [];
    final result = <T>[];
    for (final row in rows) {
      final parsed = parse(row);
      if (parsed != null) result.add(parsed);
    }
    return result;
  }

  BusinessSettings? _parseSettings(Object? row) {
    if (row is! Map) return null;
    const defaults = BusinessSettings();
    return BusinessSettings(
      businessName: _string(row['businessName']) ?? defaults.businessName,
      address: _string(row['address']) ?? defaults.address,
      phone: _string(row['phone']) ?? defaults.phone,
      currencySymbol: _string(row['currencySymbol']) ?? defaults.currencySymbol,
      currencyLocale: _string(row['currencyLocale']) ?? defaults.currencyLocale,
      currencyDecimals:
          _int(row['currencyDecimals']) ?? defaults.currencyDecimals,
      currencySymbolOnLeft: _bool(row['currencySymbolOnLeft'], fallback: true),
      taxRate: _double(row['taxRate']) ?? defaults.taxRate,
      ticketPrefix: _string(row['ticketPrefix']) ?? defaults.ticketPrefix,
      messagingApp: MessagingApp.fromDb(_string(row['messagingApp'])),
      defaultCountryCode:
          _string(row['defaultCountryCode']) ?? defaults.defaultCountryCode,
      logoBase64: _string(row['logoBase64']) ?? defaults.logoBase64,
    );
  }

  VehicleCategory? _parseCategory(Object? row) {
    if (row is! Map) return null;
    final name = _string(row['name'])?.trim();
    if (name == null || name.isEmpty) return null;
    return VehicleCategory(
      id: _int(row['id']),
      name: name,
      isActive: _bool(row['isActive'], fallback: true),
      sortOrder: _int(row['sortOrder']) ?? 0,
    );
  }

  Service? _parseService(Object? row) {
    if (row is! Map) return null;
    final name = _string(row['name'])?.trim();
    final basePrice = _double(row['basePrice']);
    if (name == null || name.isEmpty || basePrice == null) return null;
    return Service(
      id: _int(row['id']),
      name: name,
      description: _string(row['description']) ?? '',
      basePrice: basePrice,
      durationMinutes: _int(row['durationMinutes']) ?? 30,
      isActive: _bool(row['isActive'], fallback: true),
      sortOrder: _int(row['sortOrder']) ?? 0,
      colorValue: _int(row['colorValue']),
    );
  }

  ServicePrice? _parsePrice(Object? row) {
    if (row is! Map) return null;
    final serviceId = _int(row['serviceId']);
    final categoryId = _int(row['categoryId']);
    final price = _double(row['price']);
    if (serviceId == null || categoryId == null || price == null) return null;
    return ServicePrice(
      serviceId: serviceId,
      categoryId: categoryId,
      price: price,
    );
  }

  WashOrder? _parseOrder(Object? row) {
    if (row is! Map) return null;
    final ticket = _string(row['ticketNumber'])?.trim();
    final createdAt = _date(row['createdAt']);
    if (ticket == null || ticket.isEmpty || createdAt == null) return null;

    final items = <WashOrderItem>[];
    final itemRows = row['items'];
    if (itemRows is List) {
      for (final itemRow in itemRows) {
        if (itemRow is! Map) continue;
        final serviceName = _string(itemRow['serviceName'])?.trim();
        final unitPrice = _double(itemRow['unitPrice']);
        if (serviceName == null || serviceName.isEmpty || unitPrice == null) {
          continue;
        }
        items.add(
          WashOrderItem(
            serviceId: _int(itemRow['serviceId']),
            serviceName: serviceName,
            unitPrice: unitPrice,
            quantity: _int(itemRow['quantity']) ?? 1,
          ),
        );
      }
    }

    return WashOrder(
      ticketNumber: ticket,
      customerName: _string(row['customerName']) ?? '',
      customerPhone: _string(row['customerPhone']) ?? '',
      customerId: _string(row['customerId']) ?? '',
      plate: _string(row['plate']) ?? '',
      categoryId: _int(row['categoryId']),
      status: OrderStatus.fromDb(_string(row['status'])),
      createdAt: createdAt,
      startedAt: _date(row['startedAt']),
      completedAt: _date(row['completedAt']),
      subtotal: _double(row['subtotal']) ?? 0,
      discount: _double(row['discount']) ?? 0,
      tax: _double(row['tax']) ?? 0,
      total: _double(row['total']) ?? 0,
      paymentMethod: PaymentMethod.fromDb(_string(row['paymentMethod'])),
      notes: _string(row['notes']) ?? '',
      items: items,
    );
  }

  static String? _string(Object? value) => value is String ? value : null;

  static bool _bool(Object? value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return fallback;
  }

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static DateTime? _date(Object? value) {
    final raw = _string(value)?.trim();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }
}
