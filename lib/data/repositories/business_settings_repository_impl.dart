import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/business_settings.dart';
import '../../domain/repositories/business_settings_repository.dart';
import '../mappers/business_settings_mapper.dart';

/// Persistencia de la configuración del negocio con `SharedPreferences`.
class BusinessSettingsRepositoryImpl implements BusinessSettingsRepository {
  static const String _key = 'businessSettings';

  @override
  Future<BusinessSettings> get() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.trim().isEmpty) return const BusinessSettings();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const BusinessSettings();
      return BusinessSettingsMapper.fromJson(decoded);
    } on FormatException {
      // Si la preferencia quedó corrupta, se vuelve a los valores por defecto.
      return const BusinessSettings();
    }
  }

  @override
  Future<void> save(BusinessSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(BusinessSettingsMapper.toJson(settings)),
    );
  }
}
