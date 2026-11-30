import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/business_settings.dart';
import '../../domain/entities/messaging_app.dart';
import '../controllers/business_settings_controller.dart';
import '../widgets/business_logo.dart';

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
  final _decimalsController = TextEditingController();
  final _taxController = TextEditingController();
  final _prefixController = TextEditingController();
  final _countryCodeController = TextEditingController();

  String _currencyLocale = 'es_CO';
  bool _currencySymbolOnLeft = true;
  MessagingApp _messagingApp = MessagingApp.whatsapp;
  String _logoBase64 = '';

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
    _decimalsController.text = settings.currencyDecimals.toString();
    _taxController.text = settings.taxRate.toString();
    _prefixController.text = settings.ticketPrefix;
    _countryCodeController.text = settings.defaultCountryCode;
    _currencyLocale = settings.currencyLocale;
    _currencySymbolOnLeft = settings.currencySymbolOnLeft;
    _messagingApp = settings.messagingApp;
    _logoBase64 = settings.logoBase64;
    setState(() {});
  }

  @override
  void dispose() {
    if (_ownsController) _controller?.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _symbolController.dispose();
    _decimalsController.dispose();
    _taxController.dispose();
    _prefixController.dispose();
    _countryCodeController.dispose();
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
                  _sectionTitle(context, 'Logo del negocio'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      BusinessLogo(
                        logoBase64: _logoBase64,
                        size: 72,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _pickLogo,
                              icon: const Icon(Icons.image_outlined),
                              label: const Text('Seleccionar logo'),
                            ),
                            if (_logoBase64.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: () =>
                                    setState(() => _logoBase64 = ''),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Quitar logo'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Se muestra en el ticket de ingreso y en el comprobante '
                    'de pago. Si no eliges uno, se usa el logo de la app.',
                    style: Theme.of(context).textTheme.bodySmall,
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
                        child: DropdownButtonFormField<String>(
                          initialValue: _currencyLocale,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Formato regional',
                            border: OutlineInputBorder(),
                          ),
                          items: _localeItems(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _currencyLocale = value);
                          },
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
                  DropdownButtonFormField<bool>(
                    initialValue: _currencySymbolOnLeft,
                    decoration: const InputDecoration(
                      labelText: 'Posición del símbolo',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: true,
                        child: Text('Izquierda · \$ 12.500'),
                      ),
                      DropdownMenuItem(
                        value: false,
                        child: Text('Derecha · 12.500 \$'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _currencySymbolOnLeft = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildPreview(context),
                  const SizedBox(height: 24),
                  _sectionTitle(context, 'Mensajería y facturación'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<MessagingApp>(
                    initialValue: _messagingApp,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Aplicación para enviar el recibo',
                      border: OutlineInputBorder(),
                    ),
                    items: MessagingApp.values
                        .map(
                          (app) => DropdownMenuItem(
                            value: app,
                            child: Text(app.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _messagingApp = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _countryCodeController,
                    decoration: const InputDecoration(
                      labelText: 'Código de país para celulares',
                      hintText: '+57',
                      helperText: 'Se antepone al celular del cliente',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      final digits = text.replaceAll('+', '');
                      if (digits.isEmpty ||
                          digits.length > 4 ||
                          int.tryParse(digits) == null) {
                        return 'Ej. +57';
                      }
                      return null;
                    },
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

  List<DropdownMenuItem<String>> _localeItems() {
    final formats = [...AppConstants.regionalFormats];
    if (!formats.any((format) => format.locale == _currencyLocale)) {
      formats.insert(0, (locale: _currencyLocale, label: _currencyLocale));
    }
    return formats
        .map(
          (format) => DropdownMenuItem(
            value: format.locale,
            child: Text(format.label),
          ),
        )
        .toList();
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
                  locale: _currencyLocale,
                  decimalDigits: decimals,
                  symbolOnLeft: _currencySymbolOnLeft,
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
      currencyLocale: _currencyLocale,
      currencyDecimals: int.parse(_decimalsController.text.trim()),
      currencySymbolOnLeft: _currencySymbolOnLeft,
      taxRate: double.parse(_taxController.text.trim()),
      ticketPrefix: _prefixController.text,
      messagingApp: _messagingApp,
      defaultCountryCode: _countryCodeController.text,
      logoBase64: _logoBase64,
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

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final bytes = result.files.single.bytes;
    if (bytes == null || bytes.isEmpty) {
      _showMessage('No se pudo leer la imagen seleccionada');
      return;
    }

    try {
      final logo = await _normalizeLogo(bytes);
      if (!mounted) return;
      setState(() => _logoBase64 = base64Encode(logo));
    } catch (_) {
      if (mounted) _showMessage('No se pudo procesar la imagen');
    }
  }

  /// Reduce el logo a 512 px de ancho para que la configuración no crezca
  /// demasiado y se mantenga liviana en los respaldos.
  Future<Uint8List> _normalizeLogo(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 512);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('No se pudo codificar el logo');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String? _required(String? value) {
    return value == null || value.trim().isEmpty ? 'Requerido' : null;
  }
}
