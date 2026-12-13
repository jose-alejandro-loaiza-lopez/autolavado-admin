import 'package:csv/csv.dart';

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

/// Codificador CSV legible de respaldos.
///
/// Usa secciones marcadas en la primera columna para representar la
/// configuración, el catálogo y las órdenes con sus ítems.
class CsvBackupCodec implements BackupCodec {
  const CsvBackupCodec();

  static final Csv _csv = Csv();

  static const String _configMarker = '__CONFIG__';
  static const String _categoryMarker = '__CATEGORIA__';
  static const String _serviceMarker = '__SERVICIO__';
  static const String _priceMarker = '__PRECIO__';
  static const String _orderMarker = '__ORDEN__';
  static const String _itemMarker = '__ITEM__';

  @override
  BackupFormat get format => BackupFormat.csv;

  @override
  String encode(BackupPayload payload, {bool compact = false}) {
    final settings = payload.settings;
    final rows = <List<Object?>>[
      [
        _configMarker,
        'business_name',
        'address',
        'phone',
        'currency_symbol',
        'currency_locale',
        'currency_decimals',
        'tax_rate',
        'ticket_prefix',
        'currency_symbol_on_left',
        'messaging_app',
        'default_country_code',
        'logo_base64',
      ],
      if (settings != null)
        [
          _configMarker,
          settings.businessName,
          settings.address,
          settings.phone,
          settings.currencySymbol,
          settings.currencyLocale,
          settings.currencyDecimals,
          settings.taxRate,
          settings.ticketPrefix,
          settings.currencySymbolOnLeft ? 1 : 0,
          settings.messagingApp.dbValue,
          settings.defaultCountryCode,
          settings.logoBase64,
        ],
      [_categoryMarker, 'id', 'name', 'is_active', 'sort_order'],
      for (final category in payload.categories)
        [
          _categoryMarker,
          category.id,
          category.name,
          category.isActive ? 1 : 0,
          category.sortOrder,
        ],
      [
        _serviceMarker,
        'id',
        'name',
        'description',
        'base_price',
        'duration_minutes',
        'is_active',
        'sort_order',
        'color_value',
      ],
      for (final service in payload.services)
        [
          _serviceMarker,
          service.id,
          service.name,
          service.description,
          service.basePrice,
          service.durationMinutes,
          service.isActive ? 1 : 0,
          service.sortOrder,
          service.colorValue ?? '',
        ],
      [_priceMarker, 'service_id', 'category_id', 'price'],
      for (final price in payload.prices)
        [_priceMarker, price.serviceId, price.categoryId, price.price],
      [
        _orderMarker,
        'ticket_number',
        'customer_name',
        'plate',
        'category_id',
        'status',
        'created_at',
        'started_at',
        'completed_at',
        'subtotal',
        'discount',
        'tax',
        'total',
        'payment_method',
        'notes',
        'customer_phone',
        'customer_id',
      ],
      for (final order in payload.orders)
        [
          _orderMarker,
          order.ticketNumber,
          order.customerName,
          order.plate,
          order.categoryId ?? '',
          order.status.dbValue,
          order.createdAt.toUtc().toIso8601String(),
          order.startedAt?.toUtc().toIso8601String() ?? '',
          order.completedAt?.toUtc().toIso8601String() ?? '',
          order.subtotal,
          order.discount,
          order.tax,
          order.total,
          order.paymentMethod.dbValue,
          order.notes,
          order.customerPhone,
          order.customerId,
        ],
      [
        _itemMarker,
        'ticket_number',
        'service_id',
        'service_name',
        'unit_price',
        'quantity',
        'created_at',
      ],
      for (final order in payload.orders)
        for (final item in order.items)
          [
            _itemMarker,
            order.ticketNumber,
            item.serviceId ?? '',
            item.serviceName,
            item.unitPrice,
            item.quantity,
            order.createdAt.toUtc().toIso8601String(),
          ],
    ];

    return _csv.encode(rows);
  }

  @override
  BackupPayload decode(String content) {
    final rows = _csv.decode(content);

    BusinessSettings? settings;
    final categories = <VehicleCategory>[];
    final services = <Service>[];
    final prices = <ServicePrice>[];
    final orderRows = <List<Object?>>[];
    final itemsByKey = <String, List<WashOrderItem>>{};

    for (final row in rows) {
      if (row.isEmpty) continue;
      final marker = row[0].toString();

      switch (marker) {
        case _configMarker:
          if (_isConfigHeader(row)) continue;
          settings = _parseSettings(row);
        case _categoryMarker:
          if (_isHeader(row, 'id')) continue;
          final category = _parseCategory(row);
          if (category != null) categories.add(category);
        case _serviceMarker:
          if (_isHeader(row, 'id')) continue;
          final service = _parseService(row);
          if (service != null) services.add(service);
        case _priceMarker:
          if (_isHeader(row, 'service_id')) continue;
          final price = _parsePrice(row);
          if (price != null) prices.add(price);
        case _orderMarker:
          if (_isHeader(row, 'ticket_number')) continue;
          orderRows.add(row);
        case _itemMarker:
          if (_isHeader(row, 'ticket_number')) continue;
          final parsed = _parseItem(row);
          if (parsed != null) {
            itemsByKey.putIfAbsent(parsed.$1, () => []).add(parsed.$2);
          }
      }
    }

    final ticketCounts = <String, int>{};
    for (final row in orderRows) {
      final ticket = row.length > 1 ? row[1].toString().trim() : '';
      ticketCounts[ticket] = (ticketCounts[ticket] ?? 0) + 1;
    }

    final orders = <WashOrder>[];
    for (final row in orderRows) {
      final ticket = row.length > 1 ? row[1].toString().trim() : '';
      final createdAt = row.length > 6
          ? DateTime.tryParse(row[6].toString())
          : null;
      final datedKey = createdAt == null
          ? null
          : '$ticket|${createdAt.toUtc().toIso8601String()}';
      final items = itemsByKey[datedKey] ??
          ((ticketCounts[ticket] ?? 0) > 1
              ? const <WashOrderItem>[]
              : itemsByKey[ticket] ?? const <WashOrderItem>[]);
      final order = _parseOrder(row, items);
      if (order != null) orders.add(order);
    }

    return BackupPayload(
      settings: settings,
      categories: categories,
      services: services,
      prices: prices,
      orders: orders,
    );
  }

