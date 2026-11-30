import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';

import 'controllers/lottery_controller.dart';
import 'models/lottery_type.dart';
import 'widgets/color_ball_row.dart';
import 'widgets/lottery_mode_badge.dart';
import 'widgets/number_picker_board.dart';
import 'widgets/saved_record_card.dart';

void main() {
  runApp(const LotteryApp());
}

class LotteryApp extends StatelessWidget {
  const LotteryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LotteryController(),
      child: MaterialApp(
        title: '彩球通',
        debugShowCheckedModeBanner: false,
        theme: _buildAppTheme(),
        home: const LotteryHomePage(),
      ),
    );
  }

  ThemeData _buildAppTheme() {
    final base = ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B6E4F)),
          scaffoldBackgroundColor: const Color(0xFFF5F3EA),
        );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: _platformPreferredFontFamily(),
      ),
    );
  }

  String? _platformPreferredFontFamily() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
        return 'Microsoft YaHei UI';
      case TargetPlatform.android:
        return 'Noto Sans CJK SC';
      default:
        return null;
    }
  }
}

class LotteryHomePage extends StatefulWidget {
  const LotteryHomePage({super.key});

  @override
  State<LotteryHomePage> createState() => _LotteryHomePageState();
}

class _LotteryHomePageState extends State<LotteryHomePage> {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _recordNameController = TextEditingController();
  final TextEditingController _issueController = TextEditingController();

