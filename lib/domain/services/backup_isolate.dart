import 'dart:isolate';

import 'backup_codec.dart';

/// Codifica o decodifica respaldos fuera del isolate de UI.
///
/// Las funciones de nivel superior evitan que la clausura capture el estado de
/// un servicio (por ejemplo, su cola interna de `Future`), que no es enviable
/// entre isolates.
Future<String> encodeBackupInIsolate(
  BackupCodec codec,
  BackupPayload payload, {
  bool compact = false,
}) {
  return Isolate.run(() => codec.encode(payload, compact: compact));
}

Future<BackupPayload> decodeBackupInIsolate(
  BackupCodec codec,
  String content,
) {
  return Isolate.run(() => codec.decode(content));
}