  bool _isConfigHeader(List<Object?> row) =>
      row.length > 1 && row[1].toString() == 'business_name';

  bool _isHeader(List<Object?> row, String firstColumn) =>
      row.length > 1 && row[1].toString() == firstColumn;

  BusinessSettings? _parseSettings(List<Object?> row) {
    if (row.length < 9) return null;
    const defaults = BusinessSettings();
    return BusinessSettings(
      businessName: _text(row[1], defaults.businessName),
      address: row[2].toString(),
      phone: row[3].toString(),
      currencySymbol: _text(row[4], defaults.currencySymbol),
      currencyLocale: _text(row[5], defaults.currencyLocale),
      currencyDecimals:
          int.tryParse(row[6].toString()) ?? defaults.currencyDecimals,
      taxRate: double.tryParse(row[7].toString()) ?? defaults.taxRate,
      ticketPrefix: _text(row[8], defaults.ticketPrefix),
      currencySymbolOnLeft: row.length > 9 ? row[9].toString() != '0' : true,
      messagingApp: MessagingApp.fromDb(
        row.length > 10 ? row[10].toString() : null,
      ),
      defaultCountryCode: row.length > 11
          ? _text(row[11], defaults.defaultCountryCode)
          : defaults.defaultCountryCode,
      logoBase64: row.length > 12 ? row[12].toString() : defaults.logoBase64,
    );
  }

  VehicleCategory? _parseCategory(List<Object?> row) {
    if (row.length < 5) return null;
    final name = row[2].toString().trim();
    if (name.isEmpty) return null;
    return VehicleCategory(
      id: int.tryParse(row[1].toString()),
      name: name,
      isActive: row[3].toString() == '1',
      sortOrder: int.tryParse(row[4].toString()) ?? 0,
    );
  }

  Service? _parseService(List<Object?> row) {
    if (row.length < 9) return null;
    final name = row[2].toString().trim();
    final basePrice = double.tryParse(row[4].toString());
    if (name.isEmpty || basePrice == null) return null;
    return Service(
      id: int.tryParse(row[1].toString()),
      name: name,
      description: row[3].toString(),
      basePrice: basePrice,
      durationMinutes: int.tryParse(row[5].toString()) ?? 30,
      isActive: row[6].toString() == '1',
      sortOrder: int.tryParse(row[7].toString()) ?? 0,
      colorValue: int.tryParse(row[8].toString()),
    );
  }

  ServicePrice? _parsePrice(List<Object?> row) {
    if (row.length < 4) return null;
    final serviceId = int.tryParse(row[1].toString());
    final categoryId = int.tryParse(row[2].toString());
    final price = double.tryParse(row[3].toString());
    if (serviceId == null || categoryId == null || price == null) return null;
    return ServicePrice(
      serviceId: serviceId,
      categoryId: categoryId,
      price: price,
    );
  }

  WashOrder? _parseOrder(List<Object?> row, List<WashOrderItem> items) {
    if (row.length < 15) return null;
    final ticket = row[1].toString().trim();
    final createdAt = _date(row[6].toString());
    if (ticket.isEmpty || createdAt == null) return null;

    final categoryId = int.tryParse(row[4].toString());
    final startedAt = _date(row[7].toString());
    final completedAt = _date(row[8].toString());

    return WashOrder(
      ticketNumber: ticket,
      customerName: row[2].toString(),
      plate: row[3].toString(),
      categoryId: categoryId,
      status: OrderStatus.fromDb(row[5].toString()),
      createdAt: createdAt,
      startedAt: startedAt,
      completedAt: completedAt,
      subtotal: double.tryParse(row[9].toString()) ?? 0,
      discount: double.tryParse(row[10].toString()) ?? 0,
      tax: double.tryParse(row[11].toString()) ?? 0,
      total: double.tryParse(row[12].toString()) ?? 0,
      paymentMethod: PaymentMethod.fromDb(row[13].toString()),
      notes: row[14].toString(),
      customerPhone: row.length > 15 ? row[15].toString() : '',
      customerId: row.length > 16 ? row[16].toString() : '',
      items: items,
    );
  }

  (String, WashOrderItem)? _parseItem(List<Object?> row) {
    if (row.length < 6) return null;
    final ticket = row[1].toString().trim();
    final serviceName = row[3].toString().trim();
    final unitPrice = double.tryParse(row[4].toString());
    if (ticket.isEmpty || serviceName.isEmpty || unitPrice == null) {
      return null;
    }
    final createdAt = row.length > 6
        ? _date(row[6].toString())
        : null;
    final key = createdAt == null
        ? ticket
        : '$ticket|${createdAt.toUtc().toIso8601String()}';
    return (
      key,
      WashOrderItem(
        serviceId: int.tryParse(row[2].toString()),
        serviceName: serviceName,
        unitPrice: unitPrice,
        quantity: int.tryParse(row[5].toString()) ?? 1,
      ),
    );
  }

  String _text(Object? value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  DateTime? _date(String value) {
    final parsed = DateTime.tryParse(value.trim());
    return parsed?.toLocal();
  }
}
