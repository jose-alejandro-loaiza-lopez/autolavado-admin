import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/di/app_scope.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/messaging_app.dart';
import '../../domain/entities/wash_order.dart';

/// Recibo de una orden de lavado.
///
/// Se muestra al crear la orden (para que el cliente reclame el vehículo) y al
/// cobrar (como comprobante de pago). Incluye un botón para enviar el resumen
/// por la aplicación de mensajería configurada en Ajustes.
class OrderReceiptScreen extends StatefulWidget {
  const OrderReceiptScreen({super.key, required this.order});

  final WashOrder order;

  @override
  State<OrderReceiptScreen> createState() => _OrderReceiptScreenState();
}

class _OrderReceiptScreenState extends State<OrderReceiptScreen> {
  BusinessSettings? _settings;
  bool _initialized = false;
  bool _isSending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final dependencies = AppScope.of(context);
    final settings = await dependencies.getBusinessSettings();
    if (!mounted) return;
    setState(() => _settings = settings);
  }

  String _money(double amount) {
    final settings = _settings ?? const BusinessSettings();
    return Formatters.currency(
      amount,
      symbol: settings.currencySymbol,
      locale: settings.currencyLocale,
      decimalDigits: settings.currencyDecimals,
      symbolOnLeft: settings.currencySymbolOnLeft,
    );
  }

  String _messageText() {
    final order = widget.order;
    final settings = _settings ?? const BusinessSettings();
    final buffer = StringBuffer()
      ..writeln('*${settings.businessName}*')
      ..writeln('Ticket: ${order.ticketNumber}')
      ..writeln('Cliente: ${order.customerName}');
    if (order.plate.isNotEmpty) buffer.writeln('Vehículo: ${order.plate}');
    for (final item in order.items) {
      buffer.writeln('${item.quantity}× ${item.serviceName}');
    }
    buffer
      ..writeln('Total: ${_money(order.total)}')
      ..writeln(
        order.isOpen
            ? 'Presente este recibo para reclamar su vehículo.'
            : 'Pago registrado. ¡Gracias por su visita!',
      );
    return buffer.toString();
  }

  Future<void> _sendMessage() async {
    final phone = widget.order.customerPhone.replaceAll(RegExp(r'\D'), '');
    if (phone.isEmpty) {
      _showMessage('La orden no tiene celular del cliente');
      return;
    }

    final settings = _settings ?? const BusinessSettings();
    final text = Uri.encodeComponent(_messageText());
    final Uri uri;
    switch (settings.messagingApp) {
      case MessagingApp.whatsapp:
      case MessagingApp.whatsappBusiness:
        uri = Uri.parse('https://wa.me/$phone?text=$text');
      case MessagingApp.telegram:
        // Telegram no permite prefijar el mensaje desde un enlace por teléfono,
        // así que se copia el resumen para pegarlo en el chat.
        await Clipboard.setData(ClipboardData(text: _messageText()));
        if (!mounted) return;
        _showMessage('Mensaje copiado. Pégalo en el chat de Telegram.');
        uri = Uri.parse('https://t.me/+$phone');
    }

    setState(() => _isSending = true);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    setState(() => _isSending = false);
    if (!launched) {
      _showMessage('No se pudo abrir ${settings.messagingApp.label}');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final settings = _settings;
    final messagingApp = settings?.messagingApp ?? MessagingApp.whatsapp;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recibo'),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            settings?.businessName ?? 'Autolavado',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          if (settings != null && settings.address.isNotEmpty)
            Text(
              settings.address,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (settings != null && settings.phone.isNotEmpty)
            Text(
              settings.phone,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 16),
          _buildStatusBanner(context, order),
          const Divider(height: 32),
          _row('Ticket', order.ticketNumber, bold: true),
          _row('Fecha', Formatters.dateTime(order.createdAt)),
          if (order.customerName.isNotEmpty)
            _row('Cliente', order.customerName),
          if (order.customerPhone.isNotEmpty)
            _row('Celular', order.customerPhone),
          if (order.customerId.isNotEmpty) _row('Cédula', order.customerId),
          if (order.plate.isNotEmpty) _row('Placa', order.plate),
          const Divider(height: 24),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${item.quantity}× ${item.serviceName}'),
                  ),
                  Text(_money(item.lineTotal)),
                ],
              ),
            ),
          ),
          const Divider(height: 24),
          _row('Subtotal', _money(order.subtotal)),
          if (order.discount > 0)
            _row('Descuento', '-${_money(order.discount)}'),
          if (order.tax > 0) _row('Impuesto', _money(order.tax)),
          _row(
            'Total',
            _money(order.total),
            bold: true,
          ),
          if (order.paymentMethod.label.isNotEmpty)
            _row('Pago', order.paymentMethod.label),
          if (order.notes.isNotEmpty) ...[
            const Divider(height: 24),
            Text(
              'Notas: ${order.notes}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (order.customerPhone.isNotEmpty) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSending ? null : _sendMessage,
              icon: _isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text('Enviar por ${messagingApp.label}'),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            order.isOpen
                ? 'Conserve este recibo para reclamar su vehículo.'
                : '¡Gracias por su visita!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(BuildContext context, WashOrder order) {
    final colorScheme = Theme.of(context).colorScheme;
    final isOpen = order.isOpen;
    final background =
        isOpen ? colorScheme.primaryContainer : colorScheme.secondaryContainer;
    final foreground = isOpen
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSecondaryContainer;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isOpen ? Icons.local_car_wash : Icons.check_circle,
            color: foreground,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isOpen
                  ? 'Orden en proceso. Este recibo es el comprobante para '
                      'reclamar el vehículo al finalizar el lavado.'
                  : 'Orden cobrada. Pago registrado correctamente.',
              style: TextStyle(color: foreground),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
