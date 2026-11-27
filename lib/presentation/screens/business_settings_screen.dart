import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../controllers/business_settings_controller.dart';

/// Formulario para adaptar la aplicación al negocio del usuario.
class BusinessSettingsScreen extends StatefulWidget {
  const BusinessSettingsScreen({super.key, this.controller});

  final BusinessSettingsController? controller;

  @override
  State<BusinessSettingsScreen> createState() => _BusinessSettingsScreenState();
}

class _BusinessSettingsScreenState extends State<BusinessSettingsScreen> {
  BusinessSettingsController? _controller;
  bool _ownsController = false;
  bool _initialized = false;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _symbolController = TextEditingController();
  final _localeController = TextEditingController();
  final _decimalsController = TextEditingController();
  final _taxController = TextEditingController();
  final _prefixController = TextEditingController();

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
      _controller = BusinessSettingsController(
        getBusinessSettings: dependencies.getBusinessSettings,
        saveBusinessSettings: dependencies.saveBusinessSettings,
      );
      _ownsController = true;
    }

    _load();
  }

  Future<void> _load() async {
    final controller = _controller;
    if (controller == null) return;
    await controller.load();
    if (!mounted) return;
    _fill(controller.settings);
  }

  void _fill(BusinessSettings settings) {
    _nameController.text = settings.businessName;
    _addressController.text = settings.address;
    _phoneController.text = settings.phone;
    _symbolController.text = settings.currencySymbol;
    _localeController.text = settings.currencyLocale;
    _decimalsController.text = settings.currencyDecimals.toString();
    _taxController.text = settings.taxRate.toString();
    _prefixController.text = settings.ticketPrefix;
    setState(() {});
  }

  @override
  void dispose() {
    if (_ownsController) _controller?.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _symbolController.dispose();
    _localeController.dispose();
    _decimalsController.dispose();
    _taxController.dispose();
    _prefixController.dispose();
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
    BusinessSettingsController controller,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Datos del negocio'),
        surfaceTintColor: Colors.transparent,
      ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _sectionTitle(context, 'Identidad'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del negocio',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle(context, 'Moneda e impuestos'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _symbolController,
                          decoration: const InputDecoration(
                            labelText: 'Símbolo',
                            border: OutlineInputBorder(),
                          ),
                          validator: _required,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _localeController,
                          decoration: const InputDecoration(
                            labelText: 'Formato regional',
                            hintText: 'es_CO',
                            border: OutlineInputBorder(),
                          ),
                          validator: _required,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _decimalsController,
                          decoration: const InputDecoration(
                            labelText: 'Decimales',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            final parsed = int.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed < 0 || parsed > 2) {
                              return 'Entre 0 y 2';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _taxController,
                          decoration: const InputDecoration(
                            labelText: 'Impuesto (%)',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (value) {
                            final parsed = double.tryParse(
                              value?.trim() ?? '',
                            );
                            if (parsed == null || parsed < 0 || parsed > 100) {
                              return 'Entre 0 y 100';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _prefixController,
                    decoration: const InputDecoration(
                      labelText: 'Prefijo de factura',
                      hintText: 'AL',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.characters,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Requerido';
                      if (text.length > 6) return 'Máximo 6 caracteres';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildPreview(context),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: controller.isSaving
                        ? null
                        : () => _save(controller),
                    icon: const Icon(Icons.save),
                    label: Text(
                      controller.isSaving ? 'Guardando...' : 'Guardar cambios',
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    final symbol = _symbolController.text.trim().isEmpty
        ? r'$'
        : _symbolController.text.trim();
    final locale = _localeController.text.trim().isEmpty
        ? 'es_CO'
        : _localeController.text.trim();
    final decimals = int.tryParse(_decimalsController.text.trim()) ?? 0;

    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.visibility_outlined, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Vista previa: ${Formatters.currency(
                  12500,
                  symbol: symbol,
                  locale: locale,
                  decimalDigits: decimals,
                )}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(BusinessSettingsController controller) async {
    if (!_formKey.currentState!.validate()) return;

    final settings = BusinessSettings(
      businessName: _nameController.text,
      address: _addressController.text,
      phone: _phoneController.text,
      currencySymbol: _symbolController.text,
      currencyLocale: _localeController.text,
      currencyDecimals: int.parse(_decimalsController.text.trim()),
      taxRate: double.parse(_taxController.text.trim()),
      ticketPrefix: _prefixController.text,
    );

    final result = await controller.save(settings);
    if (!mounted) return;

    switch (result) {
      case Success<void>():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Configuración guardada')),
        );
      case Failure<void>(:final error):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
    }
  }

  String? _required(String? value) {
    return value == null || value.trim().isEmpty ? 'Requerido' : null;
  }
}
