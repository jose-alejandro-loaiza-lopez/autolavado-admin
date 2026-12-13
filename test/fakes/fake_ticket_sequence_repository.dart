import 'package:autolavado_admin/domain/repositories/ticket_sequence_repository.dart';

class FakeTicketSequenceRepository implements TicketSequenceRepository {
  final Map<String, int> _sequences = {};

  @override
  Future<int> next({required String prefix, required int minimum}) async {
    final stored = _sequences[prefix] ?? 0;
    final next = (stored > minimum ? stored : minimum) + 1;
    _sequences[prefix] = next;
    return next;
  }
}
