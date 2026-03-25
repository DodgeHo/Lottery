import 'lottery_ticket.dart';
import 'lottery_type.dart';

class SavedTicketRecord {
  SavedTicketRecord({
    this.id,
    required this.name,
    required this.type,
    required List<LotteryTicket> groups,
    required this.createdAt,
  }) : groups = List<LotteryTicket>.unmodifiable(groups);

  final int? id;
  final String name;
  final LotteryType type;
  final List<LotteryTicket> groups;
  final DateTime createdAt;

  String get summaryText => groups.map((group) => group.displayText).join('  |  ');

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type.shortCode,
      'groups': groups.map((group) => group.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SavedTicketRecord.fromMap(int id, Map<String, dynamic> map) {
    final rawGroups = (map['groups'] as List<dynamic>? ?? const <dynamic>[])
      .whereType<Map>()
      .map((group) => Map<String, dynamic>.from(group))
      .toList();

    return SavedTicketRecord(
      id: id,
      name: map['name']?.toString() ?? '未命名记录',
      type: LotteryTypeX.fromShortCode(map['type']?.toString() ?? 'ssq'),
      groups: rawGroups.map(LotteryTicket.fromMap).toList(),
      createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
