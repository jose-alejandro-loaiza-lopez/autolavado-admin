import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/remote_backup_file.dart';
import '../controllers/auto_backup_controller.dart';

/// Configuración y estado del respaldo automático fuera del dispositivo.
class AutoBackupScreen extends StatefulWidget {
  const AutoBackupScreen({super.key, this.controller});

  final AutoBackupController? controller;

  @override
  State<AutoBackupScreen> createState() => _AutoBackupScreenState();
}

class _AutoBackupScreenState extends State<AutoBackupScreen> {
  AutoBackupController? _controller;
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
      _controller = AutoBackupController(service: dependencies.autoBackup);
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildScaffold(context, controller),
    );
  }

  Widget _buildScaffold(BuildContext context, AutoBackupController controller) {
    final settings = controller.settings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Respaldo automático'),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (controller.isBusy) const LinearProgressIndicator(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.cloud_upload,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Copia de seguridad en la nube',
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Se guarda una copia completa de la aplicación en la '
                    'carpeta elegida cada vez que ingresa o se despacha un '
                    'vehículo, se cancela o elimina una orden y al importar un '
                    'respaldo. Si no hay conexión, la copia queda pendiente y '
                    'se reintenta más tarde.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Se conserva el último archivo de cada día durante '
                    '${controller.retentionDays} días.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: settings.enabled,
              onChanged: controller.isBusy
                  ? null
                  : (value) => _toggle(controller, value),
              title: const Text('Activar respaldo automático'),
              subtitle: Text(
                settings.enabled
                    ? 'Activo'
                    : 'Seleccione una carpeta y active el respaldo',
              ),
              secondary: Icon(
                settings.enabled ? Icons.cloud_done : Icons.cloud_off_outlined,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.folder_outlined)),
              title: const Text('Carpeta de respaldo'),
              subtitle: Text(
                settings.folderLabel ?? 'Ninguna carpeta seleccionada',
              ),
              trailing: TextButton(
                onPressed: controller.isBusy
                    ? null
                    : () => _chooseFolder(controller),
                child: const Text('Elegir'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Estado', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  _statusRow(
                    icon: Icons.schedule,
                    label: 'Último respaldo',
                    value: settings.lastBackupAt == null
                        ? 'Nunca'
                        : Formatters.dateTime(settings.lastBackupAt!),
                  ),
                  if (settings.lastBackupAt != null) ...[
                    const SizedBox(height: 8),
                    _statusRow(
                      icon: Icons.cloud_queue,
                      label: 'Se conserva',
                      value: 'Hasta ${controller.retentionDays} días',
                    ),
                  ],
                  if (settings.pendingReason != null) ...[
                    const SizedBox(height: 8),
                    _statusRow(
                      icon: Icons.sync_problem,
                      label: 'Pendiente',
                      value: _reasonLabel(settings.pendingReason),
                      color: theme.colorScheme.tertiary,
                    ),
                  ],
                  if (settings.lastError != null) ...[
                    const SizedBox(height: 8),
                    _statusRow(
                      icon: Icons.error_outline,
                      label: 'Último error',
                      value: settings.lastError!,
                      color: theme.colorScheme.error,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: controller.isBusy || !settings.isConfigured
                      ? null
                      : () => _backupNow(controller),
                  icon: const Icon(Icons.backup),
                  label: const Text('Respaldar ahora'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: controller.isBusy || !settings.isConfigured
                      ? null
                      : () => _restore(controller),
                  icon: const Icon(Icons.restore),
                  label: const Text('Restaurar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!settings.isConfigured)
            Text(
              'Primero elija una carpeta de Google Drive, OneDrive o similar. '
              'La aplicación solo puede escribir en la carpeta que usted '
              'autorice.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusRow({
    required IconData icon,
    required String label,
    required String value,
    Color? color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12)),
              Text(value, style: TextStyle(color: color)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _toggle(AutoBackupController controller, bool value) async {
    if (value && !controller.settings.isConfigured) {
      await _chooseFolder(controller);
      return;
    }

    final result = await controller.setEnabled(value);
    if (!mounted) return;
    if (result.isFailure) {
      _showMessage(
        result.errorOrNull?.message ?? 'No se pudo cambiar el estado',
      );
    }
  }

  Future<void> _chooseFolder(AutoBackupController controller) async {
    final result = await controller.chooseFolder();
    if (!mounted) return;

    switch (result) {
      case Success(:final value):
        if (value != null) _showMessage('Carpeta de respaldo configurada');
      case Failure(:final error):
        _showMessage(error.message);
    }
  }

  Future<void> _backupNow(AutoBackupController controller) async {
    final result = await controller.backupNow();
    if (!mounted) return;

    switch (result) {
      case Success():
        _showMessage('Respaldo guardado fuera del dispositivo');
      case Failure(:final error):
        _showMessage(error.message);
    }
  }

  Future<void> _restore(AutoBackupController controller) async {
    final refreshed = await controller.refreshFiles();
    if (!mounted) return;
    if (refreshed.isFailure) {
      _showMessage(
        refreshed.errorOrNull?.message ?? 'No se pudieron leer los respaldos',
      );
      return;
    }

    final files = controller.files;
    if (files.isEmpty) {
      _showMessage('No hay respaldos en la carpeta seleccionada');
      return;
    }

    final selected = await showDialog<RemoteBackupFile>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Restaurar respaldo'),
        children: [
          for (final file in files)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, file),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description_outlined),
                title: Text(_fileDay(file)),
                subtitle: Text(_fileSize(file)),
                trailing: const Icon(Icons.restore),
              ),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restaurar respaldo'),
        content: Text(
          'Se restaurará la copia del ${_fileDay(selected)}. Todos los datos '
          'actuales de órdenes, catálogo y configuración serán reemplazados '
          'por los de esa copia. Esta acción no se puede deshacer. '
          '¿Desea continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await controller.restore(selected.name);
    if (!mounted) return;

    switch (result) {
      case Success(:final value):
        _showMessage('$value orden(es) restaurada(s)');
      case Failure(:final error):
        _showMessage(error.message);
    }
  }

  String _fileDay(RemoteBackupFile file) {
    final day = file.day ?? file.modifiedAt;
    return day == null ? file.name : Formatters.date(day);
  }

  String _fileSize(RemoteBackupFile file) {
    if (file.size <= 0) return 'Tamaño desconocido';
    final kilobytes = file.size / 1024;
    return '${kilobytes.toStringAsFixed(1)} KB';
  }

  String _reasonLabel(String? reason) {
    return switch (reason) {
      'ingreso' => 'Ingreso de vehículo',
      'despacho' => 'Despacho de vehículo',
      'cancelacion' => 'Cancelación de orden',
      'eliminacion' => 'Eliminación de orden',
      'importacion' => 'Importación de respaldo',
      'antes de borrar historial' => 'Borrado de historial',
      'inicio' => 'Inicio de la aplicación',
      _ => 'Movimiento pendiente',
    };
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
