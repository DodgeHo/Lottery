import '../models/lottery_ticket.dart';
import '../models/lottery_type.dart';
import 'ticket_recognizer.dart';
import 'ticket_recognizer_factory_native.dart'
    if (dart.library.html) 'ticket_recognizer_factory_web.dart';

abstract class TicketParser {
  LotteryTicket parseFromText({required LotteryType type, required String input});
  List<LotteryTicket> parseMultipleFromText({required LotteryType type, required String input});
  List<LotteryTicket> parseMultipleFromOcrText({required LotteryType type, required String ocrText});
  Future<List<LotteryTicket>> parseMultipleFromImageBytes({
    required LotteryType type,
    required List<int> imageBytes,
  });

  Future<LotteryTicket> parseFromImageBytes({
    required LotteryType type,
    required List<int> imageBytes,
  });
}

class DefaultTicketParser implements TicketParser {
  DefaultTicketParser({TicketRecognizer? recognizer})
  : _recognizer = recognizer ?? createDefaultRecognizer();

  final TicketRecognizer _recognizer;

  @override
  LotteryTicket parseFromText({required LotteryType type, required String input}) {
    final values = RegExp(r'\d+').allMatches(input).map((m) => int.parse(m.group(0)!)).toList();

    final expectedTotal = type.mainCount + type.specialCount;
    if (values.length != expectedTotal) {
      throw FormatException('号码数量不对，需要 $expectedTotal 个数字。');
    }

    final mainNumbers = values.take(type.mainCount).toList()..sort();
    final specialNumbers = values.skip(type.mainCount).toList()..sort();

    _validateRange(
      numbers: mainNumbers,
      min: type.mainMin,
      max: type.mainMax,
      zoneName: '前区/红球',
    );
    _validateRange(
      numbers: specialNumbers,
      min: type.specialMin,
      max: type.specialMax,
      zoneName: '后区/蓝球',
    );

    if (mainNumbers.toSet().length != mainNumbers.length) {
      throw const FormatException('前区/红球存在重复号码。');
    }
    if (specialNumbers.toSet().length != specialNumbers.length) {
      throw const FormatException('后区/蓝球存在重复号码。');
    }

    return LotteryTicket(
      type: type,
      mainNumbers: mainNumbers,
      specialNumbers: specialNumbers,
    );
  }

  @override
  List<LotteryTicket> parseMultipleFromText({required LotteryType type, required String input}) {
    final lines = input
        .split(RegExp(r'\r?\n|;|；'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      throw const FormatException('没有可导入的号码组。');
    }

    final groups = lines.map((line) => parseFromText(type: type, input: line)).toList();
    if (groups.length > type.maxGroups) {
      throw FormatException('单张票最多支持 ${type.maxGroups} 组号码。');
    }
    return groups;
  }

  @override
  List<LotteryTicket> parseMultipleFromOcrText({required LotteryType type, required String ocrText}) {
    final lines = ocrText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final groups = <LotteryTicket>[];
    for (final line in lines) {
      final fromLine = _tryParseSingleTicketFromValues(type: type, values: _extractNumbers(line));
      if (fromLine != null) {
        groups.add(fromLine);
      }
    }

    if (groups.isEmpty) {
      final fallback = _extractFromGlobalStream(type: type, values: _extractNumbers(ocrText));
      groups.addAll(fallback);
    }

    final deduplicated = <LotteryTicket>[];
    final seen = <String>{};
    for (final ticket in groups) {
      final key = '${ticket.type.shortCode}:${ticket.displayText}';
      if (seen.add(key)) {
        deduplicated.add(ticket);
      }
    }

    if (deduplicated.isEmpty) {
      throw const FormatException('OCR 文本中未提取到有效号码，请检查清晰度或先手动修正 OCR 文本。');
    }

    if (deduplicated.length > type.maxGroups) {
      return deduplicated.take(type.maxGroups).toList();
    }

    return deduplicated;
  }

  @override
  Future<LotteryTicket> parseFromImageBytes({
    required LotteryType type,
    required List<int> imageBytes,
  }) async {
    final text = await _recognizer.recognizeFromImageBytes(imageBytes);
    return parseFromText(type: type, input: text);
  }

  @override
  Future<List<LotteryTicket>> parseMultipleFromImageBytes({
    required LotteryType type,
    required List<int> imageBytes,
  }) async {
    final text = await _recognizer.recognizeFromImageBytes(imageBytes);
    return parseMultipleFromOcrText(type: type, ocrText: text);
  }

  List<int> _extractNumbers(String text) {
    return RegExp(r'\d+')
        .allMatches(text)
        .map((m) => int.parse(m.group(0)!))
        .toList();
  }

  LotteryTicket? _tryParseSingleTicketFromValues({
    required LotteryType type,
    required List<int> values,
  }) {
    final expected = type.mainCount + type.specialCount;
    if (values.length < expected) {
      return null;
    }

    for (var i = 0; i <= values.length - expected; i++) {
      final chunk = values.sublist(i, i + expected);
      final candidate = _buildTicketIfValid(type: type, values: chunk);
      if (candidate != null) {
        return candidate;
      }
    }
    return null;
  }

  List<LotteryTicket> _extractFromGlobalStream({
    required LotteryType type,
    required List<int> values,
  }) {
    final expected = type.mainCount + type.specialCount;
    final groups = <LotteryTicket>[];

    var cursor = 0;
    while (cursor <= values.length - expected && groups.length < type.maxGroups) {
      LotteryTicket? matched;
      var nextCursor = cursor + 1;
      for (var i = cursor; i <= values.length - expected; i++) {
        final chunk = values.sublist(i, i + expected);
        final candidate = _buildTicketIfValid(type: type, values: chunk);
        if (candidate != null) {
          matched = candidate;
          nextCursor = i + expected;
          break;
        }
      }
      if (matched == null) {
        break;
      }
      groups.add(matched);
      cursor = nextCursor;
    }

    return groups;
  }

  LotteryTicket? _buildTicketIfValid({
    required LotteryType type,
    required List<int> values,
  }) {
    final mainNumbers = values.take(type.mainCount).toList()..sort();
    final specialNumbers = values.skip(type.mainCount).toList()..sort();

    if (!_isInRange(mainNumbers, type.mainMin, type.mainMax)) {
      return null;
    }
    if (!_isInRange(specialNumbers, type.specialMin, type.specialMax)) {
      return null;
    }
    if (mainNumbers.toSet().length != mainNumbers.length) {
      return null;
    }
    if (specialNumbers.toSet().length != specialNumbers.length) {
      return null;
    }

    return LotteryTicket(
      type: type,
      mainNumbers: mainNumbers,
      specialNumbers: specialNumbers,
    );
  }

  bool _isInRange(List<int> numbers, int min, int max) {
    for (final value in numbers) {
      if (value < min || value > max) {
        return false;
      }
    }
    return true;
  }

  void _validateRange({
    required List<int> numbers,
    required int min,
    required int max,
    required String zoneName,
  }) {
    for (final n in numbers) {
      if (n < min || n > max) {
        throw FormatException('$zoneName号码超出范围: $n (允许 $min-$max)');
      }
    }
  }
}
