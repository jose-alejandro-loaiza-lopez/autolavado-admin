import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Muestra el logo configurado por el negocio.
///
/// Si no hay un logo personalizado usa el ícono de la aplicación, que también
/// es el valor por defecto en Ajustes.
class BusinessLogo extends StatefulWidget {
  const BusinessLogo({
    super.key,
    this.logoBase64 = '',
    this.size = 80,
  });

  final String logoBase64;
  final double size;

  @override
  State<BusinessLogo> createState() => _BusinessLogoState();
}

class _BusinessLogoState extends State<BusinessLogo> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant BusinessLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.logoBase64 != widget.logoBase64) _decode();
  }

  void _decode() {
    final value = widget.logoBase64.trim();
    if (value.isEmpty) {
      _bytes = null;
      return;
    }
    try {
      _bytes = base64Decode(value);
    } catch (_) {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Image.asset(
      'assets/icon/app_icon.png',
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
    );
  }
}
