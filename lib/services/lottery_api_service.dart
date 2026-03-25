import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/draw_result.dart';
import '../models/lottery_type.dart';

class LotteryApiService {
  LotteryApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<DrawResult> fetchLatest(LotteryType type) async {
    final draws = await fetchRecentHistory(type, count: 1);
    if (draws.isEmpty) {
      throw Exception('未获取到 ${type.displayName} 最新开奖数据。');
    }
    return draws.first;
  }

  Future<List<DrawResult>> fetchRecentHistory(LotteryType type, {int count = 50}) async {
    final uri = _buildHistoryUri(type, count);

    try {
      final response = await _client.get(
        uri,
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36',
          'Accept': 'application/json,text/plain,*/*',
        },
      );

      if (response.statusCode != 200) {
        if (type == LotteryType.doubleColorBall) {
          return _fetchSsqFallback(count);
        }
        if (type == LotteryType.superLotto) {
          return _fetchDltFallback(count);
        }
        throw Exception('接口访问失败: HTTP ${response.statusCode}');
      }

      final body = _decodeResponseText(response);
      final dynamic decoded = jsonDecode(body);

      switch (type) {
        case LotteryType.doubleColorBall:
          return _parseSsqList(decoded);
        case LotteryType.superLotto:
          return _parseDltList(decoded);
      }
    } on http.ClientException catch (e) {
      if (type == LotteryType.doubleColorBall && e.message.contains('Redirect loop')) {
        return _fetchSsqFallback(count);
      }
      if (type == LotteryType.superLotto) {
        return _fetchDltFallback(count);
      }
      rethrow;
    } on FormatException {
      if (type == LotteryType.doubleColorBall) {
        return _fetchSsqFallback(count);
      }
      if (type == LotteryType.superLotto) {
        return _fetchDltFallback(count);
      }
      rethrow;
    }
  }

  Future<List<DrawResult>> _fetchSsqFallback(int count) async {
    Object? zhcwError;
    try {
      return await _fetchSsqFallbackFromZhcw(count);
    } catch (e) {
      zhcwError = e;
    }

    try {
      return await _fetchSsqFallbackFrom500(count);
    } catch (e) {
      throw Exception('双色球兜底接口均失败：zhcw=$zhcwError; 500.com=$e');
    }
  }

  Future<List<DrawResult>> _fetchSsqFallbackFromZhcw(int count) async {
    final pageSize = count.clamp(1, 1000).toString();
    final uri = Uri.https(
      'jc.zhcw.com',
      '/port/client_json.php',
      {
        'transactionType': '10001001',
        'lotteryId': '1',
        'type': '0',
        'pageNum': '1',
        'pageSize': pageSize,
        'issueCount': pageSize,
        'callback': 'cb',
      },
    );

    final response = await _client.get(
      uri,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36',
        'Accept': '*/*',
        'Referer': 'https://www.zhcw.com/kjxx/ssq/',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('双色球 zhcw 兜底接口访问失败: HTTP ${response.statusCode}');
    }

    final rawText = _decodeResponseText(response);
    final jsonText = _unwrapJsonp(rawText);
    final dynamic decoded = jsonDecode(jsonText);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('双色球 zhcw 返回格式异常，不是对象。');
    }

    final rawData = decoded['data'];
    if (rawData is! List) {
      throw const FormatException('双色球 zhcw 返回格式异常，未找到 data 列表。');
    }

    final draws = <DrawResult>[];
    for (final item in rawData.whereType<Map<String, dynamic>>()) {
      final issue = _readAnyString(item, const ['issue', 'code']) ?? '';
      final date = _readAnyString(item, const ['openTime', 'date']) ?? '--';
      final main = _extractNumbers(item['frontWinningNum']);
      final blue = _extractNumbers(item['backWinningNum']);

      if (issue.isEmpty || main.length < 6 || blue.isEmpty) {
        continue;
      }

      final mainNumbers = main.take(6).toList()..sort();
      draws.add(
        DrawResult(
          type: LotteryType.doubleColorBall,
          issue: issue,
          drawDate: date,
          mainNumbers: mainNumbers,
          specialNumbers: <int>[blue.first],
          source: 'zhcw.com',
        ),
      );

      if (draws.length >= count) {
        break;
      }
    }

    if (draws.isEmpty) {
      throw const FormatException('双色球 zhcw 兜底接口解析失败，未获得开奖数据。');
    }

    return draws;
  }

  Future<List<DrawResult>> _fetchSsqFallbackFrom500(int count) async {
    final uri = Uri.https('datachart.500.com', '/ssq/history/newinc/history.php');
    final response = await _client.get(
      uri,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36',
        'Accept': 'text/html,*/*',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('双色球兜底接口访问失败: HTTP ${response.statusCode}');
    }

    final html = _decodeResponseText(response);
    final rowReg = RegExp(r'<tr class="t_tr1">(.*?)</tr>', dotAll: true);
    final cellReg = RegExp(r'<td[^>]*>(.*?)</td>', dotAll: true);
    final rows = rowReg.allMatches(html);

    final draws = <DrawResult>[];
    for (final row in rows) {
      final rowHtml = row.group(1) ?? '';
      final cells = cellReg
          .allMatches(rowHtml)
          .map((match) => _cleanHtmlCell(match.group(1) ?? ''))
          .toList();

      if (cells.length < 8) {
        continue;
      }

      final issue = cells[0];
      final main = <int>[];
      for (var i = 1; i <= 6; i++) {
        final n = int.tryParse(cells[i]);
        if (n != null) {
          main.add(n);
        }
      }
      final blue = int.tryParse(cells[7]);
      final drawDate = cells.isNotEmpty ? cells.last : '--';

      if (issue.isEmpty || main.length != 6 || blue == null) {
        continue;
      }

      main.sort();
      draws.add(
        DrawResult(
          type: LotteryType.doubleColorBall,
          issue: issue,
          drawDate: drawDate,
          mainNumbers: main,
          specialNumbers: <int>[blue],
          source: 'datachart.500.com',
        ),
      );

      if (draws.length >= count) {
        break;
      }
    }

    if (draws.isEmpty) {
      throw const FormatException('双色球兜底接口解析失败，未获得开奖数据。');
    }

    return draws;
  }

  Future<List<DrawResult>> _fetchDltFallback(int count) async {
    try {
      return await _fetchDltFromMLottery(count);
    } catch (e) {
      throw Exception('大乐透 m.lottery.gov.cn 兜底失败: $e');
    }
  }

  Future<List<DrawResult>> _fetchDltFromMLottery(int count) async {
    final pageSize = count.clamp(1, 100).toString();
    final uri = Uri.https(
      'webapi.sporttery.cn',
      '/gateway/lottery/getHistoryPageListV1.qry',
      {
        'gameNo': '85',
        'provinceId': '0',
        'pageSize': pageSize,
        'pageNo': '1',
      },
    );

    final response = await _client.get(
      uri,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1',
        'Accept': 'application/json,text/plain,*/*',
        'Referer': 'https://m.lottery.gov.cn/mkjdlt/',
        'Accept-Encoding': 'identity',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('大乐透 m.lottery.gov.cn 兜底接口访问失败: HTTP ${response.statusCode}');
    }

    final body = _decodeResponseText(response);
    final dynamic decoded = jsonDecode(body);
    return _parseDltList(decoded, source: 'm.lottery.gov.cn');
  }

  String _cleanHtmlCell(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', '')
        .replaceAll('&amp;', '&')
        .trim();
  }

  String _decodeResponseText(http.Response response) {
    return utf8.decode(response.bodyBytes, allowMalformed: true);
  }

  String _unwrapJsonp(String text) {
    final jsonpMatch = RegExp(r'^[^(]*\((.*)\)\s*;?$', dotAll: true).firstMatch(text.trim());
    if (jsonpMatch != null) {
      return jsonpMatch.group(1) ?? '{}';
    }
    return text;
  }

  Uri _buildHistoryUri(LotteryType type, int count) {
    switch (type) {
      case LotteryType.doubleColorBall:
        return Uri.https(
          'www.cwl.gov.cn',
          '/cwl_admin/kjxx/findDrawNotice',
          {
            'name': 'ssq',
            'issueCount': '$count',
          },
        );
      case LotteryType.superLotto:
        return Uri.https(
          'webapi.sporttery.cn',
          '/gateway/lottery/getHistoryPageListV1.qry',
          {
            'gameNo': '85',
            'provinceId': '0',
            'pageSize': '$count',
            'pageNo': '1',
            'isVerify': '1',
          },
        );
    }
  }

  List<DrawResult> _parseSsqList(dynamic decoded) {
    final items = _pickRecordList(decoded);
    return items.map(_parseSsqMap).toList();
  }

  DrawResult _parseSsqMap(Map<String, dynamic> first) {
    final issue = _readAnyString(first, const ['code', 'issue', 'stage', 'lotteryDrawNum']) ?? 'unknown';
    final date = _readAnyString(first, const ['date', 'openDate', 'lotteryDrawTime']) ?? '--';

    final all = <int>[];
    all.addAll(_extractNumbers(first['red']));
    all.addAll(_extractNumbers(first['redBalls']));
    all.addAll(_extractNumbers(first['result']));

    if (all.length < 6) {
      throw const FormatException('双色球接口返回格式异常，未找到红球。');
    }

    final mainNumbers = all.take(6).toList()..sort();
    final blue = _extractNumbers(first['blue']);
    final special = blue.isNotEmpty
        ? <int>[blue.first]
        : all.length >= 7
            ? <int>[all[6]]
            : throw const FormatException('双色球接口返回格式异常，未找到蓝球。');

    return DrawResult(
      type: LotteryType.doubleColorBall,
      issue: issue,
      drawDate: date,
      mainNumbers: mainNumbers,
      specialNumbers: special,
      source: 'cwl.gov.cn',
    );
  }

  List<DrawResult> _parseDltList(dynamic decoded, {String source = 'sporttery.cn'}) {
    final items = _pickRecordList(decoded);
    return items.map((item) => _parseDltMap(item, source: source)).toList();
  }

  DrawResult _parseDltMap(Map<String, dynamic> first, {required String source}) {
    final issue = _readAnyString(first, const ['lotteryDrawNum', 'issue', 'stage', 'code']) ?? 'unknown';
    final date = _readAnyString(first, const ['lotteryDrawTime', 'date', 'openDate']) ?? '--';

    final values = <int>[];
    values.addAll(_extractNumbers(first['lotteryDrawResult']));
    values.addAll(_extractNumbers(first['result']));

    if (values.length < 7) {
      throw const FormatException('大乐透接口返回格式异常，未找到完整号码。');
    }

    final mainNumbers = values.take(5).toList()..sort();
    final specialNumbers = values.skip(5).take(2).toList()..sort();

    return DrawResult(
      type: LotteryType.superLotto,
      issue: issue,
      drawDate: date,
      mainNumbers: mainNumbers,
      specialNumbers: specialNumbers,
      source: source,
    );
  }

  List<Map<String, dynamic>> _pickRecordList(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final candidates = <dynamic>[
        decoded['result'],
        decoded['value'],
        decoded['list'],
        decoded['data'],
      ];

      for (final c in candidates) {
        final list = _listFromCandidate(c);
        if (list.isNotEmpty) return list;
      }

      return <Map<String, dynamic>>[decoded];
    }

    throw const FormatException('接口返回不是 JSON 对象。');
  }

  List<Map<String, dynamic>> _listFromCandidate(dynamic candidate) {
    if (candidate is List) {
      return candidate.whereType<Map<String, dynamic>>().toList();
    }

    if (candidate is Map<String, dynamic>) {
      if (candidate['list'] is List && (candidate['list'] as List).isNotEmpty) {
        return (candidate['list'] as List).whereType<Map<String, dynamic>>().toList();
      }
      if (candidate['result'] is List && (candidate['result'] as List).isNotEmpty) {
        return (candidate['result'] as List).whereType<Map<String, dynamic>>().toList();
      }
      return <Map<String, dynamic>>[candidate];
    }

    return const <Map<String, dynamic>>[];
  }

  String? _readAnyString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is num) {
        return value.toString();
      }
    }
    return null;
  }

  List<int> _extractNumbers(dynamic value) {
    if (value == null) return const [];
    if (value is List) {
      return value
          .whereType<num>()
          .map((n) => n.toInt())
          .toList();
    }
    final text = value.toString();
    return RegExp(r'\d+').allMatches(text).map((m) => int.parse(m.group(0)!)).toList();
  }
}
