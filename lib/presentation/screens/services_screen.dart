import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../domain/entities/service.dart';
import '../controllers/services_controller.dart';
import 'service_prices_screen.dart';

/// Catálogo de servicios del autolavado.
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key, this.controller});

  final ServicesController? controller;

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  ServicesController? _controller;
  bool _ownsController = false;
  bool _initialized = false;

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
      _controller = ServicesController(
        getServices: dependencies.getServices,
        saveService: dependencies.saveService,
        deleteService: dependencies.deleteService,
        getBusinessSettings: dependencies.getBusinessSettings,
        serviceRepository: dependencies.serviceRepository,
      );
      _ownsController = true;
    }

    _controller!.load();
  }

  @override
  void dispose() {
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

  Widget _buildScaffold(BuildContext context, ServicesController controller) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicios'),
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(controller),
        child: const Icon(Icons.add),
      ),
      body: controller.isLoading && controller.services.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ReorderableListView.builder(
              padding: const EdgeInsets.all(8),
              buildDefaultDragHandles: false,
              itemCount: controller.services.length,
              onReorderItem: (oldIndex, newIndex) =>
                  _reorder(controller, oldIndex, newIndex),
              itemBuilder: (context, index) {
                final service = controller.services[index];
                return _buildCard(context, controller, service, index);
              },
            ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    ServicesController controller,
    Service service,
    int index,
  ) {
    final color = service.colorValue == null
        ? null
        : Color(service.colorValue!);

    return Card(
      key: ValueKey(service.id ?? index),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color?.withValues(alpha: 0.2),
          child: Icon(Icons.local_car_wash, color: color),
        ),
        title: Text(service.name),
        subtitle: Text(
          '${controller.formatCurrency(service.basePrice)} · '
          '${service.durationMinutes} min'
          '${service.isActive ? '' : ' · Inactivo'}',
        ),
        onTap: () => _openPrices(controller, service),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Tooltip(
                message: 'Arrastrar para ordenar',
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(Icons.drag_indicator),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.price_change, size: 20),
              visualDensity: VisualDensity.compact,
              tooltip: 'Precios por categoría',
              onPressed: () => _openPrices(controller, service),
            ),
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              visualDensity: VisualDensity.compact,
              onPressed: () => _edit(controller, service),
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 20, color: Colors.red),
              visualDensity: VisualDensity.compact,
              onPressed: () => _delete(controller, service),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reorder(
    ServicesController controller,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex == oldIndex) return;

    final result = await controller.reorder(oldIndex, newIndex);
    if (!mounted) return;
    if (result case Failure<void>(:final error)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  void _openPrices(ServicesController controller, Service service) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ServicePricesScreen(
          controller: controller,
          service: service,
        ),
      ),
    );
  }

  Future<void> _add(ServicesController controller) async {
    final result = await showDialog<Service>(
      context: context,
      builder: (_) => const _ServiceDialog(),
    );
    if (result == null || !mounted) return;
    await _save(controller, result);
  }

  Future<void> _edit(ServicesController controller, Service service) async {
    final result = await showDialog<Service>(
      context: context,
      builder: (_) => _ServiceDialog(service: service),
    );
    if (result == null || !mounted) return;
    await _save(controller, result);
  }

  Future<void> _save(ServicesController controller, Service service) async {
    final result = await controller.save(service);
    if (!mounted) return;

    switch (result) {
      case Success<Service>():
        break;
      case Failure<Service>(:final error):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
    }
  }

  Future<void> _delete(ServicesController controller, Service service) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar servicio'),
        content: Text('¿Eliminar "${service.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final result = await controller.delete(service);
    if (!mounted) return;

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

class _ServiceDialog extends StatefulWidget {
  const _ServiceDialog({this.service});

  final Service? service;

  @override
  State<_ServiceDialog> createState() => _ServiceDialogState();
}

class _ServiceDialogState extends State<_ServiceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;
  late bool _isActive;

  bool get _isEditing => widget.service != null;

  @override
  void initState() {
    super.initState();
    final service = widget.service;
    _nameController = TextEditingController(text: service?.name ?? '');
    _descriptionController = TextEditingController(
      text: service?.description ?? '',
    );
    _priceController = TextEditingController(
      text: service?.basePrice.toString() ?? '',
    );
    _durationController = TextEditingController(
      text: (service?.durationMinutes ?? 30).toString(),
    );
    _isActive = service?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Editar servicio' : 'Agregar servicio'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'Precio base',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Valor inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _durationController,
                      decoration: const InputDecoration(
                        labelText: 'Minutos',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Valor inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activo'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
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
          onPressed: _submit,
          child: Text(_isEditing ? 'Guardar' : 'Agregar'),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      Service(
        id: widget.service?.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        basePrice: double.parse(_priceController.text.trim()),
        durationMinutes: int.parse(_durationController.text.trim()),
        isActive: _isActive,
        sortOrder: widget.service?.sortOrder ?? 0,
        colorValue: widget.service?.colorValue,
      ),
    );
  }
}
