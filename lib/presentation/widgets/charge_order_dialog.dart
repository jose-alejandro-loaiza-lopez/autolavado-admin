import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/wash_order.dart';

/// Datos capturados al cobrar una orden.
class ChargeOrderResult {
  const ChargeOrderResult({
    required this.paymentMethod,
    required this.discount,
    required this.notes,
  });

  final PaymentMethod paymentMethod;
  final double discount;
  final String notes;
}

/// Diálogo de cobro con descuento, método de pago y vista previa del total.
class ChargeOrderDialog extends StatefulWidget {
  const ChargeOrderDialog({
    super.key,
    required this.order,
    required this.settings,
  });

  final WashOrder order;
  final BusinessSettings settings;

  @override
  State<ChargeOrderDialog> createState() => _ChargeOrderDialogState();
}

class _ChargeOrderDialogState extends State<ChargeOrderDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _discountController;
  late final TextEditingController _notesController;
  PaymentMethod _paymentMethod = PaymentMethod.cash;

  @override
  void initState() {
    super.initState();
    _discountController = TextEditingController(
      text: widget.order.discount == 0 ? '' : widget.order.discount.toString(),
    );
    _notesController = TextEditingController(text: widget.order.notes);
  }

  @override
  void dispose() {
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _discount =>
      Formatters.parseDecimal(
        _discountController.text,
        locale: widget.settings.currencyLocale,
      ) ??
      0;

  String _money(double amount) => Formatters.currency(
    amount,
    symbol: widget.settings.currencySymbol,
    locale: widget.settings.currencyLocale,
    decimalDigits: widget.settings.currencyDecimals,
    symbolOnLeft: widget.settings.currencySymbolOnLeft,
  );

  @override
  Widget build(BuildContext context) {
    final totals = WashOrder.calculateTotals(
      items: widget.order.items,
      discount: _discount,
      taxRate: widget.settings.taxRate,
    );

    return AlertDialog(
      title: Text('Cobrar ${widget.order.ticketNumber}'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...widget.order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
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
              const Divider(),
              _row('Subtotal', totals.subtotal),
              _row('Descuento', -totals.discount),
              _row('Impuesto', totals.tax),
              _row('Total', totals.total, bold: true),
              const SizedBox(height: 12),
              TextFormField(
                controller: _discountController,
                decoration: const InputDecoration(
                  labelText: 'Descuento',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) return null;
                  final parsed = Formatters.parseDecimal(
                    raw,
                    locale: widget.settings.currencyLocale,
                  );
                  if (parsed == null || parsed < 0) {
                    return 'Valor inválido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PaymentMethod>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(
                  labelText: 'Método de pago',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: PaymentMethod.cash,
                    child: Text('Efectivo'),
                  ),
                  DropdownMenuItem(
                    value: PaymentMethod.card,
                    child: Text('Tarjeta'),
                  ),
                  DropdownMenuItem(
                    value: PaymentMethod.transfer,
                    child: Text('Transferencia'),
                  ),
                  DropdownMenuItem(
                    value: PaymentMethod.other,
                    child: Text('Otro'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _paymentMethod = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notas',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              ChargeOrderResult(
                paymentMethod: _paymentMethod,
                discount: _discount,
                notes: _notesController.text.trim(),
              ),
            );
          },
          child: Text('Cobrar ${_money(totals.total)}'),
        ),
      ],
    );
  }

  Widget _row(String label, double value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            _money(value),
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
