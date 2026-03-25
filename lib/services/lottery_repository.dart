import 'package:sembast/sembast.dart';

import '../db.dart';
import '../models/draw_result.dart';
import '../models/lottery_type.dart';
import '../models/saved_ticket_record.dart';

class LotteryRepository {
  LotteryRepository();

  Database? _db;
  final StoreRef<String, Map<String, dynamic>> _drawStore = stringMapStoreFactory.store('draw_results');
  final StoreRef<int, Map<String, dynamic>> _recordStore = intMapStoreFactory.store('ticket_records');

  Future<void> initialize() async {
    _db ??= await openLotteryDatabase();
  }

  Future<void> upsertDrawResults(List<DrawResult> draws) async {
    await initialize();
    final db = _db!;
    final records = <String, Map<String, dynamic>>{};
    for (final draw in draws) {
      records[_drawKey(draw.type, draw.issue)] = draw.toMap();
    }
    await _drawStore.records(records.keys).put(db, records.values.toList());
  }

  Future<DrawResult?> getLatestDraw(LotteryType type) async {
    final draws = await listRecentDraws(type, limit: 1);
    return draws.isEmpty ? null : draws.first;
  }

  Future<DrawResult?> getDrawByIssue(LotteryType type, String issue) async {
    await initialize();
    final map = await _drawStore.record(_drawKey(type, issue)).get(_db!);
    return map == null ? null : DrawResult.fromMap(map);
  }

  Future<List<DrawResult>> listRecentDraws(LotteryType type, {int limit = 20}) async {
    await initialize();
    final records = await _drawStore.find(
      _db!,
      finder: Finder(
        filter: Filter.equals('type', type.shortCode),
        sortOrders: [SortOrder('issue', false), SortOrder('drawDate', false)],
        limit: limit,
      ),
    );
    return records.map((record) => DrawResult.fromMap(record.value)).toList();
  }

  Future<int> saveTicketRecord(SavedTicketRecord record) async {
    await initialize();
    if (record.id != null) {
      await _recordStore.record(record.id!).put(_db!, record.toMap());
      return record.id!;
    }
    return _recordStore.add(_db!, record.toMap());
  }

  Future<List<SavedTicketRecord>> listTicketRecords({LotteryType? type}) async {
    await initialize();
    final finder = Finder(
      filter: type == null ? null : Filter.equals('type', type.shortCode),
      sortOrders: [SortOrder('createdAt', false)],
    );
    final records = await _recordStore.find(_db!, finder: finder);
    return records.map((record) => SavedTicketRecord.fromMap(record.key, record.value)).toList();
  }

  Future<void> deleteTicketRecord(int id) async {
    await initialize();
    await _recordStore.record(id).delete(_db!);
  }

  String _drawKey(LotteryType type, String issue) => '${type.shortCode}_$issue';
}
