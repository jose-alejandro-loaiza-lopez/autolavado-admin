/// Configuración del respaldo automático fuera del dispositivo.
class AutoBackupSettings {
  const AutoBackupSettings({
    this.enabled = false,
    this.folderUri,
    this.folderLabel,
    this.lastBackupAt,
    this.lastError,
    this.pendingReason,
  });

  /// Indica si el respaldo automático está activo.
  final bool enabled;

  /// URI persistente de la carpeta SAF elegida por el usuario.
  final String? folderUri;

  /// Nombre legible de la carpeta elegida.
  final String? folderLabel;

  /// Momento del último respaldo guardado correctamente.
  final DateTime? lastBackupAt;

  /// Último error registrado al intentar respaldar.
  final String? lastError;

  /// Motivo del último movimiento que quedó pendiente de respaldar.
  ///
  /// Se conserva para reintentar al abrir la aplicación si el envío anterior
  /// no terminó (por ejemplo, si la app se cerró o no había conexión).
  final String? pendingReason;

  bool get isConfigured => folderUri != null && folderUri!.trim().isNotEmpty;

  static const Object _unset = Object();

  AutoBackupSettings copyWith({
    bool? enabled,
    String? folderUri,
    String? folderLabel,
    Object? lastBackupAt = _unset,
    Object? lastError = _unset,
    Object? pendingReason = _unset,
  }) {
    return AutoBackupSettings(
      enabled: enabled ?? this.enabled,
      folderUri: folderUri ?? this.folderUri,
      folderLabel: folderLabel ?? this.folderLabel,
      lastBackupAt: identical(lastBackupAt, _unset)
          ? this.lastBackupAt
          : lastBackupAt as DateTime?,
      lastError: identical(lastError, _unset)
          ? this.lastError
          : lastError as String?,
      pendingReason: identical(pendingReason, _unset)
          ? this.pendingReason
          : pendingReason as String?,
    );
  }
}

/// Carpeta de destino devuelta por el selector del sistema.
class AutoBackupFolder {
  const AutoBackupFolder({required this.uri, required this.label});

  final String uri;
  final String label;
}
