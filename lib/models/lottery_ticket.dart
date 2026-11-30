import 'lottery_type.dart';

class LotteryTicket {
  LotteryTicket({
    required this.type,
    required List<int> mainNumbers,
    required List<int> specialNumbers,
  })  : mainNumbers = List<int>.unmodifiable(mainNumbers),
        specialNumbers = List<int>.unmodifiable(specialNumbers);

  final LotteryType type;
  final List<int> mainNumbers;
  final List<int> specialNumbers;

  bool get isCompound =>
      mainNumbers.length > type.mainCount || specialNumbers.length > type.specialCount;

  Map<String, dynamic> toMap() {
    return {
      'type': type.shortCode,
      'mainNumbers': mainNumbers,
      'specialNumbers': specialNumbers,
    };
  }

  factory LotteryTicket.fromMap(Map<String, dynamic> map) {
    final rawMain = map['mainNumbers'] as List<dynamic>? ?? const <dynamic>[];
    final rawSpecial = map['specialNumbers'] as List<dynamic>? ?? const <dynamic>[];
    return LotteryTicket(
      type: LotteryTypeX.fromShortCode(map['type']?.toString() ?? 'ssq'),
      mainNumbers: rawMain.whereType<num>().map((n) => n.toInt()).toList(),
      specialNumbers: rawSpecial.whereType<num>().map((n) => n.toInt()).toList(),
    );
  }

  String get displayText {
    final main = mainNumbers.map((n) => n.toString().padLeft(2, '0')).join(' ');
    final special = specialNumbers.map((n) => n.toString().padLeft(2, '0')).join(' ');
    return '$main + $special';
  }
}
