import '../../domain/repositories/ticket_sequence_repository.dart';
import '../local/app_database.dart';

/// Consecutivo de tickets persistido en SQLite.
///
/// La lectura y el incremento ocurren dentro de una transacción, por lo que dos
/// creaciones simultáneas no pueden recibir el mismo número.
class TicketSequenceRepositoryImpl implements TicketSequenceRepository {
  TicketSequenceRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Future<int> next({required String prefix, required int minimum}) async {
    final db = await _database.database;
    return db.transaction<int>((txn) async {
      final rows = await txn.query(
        'ticket_sequence',
        columns: ['next_value'],
        where: 'prefix = ?',
        whereArgs: [prefix],
        limit: 1,
      );
      final stored = rows.isEmpty ? 0 : (rows.first['next_value'] as int? ?? 0);
      final next = (stored > minimum ? stored : minimum) + 1;

      if (rows.isEmpty) {
        await txn.insert('ticket_sequence', {
          'prefix': prefix,
          'next_value': next,
        });
      } else {
        await txn.update(
          'ticket_sequence',
          {'next_value': next},
          where: 'prefix = ?',
          whereArgs: [prefix],
        );
      }
      return next;
    });
  }
}
