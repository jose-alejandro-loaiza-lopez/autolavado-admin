import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/app_theme_mode.dart';
import '../../domain/services/backup_codec.dart';
import '../controllers/settings_controller.dart';
import '../controllers/theme_controller.dart';
import '../widgets/section_card.dart';
import 'auto_backup_screen.dart';
import 'business_settings_screen.dart';
import 'services_screen.dart';
import 'vehicle_categories_screen.dart';

/// Configuración: negocio, catálogo, tema, respaldos y borrado.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeController,
    this.controller,
  });

  final ThemeController themeController;
  final SettingsController? controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  SettingsController? _controller;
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
      _controller = SettingsController(
        exportBackup: dependencies.exportBackup,
        importBackup: dependencies.importBackup,
        clearOrders: dependencies.clearOrders,
        backupFileRepository: dependencies.backupFileRepository,
        autoBackup: dependencies.autoBackup,
      );
      _ownsController = true;
    }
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ListenableBuilder(
      listenable: Listenable.merge([controller, widget.themeController]),
      builder: (context, _) => _buildScaffold(context, controller),
    );
  }

  Widget _buildScaffold(BuildContext context, SettingsController controller) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: 'Datos del negocio',
            icon: Icons.storefront,
            description: 'Nombre, moneda, impuesto y facturación',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BusinessSettingsScreen()),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Servicios',
            icon: Icons.local_car_wash,
            description: 'Catálogo de servicios, precios y duración',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ServicesScreen())),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Categorías de vehículo',
            icon: Icons.category,
            description: 'Tipos de vehículo para asignar precios',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const VehicleCategoriesScreen(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildThemeToggle(),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Exportar respaldo',
            icon: Icons.file_upload,
            description: 'Exportar configuración, catálogo e historial',
            onTap: () => _exportBackup(controller),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Importar respaldo',
            icon: Icons.file_download,
            description: 'Restaurar datos desde un archivo JSON o CSV',
            onTap: () => _importBackup(controller),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Respaldo automático',
            icon: Icons.cloud_sync,
            description: 'Copia completa en Drive/OneDrive al mover vehículos',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AutoBackupScreen())),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Borrar todo el historial',
            icon: Icons.delete_sweep,
            description: 'Eliminar todas las órdenes registradas',
            onTap: () => _clearAllData(controller),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    '${AppConstants.appName} v${AppConstants.appVersion}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aplicación local para administración de autolavado',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeToggle() {
    final mode = widget.themeController.mode;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            mode == AppThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
          ),
        ),
        title: const Text('Tema'),
        trailing: SegmentedButton<AppThemeMode>(
          segments: const [
            ButtonSegment(
              value: AppThemeMode.light,
              icon: Icon(Icons.light_mode),
            ),
            ButtonSegment(
              value: AppThemeMode.dark,
              icon: Icon(Icons.dark_mode),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (selection) =>
              widget.themeController.setMode(selection.first),
          showSelectedIcon: false,
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ),
    );
  }

  Future<void> _exportBackup(SettingsController controller) async {
    final range = await showDialog<_ExportRange>(
      context: context,
      builder: (_) => const _ExportDialog(),
    );
    if (range == null || !mounted) return;

    final result = await controller.exportBackup(
      start: range.start,
      end: range.end,
      format: range.format,
    );
    if (!mounted) return;
    _showResult(result);
  }

  Future<void> _importBackup(SettingsController controller) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Importar respaldo'),
        content: const Text(
          'Esto restaurará la configuración, el catálogo y las órdenes del '
          'archivo, sin duplicar los datos existentes. ¿Desea continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Seleccionar archivo'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final result = await controller.importBackup();
    if (!mounted || result == null) return;

    switch (result) {
      case Success<int>(:final value):
        _showMessage('$value orden(es) importada(s)');
      case Failure<int>(:final error):
        _showMessage(error.message);
    }
  }

  Future<void> _clearAllData(SettingsController controller) async {
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const _ClearDatabasePage(),
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await controller.clearAllOrders();
    if (!mounted) return;

    if (result.isFailure) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('No se pudo crear la copia'),
          content: Text(
            '${result.errorOrNull?.message ?? 'No se pudo respaldar antes de borrar.'}\n\n'
            'Si continúa, el historial se borrará sin una copia de seguridad '
            'reciente. ¿Desea borrar de todos modos?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Borrar sin copia'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;

      final forced = await controller.clearAllOrders(skipBackup: true);
      if (!mounted) return;
      _showClearResult(forced);
      return;
    }

    _showClearResult(result);
  }

  void _showClearResult(Result<void> result) {
    switch (result) {
      case Success<void>():
        _showMessage('Todas las órdenes han sido eliminadas');
      case Failure<void>(:final error):
        _showMessage(error.message);
    }
  }

  void _showResult(Result<String> result) {
    switch (result) {
      case Success<String>(:final value):
        _showMessage(value);
      case Failure<String>(:final error):
        _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ExportRange {
  const _ExportRange({this.start, this.end, this.format = BackupFormat.json});

  final DateTime? start;
  final DateTime? end;
  final BackupFormat format;
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog();

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  bool _isCustomRange = false;
  BackupFormat _format = BackupFormat.json;
  late DateTime _startDate;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: _endDate,
      helpText: 'Fecha inicial',
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: DateTime.now(),
      helpText: 'Fecha final',
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Exportar respaldo'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Formato', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<BackupFormat>(
              segments: const [
                ButtonSegment(
                  value: BackupFormat.json,
                  label: Text('JSON'),
                  icon: Icon(Icons.data_object),
                ),
                ButtonSegment(
                  value: BackupFormat.csv,
                  label: Text('CSV'),
                  icon: Icon(Icons.table_chart),
                ),
              ],
              selected: {_format},
              onSelectionChanged: (selection) =>
                  setState(() => _format = selection.first),
              showSelectedIcon: false,
            ),
            const Divider(height: 24),
            RadioGroup<String>(
              groupValue: _isCustomRange ? 'custom' : 'all',
              onChanged: (value) =>
                  setState(() => _isCustomRange = value == 'custom'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const RadioListTile<String>(
                    title: Text('Rango personalizado'),
                    value: 'custom',
                  ),
                  if (_isCustomRange) ...[
                    const SizedBox(height: 4),
                    _dialogDateField(
                      label: 'Desde',
                      date: _startDate,
                      onTap: _pickStart,
                    ),
                    const SizedBox(height: 8),
                    _dialogDateField(
                      label: 'Hasta',
                      date: _endDate,
                      onTap: _pickEnd,
                    ),
                  ],
                  const SizedBox(height: 8),
                  const RadioListTile<String>(
                    title: Text('Todo el historial'),
                    value: 'all',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (_isCustomRange) {
              Navigator.pop(
                context,
                _ExportRange(
                  format: _format,
                  start: _startDate,
                  end: DateTime(
                    _endDate.year,
                    _endDate.month,
                    _endDate.day + 1,
                  ).subtract(const Duration(milliseconds: 1)),
                ),
              );
            } else {
              Navigator.pop(context, _ExportRange(format: _format));
            }
          },
          child: const Text('Exportar'),
        ),
      ],
    );
  }

  Widget _dialogDateField({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.edit_calendar, size: 20),
            const SizedBox(width: 8),
            Text('$label: ${Formatters.date(date)}'),
          ],
        ),
      ),
    );
  }
}

class _ClearDatabasePage extends StatefulWidget {
  const _ClearDatabasePage();

  @override
  State<_ClearDatabasePage> createState() => _ClearDatabasePageState();
}

class _ClearDatabasePageState extends State<_ClearDatabasePage> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Borrar historial'),
        surfaceTintColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '¿Está seguro de eliminar todo el historial? '
              'Esta acción no se puede deshacer.',
            ),
            const SizedBox(height: 16),
            const Text('Escriba "confirmar" para continuar:'),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'confirmar',
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FilledButton(
                onPressed: () {
                  final ok =
                      _controller.text.trim().toLowerCase() == 'confirmar';
                  Navigator.pop(context, ok);
                },
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Borrar todo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
