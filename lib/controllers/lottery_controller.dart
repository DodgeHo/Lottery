import 'package:flutter/foundation.dart';

import '../models/draw_result.dart';
import '../models/group_check_result.dart';
import '../models/lottery_ticket.dart';
import '../models/lottery_type.dart';
import '../models/saved_ticket_record.dart';
import '../services/lottery_api_service.dart';
import '../services/lottery_repository.dart';
import '../services/prize_checker.dart';
import '../services/ticket_parser.dart';

class LotteryController extends ChangeNotifier {
  LotteryController({
    LotteryApiService? apiService,
    TicketParser? parser,
    PrizeChecker? checker,
    LotteryRepository? repository,
  })  : _apiService = apiService ?? LotteryApiService(),
        _parser = parser ?? DefaultTicketParser(),
        _checker = checker ?? PrizeChecker(),
        _repository = repository ?? LotteryRepository() {
    _bootstrap();
  }

  final LotteryApiService _apiService;
  final TicketParser _parser;
  final PrizeChecker _checker;
  final LotteryRepository _repository;

  LotteryType selectedType = LotteryType.doubleColorBall;
  List<int> selectedMainNumbers = <int>[];
  List<int> selectedSpecialNumbers = <int>[];
  List<LotteryTicket> draftGroups = <LotteryTicket>[];
  List<SavedTicketRecord> savedRecords = <SavedTicketRecord>[];
  List<DrawResult> cachedDraws = <DrawResult>[];
  DrawResult? comparedDraw;
  List<GroupCheckResult> checkResults = <GroupCheckResult>[];
  String? errorMessage;
  bool isLoading = false;
  bool isBootstrapping = true;

  Future<void> _bootstrap() async {
    await _repository.initialize();
    await _reloadCachedState();
    isBootstrapping = false;
    notifyListeners();
  }

  void changeType(LotteryType type) {
    selectedType = type;
    selectedMainNumbers = <int>[];
    selectedSpecialNumbers = <int>[];
    draftGroups = <LotteryTicket>[];
    comparedDraw = null;
    checkResults = <GroupCheckResult>[];
    errorMessage = null;
    _reloadCachedState();
  }

  void toggleMainNumber(int number) {
    _toggleSelection(
      numbers: selectedMainNumbers,
      maxCount: selectedType.mainCount,
      number: number,
      zoneName: '主号码',
    );
  }

  void toggleSpecialNumber(int number) {
    _toggleSelection(
      numbers: selectedSpecialNumbers,
      maxCount: selectedType.specialCount,
      number: number,
      zoneName: '特殊号码',
    );
  }

  void clearSelections() {
    selectedMainNumbers = <int>[];
    selectedSpecialNumbers = <int>[];
    errorMessage = null;
    notifyListeners();
  }

