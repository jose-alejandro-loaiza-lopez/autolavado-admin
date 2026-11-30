import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/di/app_scope.dart';
import '../../core/platform/whatsapp_image_share.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/messaging_app.dart';
import '../../domain/entities/wash_order.dart';
import '../widgets/business_logo.dart';

/// Recibo de una orden de lavado.
///
/// Para órdenes abiertas se muestra el **Ticket de ingreso**, que el cliente
/// usa para reclamar el vehículo. Para órdenes cobradas se muestra el
/// **Comprobante de pago**. En ambos casos se incluye el logo y los datos del
/// negocio, el texto se puede seleccionar y el botón comparte una imagen.
class OrderReceiptScreen extends StatefulWidget {
  const OrderReceiptScreen({super.key, required this.order});

  final WashOrder order;

  @override
  State<OrderReceiptScreen> createState() => _OrderReceiptScreenState();
}

class _OrderReceiptScreenState extends State<OrderReceiptScreen> {
  final GlobalKey _receiptKey = GlobalKey();

  BusinessSettings? _settings;
  bool _initialized = false;
  bool _isSending = false;

  String get _documentTitle =>
      widget.order.isOpen ? 'Ticket de ingreso' : 'Comprobante de pago';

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

  Future<void> _shareReceipt() async {
    if (_isSending) return;

    final boundary = _receiptKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      _showMessage('No se pudo preparar la imagen del recibo');
      return;
    }

    setState(() => _isSending = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) {
        throw StateError('No se pudo convertir el recibo en imagen');
      }

      final directory = await getTemporaryDirectory();
      final ticket = widget.order.ticketNumber.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );
      final file = File('${directory.path}/recibo_$ticket.png');
      await file.writeAsBytes(
        byteData.buffer.asUint8List(),
        flush: true,
      );

      // Se comparte únicamente la imagen del recibo, sin texto adicional.
      final settings = _settings ?? const BusinessSettings();
      final phone = widget.order.customerPhone;
      var sharedDirectly = false;
      if (phone.isNotEmpty) {
        sharedDirectly = await WhatsAppImageShare.share(
          path: file.path,
          phone: phone,
          app: settings.messagingApp,
        );
      }

      // Si no hay celular, la app configurada no es WhatsApp o no está
      // instalada, se abre la hoja de compartir del sistema.
      if (!sharedDirectly) {
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'image/png')],
          subject: '$_documentTitle ${widget.order.ticketNumber}',
        );
      }
    } catch (_) {
      if (mounted) _showMessage('No se pudo compartir el recibo');
    } finally {
      if (mounted) setState(() => _isSending = false);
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
        surfaceTintColor: Colors.transparent,
        title: Text(_documentTitle),
      ),
      body: Column(
        children: [
          Expanded(
            child: SelectionArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: RepaintBoundary(
                  key: _receiptKey,
                  child: Container(
                    color: Theme.of(context).colorScheme.surface,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _documentTitle,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        _buildStatusBanner(context, order),
                        const Divider(height: 32),
                        _row('Ticket', order.ticketNumber, bold: true),
                        _row('Fecha', Formatters.dateTime(order.createdAt)),
                        _row('Estado', order.status.label),
                        if (order.customerName.isNotEmpty)
                          _row('Cliente', order.customerName),
                        if (order.customerPhone.isNotEmpty)
                          _row('Celular', order.customerPhone),
                        if (order.customerId.isNotEmpty)
                          _row('Cédula', order.customerId),
                        if (order.plate.isNotEmpty)
                          _row('Placa', order.plate),
                        const Divider(height: 24),
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.quantity}× ${item.serviceName}',
                                  ),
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
                        if (order.tax > 0)
                          _row('Impuesto', _money(order.tax)),
                        _row('Total', _money(order.total), bold: true),
                        if (order.paymentMethod.label.isNotEmpty)
                          _row('Pago', order.paymentMethod.label),
                        if (order.notes.isNotEmpty) ...[
                          const Divider(height: 24),
                          Text(
                            'Notas: ${order.notes}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 24),
                        Text(
                          order.isOpen
                              ? 'Conserve este ticket para reclamar su '
                                  'vehículo.'
                              : '¡Gracias por su visita!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 12),
                        Center(
                          child: BusinessLogo(
                            logoBase64: settings?.logoBase64 ?? '',
                            size: 72,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          settings?.businessName ?? 'Autolavado',
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSending ? null : _shareReceipt,
                  icon: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share),
                  label: Text('Enviar por ${messagingApp.label}'),
                ),
              ),
            ),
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
                  ? 'Presente este ticket para reclamar el vehículo al '
                      'finalizar el lavado.'
                  : 'Pago registrado. Este comprobante respalda su pago.',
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
