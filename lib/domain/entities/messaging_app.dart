/// Aplicación de mensajería usada para contactar al cliente.
///
/// El negocio elige una preferencia en Ajustes y el recibo abre esa aplicación
/// con el celular del cliente.
enum MessagingApp {
  whatsapp('whatsapp', 'WhatsApp'),
  whatsappBusiness('whatsapp_business', 'WhatsApp Business'),
  telegram('telegram', 'Telegram');

  const MessagingApp(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static MessagingApp fromDb(String? value) {
    for (final app in values) {
      if (app.dbValue == value) return app;
    }
    return whatsapp;
  }
}