  void buildTicketFromInput(String input) {
    try {
      final groups = _parser.parseMultipleFromText(type: selectedType, input: input);
      if (draftGroups.length + groups.length > selectedType.maxGroups) {
        throw FormatException('单张票最多支持 ${selectedType.maxGroups} 组号码。');
      }
      draftGroups = <LotteryTicket>[...draftGroups, ...groups];
      if (groups.isNotEmpty) {
        selectedMainNumbers = groups.last.mainNumbers.toList();
        selectedSpecialNumbers = groups.last.specialNumbers.toList();
      }
      comparedDraw = null;
      checkResults = <GroupCheckResult>[];
      errorMessage = null;
    } on FormatException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = '号码解析失败，请检查输入格式。';
    }
    notifyListeners();
  }

  void buildTicketFromOcrText(String ocrText) {
    try {
      final groups = _parser.parseMultipleFromOcrText(type: selectedType, ocrText: ocrText);
      if (draftGroups.length + groups.length > selectedType.maxGroups) {
        throw FormatException('单张票最多支持 ${selectedType.maxGroups} 组号码。');
      }
      draftGroups = <LotteryTicket>[...draftGroups, ...groups];
      if (groups.isNotEmpty) {
        selectedMainNumbers = groups.last.mainNumbers.toList();
        selectedSpecialNumbers = groups.last.specialNumbers.toList();
      }
      comparedDraw = null;
      checkResults = <GroupCheckResult>[];
      errorMessage = null;
    } on FormatException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'OCR 导入失败，请检查识别文本后重试。';
    }
    notifyListeners();
  }

  Future<void> buildTicketFromImageBytes(List<int> imageBytes) async {
    await _runBusy(() async {
      final groups = await _parser.parseMultipleFromImageBytes(type: selectedType, imageBytes: imageBytes);
      if (draftGroups.length + groups.length > selectedType.maxGroups) {
        throw FormatException('单张票最多支持 ${selectedType.maxGroups} 组号码。');
      }
      draftGroups = <LotteryTicket>[...draftGroups, ...groups];
      if (groups.isNotEmpty) {
        selectedMainNumbers = groups.last.mainNumbers.toList();
        selectedSpecialNumbers = groups.last.specialNumbers.toList();
      }
      comparedDraw = null;
      checkResults = <GroupCheckResult>[];
      errorMessage = null;
    });
  }

  void addCurrentGroup() {
    final currentGroup = _ticketFromSelectionsOrNull();
    if (currentGroup == null) {
      errorMessage = '当前号码未选满，无法加入。';
      notifyListeners();
      return;
    }

    if (draftGroups.length >= selectedType.maxGroups) {
      errorMessage = '单张票最多支持 ${selectedType.maxGroups} 组号码。';
      notifyListeners();
      return;
    }

    draftGroups = <LotteryTicket>[...draftGroups, currentGroup];
    selectedMainNumbers = <int>[];
    selectedSpecialNumbers = <int>[];
    comparedDraw = null;
    checkResults = <GroupCheckResult>[];
    errorMessage = null;
    notifyListeners();
  }

  void removeDraftGroup(int index) {
    if (index < 0 || index >= draftGroups.length) {
      return;
    }
    final updated = draftGroups.toList()..removeAt(index);
    draftGroups = updated;
    comparedDraw = null;
    checkResults = <GroupCheckResult>[];
    notifyListeners();
  }

  void clearDraftGroups() {
    draftGroups = <LotteryTicket>[];
    comparedDraw = null;
    checkResults = <GroupCheckResult>[];
    errorMessage = null;
    notifyListeners();
  }

  void loadSavedRecord(SavedTicketRecord record) {
    selectedType = record.type;
    draftGroups = record.groups.toList();
    selectedMainNumbers = <int>[];
    selectedSpecialNumbers = <int>[];
    comparedDraw = null;
    checkResults = <GroupCheckResult>[];
    errorMessage = null;
    _reloadCachedState();
  }

  Future<void> saveCurrentRecord(String rawName) async {
    if (draftGroups.isEmpty) {
      errorMessage = '请先生成至少 1 组号码再保存。';
      notifyListeners();
      return;
    }

    final name = rawName.trim().isEmpty ? _defaultRecordName() : rawName.trim();
    final record = SavedTicketRecord(
      name: name,
      type: selectedType,
      groups: draftGroups,
      createdAt: DateTime.now(),
    );

    await _repository.saveTicketRecord(record);
    await _loadSavedRecords();
    errorMessage = null;
    notifyListeners();
  }

  Future<void> deleteSavedRecord(int id) async {
    await _repository.deleteTicketRecord(id);
    await _loadSavedRecords();
    notifyListeners();
  }

  Future<void> syncRecentDraws({int count = 50}) async {
    await _runBusy(() async {
      final draws = await _apiService.fetchRecentHistory(selectedType, count: count);
      await _repository.upsertDrawResults(draws);
      cachedDraws = await _repository.listRecentDraws(selectedType, limit: 20);
    });
  }

  Future<void> fetchLatestAndEvaluate() async {
    if (draftGroups.isEmpty) {
      errorMessage = '请先录入 1 到 5 组号码。';
      notifyListeners();
      return;
    }

    await _runBusy(() async {
      final draw = await _resolveLatestDraw();
      _setCheckResults(draw: draw, groups: draftGroups);
    });
  }

  Future<void> evaluateCurrentByIssue(String issue) async {
    if (draftGroups.isEmpty) {
      errorMessage = '请先录入 1 到 5 组号码。';
      notifyListeners();
      return;
    }

    await _runBusy(() async {
      final draw = await _resolveIssueDraw(issue);
      _setCheckResults(draw: draw, groups: draftGroups);
    });
  }

  Future<void> evaluateSavedRecordLatest(SavedTicketRecord record) async {
    await _runBusy(() async {
      final draw = await _resolveLatestDraw(type: record.type);
      _setCheckResults(draw: draw, groups: record.groups);
      selectedType = record.type;
      cachedDraws = await _repository.listRecentDraws(record.type, limit: 20);
    });
  }

  Future<void> evaluateSavedRecordByIssue(SavedTicketRecord record, String issue) async {
    await _runBusy(() async {
      final draw = await _resolveIssueDraw(issue, type: record.type);
      _setCheckResults(draw: draw, groups: record.groups);
      selectedType = record.type;
      cachedDraws = await _repository.listRecentDraws(record.type, limit: 20);
    });
  }

  Future<void> _reloadCachedState() async {
    await _loadSavedRecords();
    cachedDraws = await _repository.listRecentDraws(selectedType, limit: 20);
    notifyListeners();
  }

  Future<void> _loadSavedRecords() async {
    savedRecords = await _repository.listTicketRecords(type: selectedType);
  }

  Future<DrawResult> _resolveLatestDraw({LotteryType? type}) async {
    final actualType = type ?? selectedType;
    final cachedLatest = await _repository.getLatestDraw(actualType);
    try {
      final draws = await _apiService.fetchRecentHistory(actualType, count: 50);
      await _repository.upsertDrawResults(draws);
      if (actualType == selectedType) {
        cachedDraws = await _repository.listRecentDraws(actualType, limit: 20);
      }
      return draws.first;
    } catch (_) {
      if (cachedLatest != null) {
        return cachedLatest;
      }
      rethrow;
    }
  }

  Future<DrawResult> _resolveIssueDraw(String issue, {LotteryType? type}) async {
    final normalizedIssue = issue.trim();
    if (normalizedIssue.isEmpty) {
      throw Exception('请输入要查询的期号。');
    }

    final actualType = type ?? selectedType;
    final cached = await _repository.getDrawByIssue(actualType, normalizedIssue);
    if (cached != null) {
      return cached;
    }

    final draws = await _apiService.fetchRecentHistory(actualType, count: 120);
    await _repository.upsertDrawResults(draws);
    if (actualType == selectedType) {
      cachedDraws = await _repository.listRecentDraws(actualType, limit: 20);
    }
    final draw = await _repository.getDrawByIssue(actualType, normalizedIssue);
    if (draw != null) {
      return draw;
    }

    throw Exception('本地数据库未找到第 $normalizedIssue 期，请先同步更多开奖记录。');
  }

  void _setCheckResults({required DrawResult draw, required List<LotteryTicket> groups}) {
    comparedDraw = draw;
    checkResults = groups
        .map((group) => GroupCheckResult(group: group, evaluation: _checker.evaluate(ticket: group, draw: draw)))
        .toList();
    errorMessage = null;
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await action();
    } catch (e) {
      errorMessage = '开奖接口调用失败: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _toggleSelection({
    required List<int> numbers,
    required int maxCount,
    required int number,
    required String zoneName,
  }) {
    if (numbers.contains(number)) {
      numbers.remove(number);
    } else {
      if (numbers.length >= maxCount) {
        errorMessage = '$zoneName最多选择 $maxCount 个。';
        notifyListeners();
        return;
      }
      numbers.add(number);
      numbers.sort();
    }

    errorMessage = null;
    notifyListeners();
  }

  LotteryTicket? _ticketFromSelectionsOrNull() {
    if (selectedMainNumbers.length != selectedType.mainCount ||
        selectedSpecialNumbers.length != selectedType.specialCount) {
      return null;
    }

    return LotteryTicket(
      type: selectedType,
      mainNumbers: selectedMainNumbers,
      specialNumbers: selectedSpecialNumbers,
    );
  }

  String _defaultRecordName() {
    final timestamp = DateTime.now();
    final dateText =
        '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')}';
    return '${selectedType.displayName} $dateText';
  }
}
