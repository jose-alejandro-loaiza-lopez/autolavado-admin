import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/wash_order.dart';

/// Recibo de una orden de lavado.
class OrderReceiptScreen extends StatefulWidget {
  const OrderReceiptScreen({super.key, required this.order});

  final WashOrder order;

  @override
  State<OrderReceiptScreen> createState() => _OrderReceiptScreenState();
}

class _OrderReceiptScreenState extends State<OrderReceiptScreen> {
  BusinessSettings? _settings;
  bool _initialized = false;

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
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final settings = _settings;

    return Scaffold(
      appBar: AppBar(surfaceTintColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Recibo',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            settings?.businessName ?? 'Autolavado',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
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
          const Divider(height: 32),
          _row('Ticket', order.ticketNumber),
          _row('Fecha', Formatters.dateTime(order.createdAt)),
          if (order.customerName.isNotEmpty)
            _row('Cliente', order.customerName),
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
          const SizedBox(height: 24),
          Text(
            '¡Gracias por su visita!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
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
