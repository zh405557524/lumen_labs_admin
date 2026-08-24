import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../page_helpers.dart';

class SongConfigPage extends StatefulWidget {
  const SongConfigPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<SongConfigPage> createState() => _SongConfigPageState();
}

class _SongConfigPageState extends State<SongConfigPage> {
  int selectedTab = 0;
  bool loading = true;
  String? error;
  String loadedAppCode = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SongConfigPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (loadedAppCode != widget.repository.selectedAppCode) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = _currentApp();
    return PageBody(
      children: [
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '当前 App：${app?.label ?? widget.repository.selectedAppCode}',
          trailing: Wrap(
            spacing: 12,
            children: [
              SecondaryActionButton(
                label: '刷新',
                icon: Icons.refresh,
                onPressed: loading ? null : _load,
              ),
              PrimaryActionButton(
                label: _createLabel,
                icon: Icons.add,
                onPressed: loading ? null : _createCurrent,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedTabs(
                tabs: const ['模型价格', '情景写歌', '首页示例'],
                selected: selectedTab,
                onChanged: (value) => setState(() => selectedTab = value),
              ),
              const SizedBox(height: 20),
              _tabBody(),
            ],
          ),
        ),
      ],
    );
  }

  String get _createLabel {
    return switch (selectedTab) {
      0 => '新增模型',
      1 => '新增情景',
      _ => '新增示例',
    };
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
      loadedAppCode = widget.repository.selectedAppCode;
    });
    String? nextError;
    try {
      await widget.repository.loadSongConfigs(force: true);
    } catch (exception) {
      nextError = readableError(exception);
    } finally {
      if (mounted) {
        setState(() {
          error = nextError;
          loading = false;
        });
      }
    }
  }

  Widget _tabBody() {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (selectedTab == 0) {
      return _modelTable();
    }
    if (selectedTab == 1) {
      return _scenarioTable();
    }
    return _exampleTable();
  }

  Widget _modelTable() {
    final items = widget.repository.songModels;
    if (items.isEmpty) {
      return _emptyState('暂无模型配置', '新增模型');
    }
    return AdminDataTable(
      minWidth: 1120,
      columns: const [
        '模型名称',
        'provider',
        'model',
        '计费项',
        '展示价',
        '默认',
        '状态',
        '排序',
        '操作',
      ],
      rows: [
        for (final item in items)
          DataRow(
            cells: [
              DataCell(Text(item.displayName)),
              DataCell(Text(item.provider)),
              DataCell(Text(item.model)),
              DataCell(Text(item.chargeItemCode)),
              DataCell(Text('${item.pricePoints} 积分')),
              DataCell(StatusTag(item.defaultFlag ? '默认' : '普通')),
              DataCell(StatusTag(item.enabled ? '启用' : '停用')),
              DataCell(Text('${item.sortOrder}')),
              actionCell([textAction('编辑', () => _editModel(item))]),
            ],
          ),
      ],
    );
  }

  Widget _scenarioTable() {
    final items = widget.repository.songScenarios;
    if (items.isEmpty) {
      return _emptyState('暂无情景配置', '新增情景');
    }
    return AdminDataTable(
      minWidth: 1160,
      columns: const ['情景名称', 'sceneCode', '说明', '问题数', '状态', '排序', '操作'],
      rows: [
        for (final item in items)
          DataRow(
            cells: [
              DataCell(Text(item.name)),
              DataCell(Text(item.sceneCode)),
              DataCell(
                SizedBox(
                  width: 320,
                  child: Text(
                    item.description.isEmpty ? '-' : item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              DataCell(Text('${item.questions.length}')),
              DataCell(StatusTag(item.enabled ? '启用' : '停用')),
              DataCell(Text('${item.sortOrder}')),
              actionCell([textAction('编辑', () => _editScenario(item))]),
            ],
          ),
      ],
    );
  }

  Widget _exampleTable() {
    final items = widget.repository.songExamples;
    if (items.isEmpty) {
      return _emptyState('暂无首页示例', '新增示例');
    }
    return AdminDataTable(
      minWidth: 1320,
      columns: const ['标题', '风格标签', '封面', '音频', '热门', '状态', '排序', '操作'],
      rows: [
        for (final item in items)
          DataRow(
            cells: [
              DataCell(Text(item.title)),
              DataCell(
                SizedBox(
                  width: 240,
                  child: Text(
                    item.styleTags.isEmpty ? '-' : item.styleTags.join('、'),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              DataCell(Text(item.coverUrl.isEmpty ? '-' : '已配置')),
              DataCell(Text(item.audioUrl.isEmpty ? '-' : '已配置')),
              DataCell(StatusTag(item.hotFlag ? '热门' : '普通')),
              DataCell(StatusTag(item.enabled ? '启用' : '停用')),
              DataCell(Text('${item.sortOrder}')),
              actionCell([textAction('编辑', () => _editExample(item))]),
            ],
          ),
      ],
    );
  }

  Widget _emptyState(String message, String buttonLabel) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34),
      child: Column(
        children: [
          Text(
            message,
            style: const TextStyle(
              color: mutedText,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryActionButton(
            label: buttonLabel,
            icon: Icons.add,
            onPressed: _createCurrent,
          ),
        ],
      ),
    );
  }

  void _createCurrent() {
    if (selectedTab == 0) {
      _editModel(null);
    } else if (selectedTab == 1) {
      _editScenario(null);
    } else {
      _editExample(null);
    }
  }

  Future<void> _editModel(AdminSongModelConfig? item) async {
    final result = await showDialog<AdminSongModelConfig>(
      context: context,
      builder: (context) => _SongModelDialog(item: item),
    );
    if (result == null) {
      return;
    }
    await _save(() => widget.repository.saveSongModel(result), '模型配置已保存');
  }

  Future<void> _editScenario(AdminSongScenarioConfig? item) async {
    final result = await showDialog<AdminSongScenarioConfig>(
      context: context,
      builder: (context) => _SongScenarioDialog(item: item),
    );
    if (result == null) {
      return;
    }
    await _save(() => widget.repository.saveSongScenario(result), '情景配置已保存');
  }

  Future<void> _editExample(AdminSongExampleConfig? item) async {
    final result = await showDialog<AdminSongExampleConfig>(
      context: context,
      builder: (context) => _SongExampleDialog(item: item),
    );
    if (result == null) {
      return;
    }
    await _save(() => widget.repository.saveSongExample(result), '示例歌曲已保存');
  }

  Future<void> _save(Future<Object?> Function() action, String message) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await action();
      await widget.repository.loadSongConfigs(force: true);
      _showMessage(message);
    } catch (exception) {
      error = readableError(exception);
      _showMessage(error!);
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  AdminAppOption? _currentApp() {
    for (final item in widget.repository.appOptions) {
      if (item.appCode == widget.repository.selectedAppCode) {
        return item;
      }
    }
    return null;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SongModelDialog extends StatefulWidget {
  const _SongModelDialog({required this.item});

  final AdminSongModelConfig? item;

  @override
  State<_SongModelDialog> createState() => _SongModelDialogState();
}

class _SongModelDialogState extends State<_SongModelDialog> {
  late final TextEditingController provider;
  late final TextEditingController model;
  late final TextEditingController displayName;
  late final TextEditingController chargeItemCode;
  late final TextEditingController sortOrder;
  late bool defaultFlag;
  late bool enabled;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    provider = TextEditingController(text: item?.provider ?? 'minimax');
    model = TextEditingController(text: item?.model ?? 'music-2.6');
    displayName = TextEditingController(text: item?.displayName ?? '');
    chargeItemCode = TextEditingController(
      text: item?.chargeItemCode ?? 'music.minimax.music-2.6.generate',
    );
    sortOrder = TextEditingController(text: '${item?.sortOrder ?? 0}');
    defaultFlag = item?.defaultFlag ?? false;
    enabled = item?.enabled ?? true;
  }

  @override
  void dispose() {
    provider.dispose();
    model.dispose();
    displayName.dispose();
    chargeItemCode.dispose();
    sortOrder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增模型' : '编辑模型'),
      content: SizedBox(
        width: 620,
        child: Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            LabeledFilterTextField(controller: displayName, label: '展示名称'),
            LabeledFilterTextField(controller: provider, label: 'provider'),
            LabeledFilterTextField(controller: model, label: 'model'),
            LabeledFilterTextField(controller: chargeItemCode, label: '绑定计费项'),
            LabeledFilterTextField(
              controller: sortOrder,
              label: '排序',
              keyboardType: TextInputType.number,
            ),
            SizedBox(
              width: 280,
              child: CheckboxListTile(
                value: defaultFlag,
                onChanged: (value) =>
                    setState(() => defaultFlag = value == true),
                title: const Text('设为默认模型'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
            SizedBox(
              width: 220,
              child: SwitchListTile(
                value: enabled,
                onChanged: (value) => setState(() => enabled = value),
                title: const Text('启用'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    if (displayName.text.trim().isEmpty ||
        provider.text.trim().isEmpty ||
        model.text.trim().isEmpty ||
        chargeItemCode.text.trim().isEmpty) {
      _showDialogMessage(context, '请填写模型名称、provider、model 和计费项');
      return;
    }
    Navigator.of(context).pop(
      AdminSongModelConfig(
        id: widget.item?.id ?? '',
        provider: provider.text.trim(),
        model: model.text.trim(),
        displayName: displayName.text.trim(),
        pricePoints: widget.item?.pricePoints ?? 0,
        chargeItemCode: chargeItemCode.text.trim(),
        providerName: widget.item?.providerName ?? '',
        providerLogoUrl: widget.item?.providerLogoUrl ?? '',
        unitType: widget.item?.unitType ?? 'PER_REQUEST',
        pricingVersion: widget.item?.pricingVersion ?? 1,
        defaultFlag: defaultFlag,
        enabled: enabled,
        sortOrder: int.tryParse(sortOrder.text.trim()) ?? 0,
      ),
    );
  }
}

class _SongScenarioDialog extends StatefulWidget {
  const _SongScenarioDialog({required this.item});

  final AdminSongScenarioConfig? item;

  @override
  State<_SongScenarioDialog> createState() => _SongScenarioDialogState();
}

class _SongScenarioDialogState extends State<_SongScenarioDialog> {
  late final TextEditingController sceneCode;
  late final TextEditingController name;
  late final TextEditingController description;
  late final TextEditingController sortOrder;
  late final TextEditingController questions;
  late bool enabled;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    sceneCode = TextEditingController(text: item?.sceneCode ?? '');
    name = TextEditingController(text: item?.name ?? '');
    description = TextEditingController(text: item?.description ?? '');
    sortOrder = TextEditingController(text: '${item?.sortOrder ?? 0}');
    questions = TextEditingController(
      text: _questionsToText(item?.questions ?? []),
    );
    enabled = item?.enabled ?? true;
  }

  @override
  void dispose() {
    sceneCode.dispose();
    name.dispose();
    description.dispose();
    sortOrder.dispose();
    questions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增情景' : '编辑情景'),
      content: SizedBox(
        width: 720,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                LabeledFilterTextField(controller: name, label: '情景名称'),
                LabeledFilterTextField(
                  controller: sceneCode,
                  label: 'sceneCode',
                ),
                LabeledFilterTextField(
                  controller: sortOrder,
                  label: '排序',
                  keyboardType: TextInputType.number,
                ),
                SizedBox(
                  width: 220,
                  child: SwitchListTile(
                    value: enabled,
                    onChanged: (value) => setState(() => enabled = value),
                    title: const Text('启用'),
                  ),
                ),
                LabeledFilterTextField(
                  controller: description,
                  label: '说明',
                  width: 604,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              '问题配置：每行一个问题，格式为 questionCode | 问题文案 | 标签1,标签2 | required | sortOrder',
              style: TextStyle(color: mutedText, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: questions,
              minLines: 5,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'scene | 什么场景下送给她/他 | 告白,求婚 | true | 0',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    if (sceneCode.text.trim().isEmpty || name.text.trim().isEmpty) {
      _showDialogMessage(context, '请填写情景名称和 sceneCode');
      return;
    }
    late final List<AdminSongScenarioQuestion> parsedQuestions;
    try {
      parsedQuestions = _parseQuestions(questions.text);
    } catch (exception) {
      _showDialogMessage(context, exception.toString());
      return;
    }
    Navigator.of(context).pop(
      AdminSongScenarioConfig(
        id: widget.item?.id ?? '',
        sceneCode: sceneCode.text.trim(),
        name: name.text.trim(),
        description: description.text.trim(),
        questions: parsedQuestions,
        enabled: enabled,
        sortOrder: int.tryParse(sortOrder.text.trim()) ?? 0,
      ),
    );
  }
}

class _SongExampleDialog extends StatefulWidget {
  const _SongExampleDialog({required this.item});

  final AdminSongExampleConfig? item;

  @override
  State<_SongExampleDialog> createState() => _SongExampleDialogState();
}

class _SongExampleDialogState extends State<_SongExampleDialog> {
  late final TextEditingController title;
  late final TextEditingController coverUrl;
  late final TextEditingController audioUrl;
  late final TextEditingController styleTags;
  late final TextEditingController lyrics;
  late final TextEditingController timeline;
  late final TextEditingController sortOrder;
  late bool enabled;
  late bool hotFlag;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    title = TextEditingController(text: item?.title ?? '');
    coverUrl = TextEditingController(text: item?.coverUrl ?? '');
    audioUrl = TextEditingController(text: item?.audioUrl ?? '');
    styleTags = TextEditingController(text: item?.styleTags.join(', ') ?? '');
    lyrics = TextEditingController(text: item?.lyrics ?? '');
    timeline = TextEditingController(
      text: const JsonEncoder.withIndent(
        '  ',
      ).convert(item?.lyricTimeline ?? []),
    );
    sortOrder = TextEditingController(text: '${item?.sortOrder ?? 0}');
    enabled = item?.enabled ?? true;
    hotFlag = item?.hotFlag ?? false;
  }

  @override
  void dispose() {
    title.dispose();
    coverUrl.dispose();
    audioUrl.dispose();
    styleTags.dispose();
    lyrics.dispose();
    timeline.dispose();
    sortOrder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增示例歌曲' : '编辑示例歌曲'),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  LabeledFilterTextField(controller: title, label: '标题'),
                  LabeledFilterTextField(
                    controller: styleTags,
                    label: '风格标签',
                    helper: '多个标签用逗号分隔',
                  ),
                  LabeledFilterTextField(controller: coverUrl, label: '封面 URL'),
                  LabeledFilterTextField(controller: audioUrl, label: '音频 URL'),
                  LabeledFilterTextField(
                    controller: sortOrder,
                    label: '排序',
                    keyboardType: TextInputType.number,
                  ),
                  SizedBox(
                    width: 220,
                    child: SwitchListTile(
                      value: enabled,
                      onChanged: (value) => setState(() => enabled = value),
                      title: const Text('启用'),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: SwitchListTile(
                      value: hotFlag,
                      onChanged: (value) => setState(() => hotFlag = value),
                      title: const Text('热门'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('歌词', style: TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              TextField(
                controller: lyrics,
                minLines: 4,
                maxLines: 6,
                decoration: const InputDecoration(hintText: '输入展示歌词'),
              ),
              const SizedBox(height: 14),
              const Text(
                '歌词时间轴 JSON',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: timeline,
                minLines: 4,
                maxLines: 7,
                decoration: const InputDecoration(
                  hintText: '[{"startMs":0,"endMs":3000,"text":"第一句"}]',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    if (title.text.trim().isEmpty) {
      _showDialogMessage(context, '请填写标题');
      return;
    }
    late final List<Map<String, dynamic>> parsedTimeline;
    try {
      parsedTimeline = _parseTimeline(timeline.text);
    } catch (_) {
      _showDialogMessage(context, '歌词时间轴必须是 JSON 数组');
      return;
    }
    Navigator.of(context).pop(
      AdminSongExampleConfig(
        id: widget.item?.id ?? '',
        title: title.text.trim(),
        coverUrl: coverUrl.text.trim(),
        audioUrl: audioUrl.text.trim(),
        lyrics: lyrics.text.trim(),
        styleTags: _splitTags(styleTags.text),
        lyricTimeline: parsedTimeline,
        enabled: enabled,
        hotFlag: hotFlag,
        sortOrder: int.tryParse(sortOrder.text.trim()) ?? 0,
      ),
    );
  }
}

String _questionsToText(List<AdminSongScenarioQuestion> questions) {
  return questions
      .map(
        (item) =>
            '${item.questionCode} | ${item.questionText} | ${item.answerTags.join(',')} | ${item.required} | ${item.sortOrder}',
      )
      .join('\n');
}

List<AdminSongScenarioQuestion> _parseQuestions(String text) {
  final lines = text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  return [
    for (var index = 0; index < lines.length; index += 1)
      _parseQuestionLine(lines[index], index),
  ];
}

AdminSongScenarioQuestion _parseQuestionLine(String line, int index) {
  final parts = line.split('|').map((part) => part.trim()).toList();
  if (parts.length < 2 || parts[0].isEmpty || parts[1].isEmpty) {
    throw '第 ${index + 1} 行问题配置格式不正确';
  }
  final requiredText = parts.length > 3 ? parts[3].toLowerCase() : 'true';
  return AdminSongScenarioQuestion(
    questionCode: parts[0],
    questionText: parts[1],
    answerTags: parts.length > 2 ? _splitTags(parts[2]) : const [],
    required: !['false', '0', '否', '非必填'].contains(requiredText),
    sortOrder: parts.length > 4 ? int.tryParse(parts[4]) ?? index : index,
  );
}

List<String> _splitTags(String text) {
  return text
      .split(RegExp(r'[,，]'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

List<Map<String, dynamic>> _parseTimeline(String text) {
  final value = text.trim();
  if (value.isEmpty) {
    return const [];
  }
  final decoded = jsonDecode(value);
  if (decoded is! List) {
    throw const FormatException('timeline must be list');
  }
  return decoded.map((item) => asMap(item)).toList();
}

void _showDialogMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
