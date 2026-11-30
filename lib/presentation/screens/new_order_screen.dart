import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../domain/entities/service.dart';
import '../../domain/entities/wash_order.dart';
import '../controllers/new_order_controller.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';

/// Formulario para registrar una nueva orden de lavado.
class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key, this.controller});

  final NewOrderController? controller;

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  NewOrderController? _controller;
  bool _ownsController = false;
  bool _initialized = false;
  bool _isSubmitting = false;

  final _formKey = GlobalKey<FormState>();
  final _customerController = TextEditingController();
  final _phoneController = TextEditingController();
  final _idController = TextEditingController();
  final _plateController = TextEditingController();
  final _notesController = TextEditingController();
  final _discountController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final injected = widget.controller;
    if (injected != null) {
      _controller = injected;
    } else {
      final dependencies = AppScope.of(context);
      _controller = NewOrderController(
        getServices: dependencies.getServices,
        getVehicleCategories: dependencies.getVehicleCategories,
        getBusinessSettings: dependencies.getBusinessSettings,
        createOrder: dependencies.createOrder,
        serviceRepository: dependencies.serviceRepository,
      );
      _ownsController = true;
    }

    _controller!.load();
  }

  @override
  void dispose() {
    _customerController.dispose();
    _phoneController.dispose();
    _idController.dispose();
    _plateController.dispose();
    _notesController.dispose();
    _discountController.dispose();
    if (_ownsController) _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildScaffold(context, controller),
    );
  }

  Widget _buildScaffold(BuildContext context, NewOrderController controller) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva orden'),
        surfaceTintColor: Colors.transparent,
      ),
      body: _buildBody(context, controller),
      bottomNavigationBar: _buildBottomBar(context, controller),
    );
  }

  Widget _buildBody(BuildContext context, NewOrderController controller) {
    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.errorMessage != null) {
      return ErrorState(
        message: controller.errorMessage!,
        onRetry: controller.load,
      );
    }
    if (controller.services.isEmpty) {
      return const EmptyState(
        icon: Icons.local_car_wash,
        message: 'No hay servicios configurados.\n'
            'Cree servicios en Configuración.',
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _customerController,
            decoration: const InputDecoration(
              labelText: 'Nombre del cliente *',
              border: OutlineInputBorder(),
            ),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: controller.setCustomerName,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ingrese el nombre del cliente';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Celular',
                    prefixText:
                        '${controller.settings.defaultCountryCode} ',
                    hintText: '300 123 4567',
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: controller.setCustomerPhone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _idController,
                  decoration: const InputDecoration(
                    labelText: 'Cédula',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  onChanged: controller.setCustomerId,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _plateController,
                  decoration: const InputDecoration(
                    labelText: 'Placa',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  onChanged: controller.setPlate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: controller.categoryId,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                  items: controller.categories
                      .map(
                        (category) => DropdownMenuItem<int>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      )
                      .toList(),
                  onChanged: controller.setCategory,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _discountController,
                  decoration: InputDecoration(
                    labelText: 'Descuento',
                    suffixText:
                        controller.discountIsPercentage ? '%' : null,
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (value) => controller.setDiscount(
                    double.tryParse(value.trim()) ?? 0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => controller.setDiscountIsPercentage(
                    !controller.discountIsPercentage,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: controller.discountIsPercentage,
                          onChanged: (value) => controller
                              .setDiscountIsPercentage(value ?? false),
                        ),
                        const Flexible(child: Text('En %')),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Notas',
              border: OutlineInputBorder(),
            ),
            textCapitalization: TextCapitalization.sentences,
            onChanged: controller.setNotes,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Servicios',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              Text(
                '${controller.items.length} seleccionado(s)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...controller.services.map(
            (service) => _buildServiceCheckbox(controller, service),
          ),
          const SizedBox(height: 16),
          _buildSummary(context, controller),
        ],
      ),
    );
  }

  Widget _buildServiceCheckbox(
    NewOrderController controller,
    Service service,
  ) {
    final selected = controller.quantityFor(service) > 0;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: CheckboxListTile(
        value: selected,
        onChanged: (_) => controller.toggle(service),
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(service.name),
        subtitle: Text(
          '${controller.formatCurrency(controller.priceFor(service))} · '
          '${service.durationMinutes} min',
        ),
      ),
    );
  }

  Widget _buildSummary(BuildContext context, NewOrderController controller) {
    final totals = controller.totals;

    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _summaryRow('Subtotal', totals.subtotal, controller),
            _summaryRow('Descuento', -totals.discount, controller),
            _summaryRow(
              'Impuesto (${controller.settings.taxRate.toStringAsFixed(0)}%)',
              totals.tax,
              controller,
            ),
            const Divider(),
            _summaryRow('Total', totals.total, controller, bold: true),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    double value,
    NewOrderController controller, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            controller.formatCurrency(value),
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    NewOrderController controller,
  ) {
    final totals = controller.totals;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton.icon(
          onPressed: _isSubmitting || !controller.hasSelection
              ? null
              : () => _submit(controller),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: Text(
            'Crear orden · ${controller.formatCurrency(totals.total)}',
          ),
        ),
      ),
    );
  }

  Future<void> _submit(NewOrderController controller) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final result = await controller.submit();
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case Success<WashOrder>(:final value):
        Navigator.pop(context, value);
      case Failure<WashOrder>(:final error):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
    }
  }
}
