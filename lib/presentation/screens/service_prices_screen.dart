import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../domain/entities/service.dart';
import '../../domain/entities/vehicle_category.dart';
import '../controllers/services_controller.dart';

/// Precios de un servicio según la categoría del vehículo.
class ServicePricesScreen extends StatefulWidget {
  const ServicePricesScreen({
    super.key,
    required this.controller,
    required this.service,
  });

  final ServicesController controller;
  final Service service;

  @override
  State<ServicePricesScreen> createState() => _ServicePricesScreenState();
}

class _ServicePricesScreenState extends State<ServicePricesScreen> {
  List<VehicleCategory> _categories = [];
  bool _isLoading = true;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final dependencies = AppScope.of(context);
    try {
      final categories = await dependencies.getVehicleCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Precios · ${widget.service.name}'),
        surfaceTintColor: Colors.transparent,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Precio base: '
                      '${widget.controller.formatCurrency(widget.service.basePrice)}. '
                      'Las categorías sin precio propio usan el precio base.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_categories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No hay categorías. Cree categorías de vehículo para '
                      'asignar precios específicos.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ..._categories.map(_buildCategoryTile),
              ],
            ),
    );
  }

  Widget _buildCategoryTile(VehicleCategory category) {
    final id = category.id;
    final hasSpecific = widget.controller.hasSpecificPrice(
      widget.service,
      id,
    );
    final price = widget.controller.priceFor(widget.service, id);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        title: Text(category.name),
        subtitle: Text(
          hasSpecific
              ? 'Precio propio: '
                  '${widget.controller.formatCurrency(price)}'
              : 'Precio base: ${widget.controller.formatCurrency(price)}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasSpecific)
              IconButton(
                icon: const Icon(Icons.restart_alt, size: 20),
                tooltip: 'Usar precio base',
                onPressed: id == null ? null : () => _clear(category),
              ),
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              onPressed: id == null ? null : () => _edit(category),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(VehicleCategory category) async {
    final id = category.id;
    if (id == null) return;

    final initial = widget.controller.priceFor(widget.service, id);

    final value = await showDialog<double>(
      context: context,
      builder: (_) => _PriceDialog(
        categoryName: category.name,
        initialPrice: initial,
      ),
    );

    if (value == null || !mounted) return;

    final result = await widget.controller.setPrice(
      service: widget.service,
      categoryId: id,
      price: value,
    );
    if (!mounted) return;
    _showResult(result);
  }

  Future<void> _clear(VehicleCategory category) async {
    final id = category.id;
    if (id == null) return;

    final result = await widget.controller.clearPrice(
      service: widget.service,
      categoryId: id,
    );
    if (!mounted) return;
    _showResult(result);
  }

  void _showResult(Result<void> result) {
    switch (result) {
      case Success<void>():
        break;
      case Failure<void>(:final error):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
    }
  }
}

/// Diálogo para editar el precio de una categoría.
///
/// El controlador de texto vive en el estado del diálogo para que se libere
/// cuando la ruta termine su animación de salida. Si se crea fuera de
/// `showDialog` y se libera al recibir el resultado, el campo de texto lo usa
/// después de `dispose` y Flutter lanza una cascada de errores.
class _PriceDialog extends StatefulWidget {
  const _PriceDialog({
    required this.categoryName,
    required this.initialPrice,
  });

  final String categoryName;
  final double initialPrice;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialPrice.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Precio para ${widget.categoryName}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Precio',
            border: OutlineInputBorder(),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (text) {
            final parsed = double.tryParse(text?.trim() ?? '');
            if (parsed == null || parsed < 0) return 'Valor inválido';
            return null;
          },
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
              double.parse(_controller.text.trim()),
            );
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