  @override
  void dispose() {
    _inputController.dispose();
    _recordNameController.dispose();
    _issueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LotteryController>();

    return Scaffold(
      appBar: AppBar(title: const Text('彩球通')),
      body: model.isBootstrapping
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _BrandHero(),
                      const SizedBox(height: 16),
                      _EditorCard(
                        inputController: _inputController,
                        recordNameController: _recordNameController,
                        issueController: _issueController,
                      ),
                      if (model.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          model.errorMessage!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ],
                      if (model.draftGroups.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _DraftGroupsSection(
                          recordNameController: _recordNameController,
                          issueController: _issueController,
                        ),
                      ],
                      const SizedBox(height: 12),
                      const _SavedRecordsSection(),
                      const SizedBox(height: 12),
                      const _DrawCacheSection(),
                      if (model.comparedDraw != null) ...[
                        const SizedBox(height: 12),
                        const _CheckResultSection(),
                      ],
                      const SizedBox(height: 12),
                      const _OcrPlanSection(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _EditorCard extends StatelessWidget {
  const _EditorCard({
    required this.inputController,
    required this.recordNameController,
    required this.issueController,
  });

  final TextEditingController inputController;
  final TextEditingController recordNameController;
  final TextEditingController issueController;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LotteryController>();
    final previewMain = model.selectedMainNumbers;
    final previewSpecial = model.selectedSpecialNumbers;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('彩票类型: '),
                const SizedBox(width: 10),
                DropdownButton<LotteryType>(
                  value: model.selectedType,
                  items: LotteryType.values
                      .map(
                        (type) => DropdownMenuItem<LotteryType>(
                          value: type,
                          child: Text(type.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    model.changeType(value);
                    inputController.clear();
                    recordNameController.clear();
                    issueController.clear();
                  },
                ),
                const Spacer(),
                Text('当前票 ${model.draftGroups.length}/${model.selectedType.maxGroups} 组'),
              ],
            ),
            const SizedBox(height: 12),
            NumberPickerBoard(
              title: model.selectedType == LotteryType.doubleColorBall ? '红球区' : '前区',
              rangeEnd: model.selectedType.mainMax,
              selectedNumbers: previewMain,
              minimumSelection: model.selectedType.mainCount,
              color: model.selectedType == LotteryType.doubleColorBall
                  ? const Color(0xFFDB2B39)
                  : const Color(0xFFF18701),
              onNumberTap: model.toggleMainNumber,
              helperText: '至少选择 ${model.selectedType.mainCount} 个，继续选择会自动进入复式。',
            ),
            const SizedBox(height: 12),
            NumberPickerBoard(
              title: model.selectedType == LotteryType.doubleColorBall ? '蓝球区' : '后区',
              rangeEnd: model.selectedType.specialMax,
              selectedNumbers: previewSpecial,
              minimumSelection: model.selectedType.specialCount,
              color: model.selectedType == LotteryType.doubleColorBall
                  ? const Color(0xFF1E5AA8)
                  : const Color(0xFF0A9396),
              onNumberTap: model.toggleSpecialNumber,
              helperText: '至少选择 ${model.selectedType.specialCount} 个，复式号码仍作为 1 组加入。',
            ),
            if (previewMain.isNotEmpty || previewSpecial.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('当前正在编辑的这一组'),
                  const SizedBox(width: 8),
                  LotteryModeBadge(isCompound: model.isCurrentSelectionCompound),
                ],
              ),
              const SizedBox(height: 8),
              ColorBallRow(
                type: model.selectedType,
                mainNumbers: previewMain,
                specialNumbers: previewSpecial,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: model.addCurrentGroup,
                  icon: const Icon(Icons.playlist_add_outlined),
                  label: const Text('加入当前组'),
                ),
                FilledButton.tonalIcon(
                  onPressed: model.clearSelections,
                  icon: const Icon(Icons.layers_clear_outlined),
                  label: const Text('清空当前组'),
                ),
                OutlinedButton.icon(
                  onPressed: model.clearDraftGroups,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text('清空整张票'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: const Text('手动输入（可选）'),
              subtitle: const Text('支持一次导入多组号码，每行一组。'),
              children: [
                TextField(
                  controller: inputController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: '批量输入号码',
                    hintText: '${model.selectedType.inputHint}\n${model.selectedType.inputHint}',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('示例：一行一组；最多 5 组。也支持用分号分隔。'),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () => model.buildTicketFromInput(inputController.text),
                    icon: const Icon(Icons.keyboard_alt_outlined),
                    label: const Text('批量导入到当前票'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftGroupsSection extends StatelessWidget {
  const _DraftGroupsSection({
    required this.recordNameController,
    required this.issueController,
  });

  final TextEditingController recordNameController;
  final TextEditingController issueController;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LotteryController>();
    return _SectionCard(
      title: '当前票',
      subtitle: '已录入 ${model.draftGroups.length}/${model.selectedType.maxGroups} 组',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...List<Widget>.generate(model.draftGroups.length, (index) {
            final group = model.draftGroups[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('第 ${index + 1} 组  ${group.displayText}')),
                            const SizedBox(width: 8),
                            LotteryModeBadge(isCompound: group.isCompound),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ColorBallRow(
                          type: group.type,
                          mainNumbers: group.mainNumbers,
                          specialNumbers: group.specialNumbers,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '删除这组',
                    onPressed: () => model.removeDraftGroup(index),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          TextField(
            controller: recordNameController,
            decoration: const InputDecoration(
              labelText: '保存名称（可选）',
              hintText: '例如：周末机选 / 家人合买 / 2026-03-24 第一次',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => model.saveCurrentRecord(recordNameController.text),
                icon: const Icon(Icons.save_outlined),
                label: const Text('保存为历史记录'),
              ),
              FilledButton.tonalIcon(
                onPressed: model.isLoading ? null : model.fetchLatestAndEvaluate,
                icon: const Icon(Icons.history_toggle_off),
                label: const Text('查最新一期'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: issueController,
            decoration: const InputDecoration(
              labelText: '指定期号',
              hintText: '例如：2026031',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: model.isLoading ? null : () => model.evaluateCurrentByIssue(issueController.text),
            icon: const Icon(Icons.pin_outlined),
            label: const Text('按指定期号查询当前票'),
          ),
        ],
      ),
    );
  }
}

class _SavedRecordsSection extends StatelessWidget {
  const _SavedRecordsSection();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LotteryController>();
    final state = context.findAncestorStateOfType<_LotteryHomePageState>();
    final issue = state?._issueController.text ?? '';

    return _SectionCard(
      title: '历史记录',
      subtitle: '默认保留，手动删除。当前彩种下共 ${model.savedRecords.length} 条。',
      child: model.savedRecords.isEmpty
          ? const Text('还没有保存过记录。')
          : Column(
              children: model.savedRecords
                  .map(
                    (record) => SavedRecordCard(
                      record: record,
                      issue: issue,
                      onLoad: () => model.loadSavedRecord(record),
                      onCheckLatest: () => model.evaluateSavedRecordLatest(record),
                      onCheckIssue: () => model.evaluateSavedRecordByIssue(record, issue),
                      onDelete: () => model.deleteSavedRecord(record.id!),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _DrawCacheSection extends StatelessWidget {
  const _DrawCacheSection();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LotteryController>();
    return _SectionCard(
      title: '开奖记录数据库',
      subtitle: '默认折叠，展开后可查看最近拉取记录。',
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Text('查看开奖记录（${model.cachedDraws.length} 条）'),
        subtitle: const Text('展开后显示开奖记录与同步按钮'),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: model.isLoading ? null : () => model.syncRecentDraws(count: 50),
                icon: const Icon(Icons.cloud_download_outlined),
                label: const Text('同步最近 50 期'),
              ),
              OutlinedButton.icon(
                onPressed: model.isLoading ? null : () => model.syncRecentDraws(count: 120),
                icon: const Icon(Icons.storage_outlined),
                label: const Text('同步最近 120 期'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (model.cachedDraws.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('本地数据库还没有这种彩票的开奖记录。'),
            )
          else
            ...model.cachedDraws.map(
              (draw) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${draw.issue} 期开奖于 ${draw.drawDate}'),
                    const SizedBox(height: 6),
                    ColorBallRow(
                      type: draw.type,
                      mainNumbers: draw.mainNumbers,
                      specialNumbers: draw.specialNumbers,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckResultSection extends StatelessWidget {
  const _CheckResultSection();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LotteryController>();
    final draw = model.comparedDraw!;

    return _SectionCard(
      title: '对奖结果',
      subtitle: '对比期号 ${draw.issue}，开奖日期 ${draw.drawDate}，来源 ${draw.source}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ColorBallRow(
            type: draw.type,
            mainNumbers: draw.mainNumbers,
            specialNumbers: draw.specialNumbers,
          ),
          const SizedBox(height: 14),
          ...List<Widget>.generate(model.checkResults.length, (index) {
            final result = model.checkResults[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('第 ${index + 1} 组  ${result.group.displayText}'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text('主球命中 ${result.evaluation.mainHit}')),
                      Chip(label: Text('特殊球命中 ${result.evaluation.specialHit}')),
                      Chip(
                        label: Text(result.evaluation.prizeLevel),
                        backgroundColor: result.evaluation.isWinning
                            ? const Color(0xFFB9FBC0)
                            : const Color(0xFFFFD6A5),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _OcrPlanSection extends StatelessWidget {
  const _OcrPlanSection();

  @override
  Widget build(BuildContext context) {
    final model = context.read<LotteryController>();

    return _SectionCard(
      title: 'OCR 方案',
      subtitle: '支持摄像头拍照识别（Windows/Android）和 OCR 文本粘贴导入。',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () async {
              final bytes = await Navigator.of(context).push<List<int>>(
                MaterialPageRoute(
                  builder: (_) => const _CameraCapturePage(),
                ),
              );
              if (bytes == null || bytes.isEmpty) {
                return;
              }
              if (!context.mounted) {
                return;
              }
              await model.buildTicketFromImageBytes(bytes);
            },
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('打开摄像头拍照识别'),
          ),
          FilledButton.tonal(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('OCR 推荐路线'),
                  content: const Text(
                    '建议先做号码区域 OCR，再做条码/二维码识别。\n\n'
                    '第一阶段：拍照后识别 1-5 组号码，并让用户确认。\n'
                    '第二阶段：加入条码/二维码识别，用于票据归档和去重。\n'
                    '第三阶段：再考虑整票结构化识别。',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('知道了'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('查看 OCR 方案摘要'),
          ),
          FilledButton.icon(
            onPressed: () {
              final ocrTextController = TextEditingController();
              showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('导入 OCR 文本'),
                  content: SizedBox(
                    width: 520,
                    child: TextField(
                      controller: ocrTextController,
                      minLines: 8,
                      maxLines: 14,
                      decoration: const InputDecoration(
                        hintText: '把 OCR 原始结果粘贴到这里，支持多行自动提取。',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('取消'),
                    ),
                    FilledButton(
                      onPressed: () {
                        model.buildTicketFromOcrText(ocrTextController.text);
                        Navigator.of(dialogContext).pop();
                      },
                      child: const Text('提取并加入当前票'),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('粘贴 OCR 文本导入'),
          ),
        ],
      ),
    );
  }
}

class _CameraCapturePage extends StatefulWidget {
  const _CameraCapturePage();

  @override
  State<_CameraCapturePage> createState() => _CameraCapturePageState();
}

class _CameraCapturePageState extends State<_CameraCapturePage> {
  CameraController? _controller;
  bool _isInitializing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _error = '未检测到可用摄像头。';
          _isInitializing = false;
        });
        return;
      }

      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = '摄像头初始化失败: $e';
        _isInitializing = false;
      });
    }
  }

  Future<void> _captureAndReturn() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    try {
      final picture = await controller.takePicture();
      final bytes = await picture.readAsBytes();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(bytes);
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('拍照失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('拍照识别彩票')),
      body: _isInitializing
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_error!),
                  ),
                )
              : Stack(
                  children: [
                    Positioned.fill(
                      child: CameraPreview(_controller!),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: FilledButton.icon(
                          onPressed: _captureAndReturn,
                          icon: const Icon(Icons.camera),
                          label: const Text('拍照并识别'),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _BrandHero extends StatelessWidget {
  const _BrandHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF0B6E4F), Color(0xFF165B47), Color(0xFF1E3E34)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              'assets/branding/caiqiutong_logo.png',
              width: 72,
              height: 72,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '彩球通',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  '支持 1-5 组号码，保存历史记录，缓存开奖记录，再按最新或指定期号对奖。',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFFE9F5EF),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
