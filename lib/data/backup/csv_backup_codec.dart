import 'package:csv/csv.dart';

import '../../domain/entities/business_settings.dart';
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
  static const String _legacyRecordMarker = '__REG__';

  @override
  BackupFormat get format => BackupFormat.csv;

  @override
  String encode(BackupPayload payload) {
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
        ],
      [
        _categoryMarker,
        'id',
        'name',
        'is_active',
        'sort_order',
      ],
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
      [
        _priceMarker,
        'service_id',
        'category_id',
        'price',
      ],
      for (final price in payload.prices)
        [
          _priceMarker,
          price.serviceId,
          price.categoryId,
          price.price,
        ],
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
      ],
      for (final order in payload.orders)
        [
          _orderMarker,
          order.ticketNumber,
          order.customerName,
          order.plate,
          order.categoryId ?? '',
          order.status.dbValue,
          order.createdAt.toIso8601String(),
          order.startedAt?.toIso8601String() ?? '',
          order.completedAt?.toIso8601String() ?? '',
          order.subtotal,
          order.discount,
          order.tax,
          order.total,
          order.paymentMethod.dbValue,
          order.notes,
        ],
      [
        _itemMarker,
        'ticket_number',
        'service_id',
        'service_name',
        'unit_price',
        'quantity',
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
    final itemsByTicket = <String, List<WashOrderItem>>{};
    final legacyOrders = <WashOrder>[];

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
            itemsByTicket
                .putIfAbsent(parsed.$1, () => [])
                .add(parsed.$2);
          }
        case _legacyRecordMarker:
          if (_isHeader(row, 'vehicle_type_id')) continue;
          final order = _parseLegacyRecord(row, legacyOrders.length + 1);
          if (order != null) legacyOrders.add(order);
      }
    }

    final orders = <WashOrder>[];
    for (final row in orderRows) {
      final ticket = row.length > 1 ? row[1].toString().trim() : '';
      final order = _parseOrder(row, itemsByTicket[ticket] ?? const []);
      if (order != null) orders.add(order);
    }

    return BackupPayload(
      settings: settings,
      categories: categories,
      services: services,
      prices: prices,
      orders: [...orders, ...legacyOrders],
    );
  }

  /// Convierte un registro del respaldo antiguo de parqueadero en una orden
  /// completada, para conservar el historial al migrar de aplicación.
  WashOrder? _parseLegacyRecord(List<Object?> row, int index) {
    if (row.length < 8) return null;

    final customerName = row[3].toString().trim();
    final plate = row[2].toString().trim().toUpperCase();
    final checkIn = DateTime.tryParse(row[5].toString());
    if (checkIn == null || (customerName.isEmpty && plate.isEmpty)) {
      return null;
    }

    final checkOut = DateTime.tryParse(row[6].toString());
    final total = double.tryParse(row[7].toString()) ?? 0;

    return WashOrder(
      ticketNumber: 'LEG-${checkIn.millisecondsSinceEpoch}-$index',
      customerName: customerName,
      plate: plate,
      status: OrderStatus.completed,
      createdAt: checkIn,
      startedAt: checkIn,
      completedAt: checkOut ?? checkIn,
      subtotal: total,
      total: total,
      notes: 'Importado de parqueadero',
      items: [
        WashOrderItem(
          serviceName: 'Registro de parqueadero',
          unitPrice: total,
        ),
      ],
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
      currencyDecimals: int.tryParse(row[6].toString()) ??
          defaults.currencyDecimals,
      taxRate: double.tryParse(row[7].toString()) ?? defaults.taxRate,
      ticketPrefix: _text(row[8], defaults.ticketPrefix),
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

  WashOrder? _parseOrder(
    List<Object?> row,
    List<WashOrderItem> items,
  ) {
    if (row.length < 15) return null;
    final ticket = row[1].toString().trim();
    final createdAt = DateTime.tryParse(row[6].toString());
    if (ticket.isEmpty || createdAt == null) return null;

    final categoryId = int.tryParse(row[4].toString());
    final startedAt = DateTime.tryParse(row[7].toString());
    final completedAt = DateTime.tryParse(row[8].toString());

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
    return (
      ticket,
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
}
