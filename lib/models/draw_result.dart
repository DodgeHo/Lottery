import 'lottery_type.dart';

class DrawResult {
  DrawResult({
    required this.type,
    required this.issue,
    required this.drawDate,
    required List<int> mainNumbers,
    required List<int> specialNumbers,
    required this.source,
  })  : mainNumbers = List<int>.unmodifiable(mainNumbers),
        specialNumbers = List<int>.unmodifiable(specialNumbers);

  final LotteryType type;
  final String issue;
  final String drawDate;
  final List<int> mainNumbers;
  final List<int> specialNumbers;
  final String source;

  Map<String, dynamic> toMap() {
    return {
      'type': type.shortCode,
      'issue': issue,
      'drawDate': drawDate,
      'mainNumbers': mainNumbers,
      'specialNumbers': specialNumbers,
      'source': source,
    };
  }

  factory DrawResult.fromMap(Map<String, dynamic> map) {
    final rawMain = map['mainNumbers'] as List<dynamic>? ?? const <dynamic>[];
    final rawSpecial = map['specialNumbers'] as List<dynamic>? ?? const <dynamic>[];
    return DrawResult(
      type: LotteryTypeX.fromShortCode(map['type']?.toString() ?? 'ssq'),
      issue: map['issue']?.toString() ?? 'unknown',
      drawDate: map['drawDate']?.toString() ?? '--',
      mainNumbers: rawMain.whereType<num>().map((n) => n.toInt()).toList(),
      specialNumbers: rawSpecial.whereType<num>().map((n) => n.toInt()).toList(),
      source: map['source']?.toString() ?? 'local-cache',
    );
  }

  String get displayText {
    final main = mainNumbers.map((n) => n.toString().padLeft(2, '0')).join(' ');
    final special = specialNumbers.map((n) => n.toString().padLeft(2, '0')).join(' ');
    return '$main + $special';
  }
}
