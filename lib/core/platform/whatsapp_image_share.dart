import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/messaging_app.dart';

/// Comparte una imagen directamente con un número de WhatsApp.
///
/// En Android se usa un canal nativo que abre el chat del número registrado
/// con la imagen adjunta. Si la aplicación no está instalada o la plataforma no
/// es Android, devuelve `false` para que la pantalla use la hoja de compartir
/// del sistema como respaldo.
class WhatsAppImageShare {
  const WhatsAppImageShare._();

  static const MethodChannel _channel =
      MethodChannel('com.josefo.autolavado_admin/share');

  static Future<bool> share({
    required String path,
    required String phone,
    required MessagingApp app,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    if (app == MessagingApp.telegram) return false;

    try {
      final result = await _channel.invokeMethod<bool>(
        'shareImageToWhatsApp',
        {
          'path': path,
          'phone': phone,
          'business': app == MessagingApp.whatsappBusiness,
        },
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
