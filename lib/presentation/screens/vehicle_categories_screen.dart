import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../domain/entities/vehicle_category.dart';
import '../controllers/vehicle_categories_controller.dart';

/// Catálogo de categorías de vehículo configurables.
class VehicleCategoriesScreen extends StatefulWidget {
  const VehicleCategoriesScreen({super.key, this.controller});

  final VehicleCategoriesController? controller;

  @override
  State<VehicleCategoriesScreen> createState() =>
      _VehicleCategoriesScreenState();
}

class _VehicleCategoriesScreenState extends State<VehicleCategoriesScreen> {
  VehicleCategoriesController? _controller;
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
      _controller = VehicleCategoriesController(
        getVehicleCategories: dependencies.getVehicleCategories,
        saveVehicleCategory: dependencies.saveVehicleCategory,
        deleteVehicleCategory: dependencies.deleteVehicleCategory,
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

  Widget _buildScaffold(
    BuildContext context,
    VehicleCategoriesController controller,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías de vehículo'),
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(controller),
        child: const Icon(Icons.add),
      ),
      body: controller.isLoading && controller.categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ReorderableListView.builder(
              padding: const EdgeInsets.all(8),
              buildDefaultDragHandles: false,
              itemCount: controller.categories.length,
              onReorderItem: (oldIndex, newIndex) =>
                  _reorder(controller, oldIndex, newIndex),
              itemBuilder: (context, index) {
                final category = controller.categories[index];
                return _buildCard(context, controller, category, index);
              },
            ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    VehicleCategoriesController controller,
    VehicleCategory category,
    int index,
  ) {
    return Card(
      key: ValueKey(category.id ?? index),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(category.name.substring(0, 1).toUpperCase()),
        ),
        title: Text(category.name),
        subtitle: Text(
          category.isActive ? 'Activa' : 'Inactiva',
        ),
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
              icon: const Icon(Icons.edit, size: 20),
              visualDensity: VisualDensity.compact,
              onPressed: () => _edit(controller, category),
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 20, color: Colors.red),
              visualDensity: VisualDensity.compact,
              onPressed: () => _delete(controller, category),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reorder(
    VehicleCategoriesController controller,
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

  Future<void> _add(VehicleCategoriesController controller) async {
    final result = await showDialog<VehicleCategory>(
      context: context,
      builder: (_) => const _VehicleCategoryDialog(),
    );
    if (result == null || !mounted) return;
    await _save(controller, result);
  }

  Future<void> _edit(
    VehicleCategoriesController controller,
    VehicleCategory category,
  ) async {
    final result = await showDialog<VehicleCategory>(
      context: context,
      builder: (_) => _VehicleCategoryDialog(category: category),
    );
    if (result == null || !mounted) return;
    await _save(controller, result);
  }

  Future<void> _save(
    VehicleCategoriesController controller,
    VehicleCategory category,
  ) async {
    final result = await controller.save(category);
    if (!mounted) return;

    switch (result) {
      case Success<VehicleCategory>():
        break;
      case Failure<VehicleCategory>(:final error):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
    }
  }

  Future<void> _delete(
    VehicleCategoriesController controller,
    VehicleCategory category,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: Text('¿Eliminar "${category.name}"?'),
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

    final result = await controller.delete(category);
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

class _VehicleCategoryDialog extends StatefulWidget {
  const _VehicleCategoryDialog({this.category});

  final VehicleCategory? category;

  @override
  State<_VehicleCategoryDialog> createState() => _VehicleCategoryDialogState();
}

class _VehicleCategoryDialogState extends State<_VehicleCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late bool _isActive;

  bool get _isEditing => widget.category != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.category?.name ?? '',
    );
    _isActive = widget.category?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Editar categoría' : 'Agregar categoría'),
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
                textCapitalization: TextCapitalization.words,
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activa'),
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
      VehicleCategory(
        id: widget.category?.id,
        name: _nameController.text.trim(),
        isActive: _isActive,
        sortOrder: widget.category?.sortOrder ?? 0,
      ),
    );
  }
}
