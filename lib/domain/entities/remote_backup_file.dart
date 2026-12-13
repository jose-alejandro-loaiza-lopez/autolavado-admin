/// Archivo de respaldo disponible en la carpeta externa.
class RemoteBackupFile {
  const RemoteBackupFile({required this.name, this.modifiedAt, this.size = 0});

  final String name;
  final DateTime? modifiedAt;
  final int size;

  /// Fecha del día que representa el archivo.
  ///
  /// Acepta el nombre diario histórico y las revisiones versionadas
  /// (`autolavado_AAAA-MM-DD_<revision>.json`).
  DateTime? get day {
    final match = RegExp(
      r'^autolavado_(\d{4})-(\d{2})-(\d{2})(?:_\d+)*\.json$',
    ).firstMatch(name);
    if (match == null) return null;

    final year = int.tryParse(match.group(1)!);
    final month = int.tryParse(match.group(2)!);
    final day = int.tryParse(match.group(3)!);
    if (year == null || month == null || day == null) return null;

    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }
}
