import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌 MV 配置页：总开关、保存到相册、默认清晰度、数字项、视频模型参数、画面风格、三段提示词；顶部只读显示当前 MV 价格。
///
/// 取值范围见 data-model 3.6 和后端校验；价格在共用“积分计费”页改计费项，出图、出视频模型在“AI 模型配置”页切换。
/// 保存只影响之后新建的 MV。
class MelodeerMvSettingsPage extends StatefulWidget {
  const MelodeerMvSettingsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerMvSettingsPage> createState() => _MelodeerMvSettingsPageState();
}

const _languageLabels = {'zh-Hans': '简体', 'zh-Hant': '繁体', 'en': '英文'};
const _promptLabels = {
  'storyboard': '拆镜头提示词',
  'image': '出分镜图提示词',
  'video': '出视频提示词',
};

class _MelodeerMvSettingsPageState extends State<MelodeerMvSettingsPage> {
  MelodeerMvSettingsValue? value;
  MelodeerMvSettings? draft;
  final prompts = <String, String>{};

  /// 载入时总开关的值，用来判断“从开改成关”。
  bool savedEnabled = false;
  bool loading = true;
  bool saving = false;
  String? error;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final loaded = await widget.repository.api.melodeerMvSettings();
      if (!mounted) return;
      setState(() => _fill(loaded));
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _fill(MelodeerMvSettingsValue loaded) {
    value = loaded;
    draft = MelodeerMvSettings.fromJson(loaded.settings.toJson());
    savedEnabled = loaded.settings.enabled;
    prompts
      ..clear()
      ..addAll(loaded.prompts);
    generation += 1;
  }

  Future<void> _save() async {
    final settings = draft;
    if (settings == null) return;
    final problem = settings.localProblem() ?? _promptProblem();
    if (problem != null) {
      _toast(problem);
      return;
    }
    if (savedEnabled && !settings.enabled) {
      final confirmed = await confirmMelodeerAction(
        context,
        title: '关掉 MV',
        message: '关掉后 App 不再显示做成 MV，进行中的照常做完，已有的仍可看。',
        confirmLabel: '确认关掉',
        danger: true,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => saving = true);
    try {
      final saved = await widget.repository.api.saveMelodeerMvSettings(
        settings: settings.toJson(),
        prompts: {
          for (final entry in prompts.entries) entry.key: entry.value.trim(),
        },
      );
      if (!mounted) return;
      setState(() => _fill(saved));
      _toast('已保存，只影响之后新建的 MV');
    } catch (value) {
      _toast('保存失败：${readableError(value)}');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String? _promptProblem() {
    for (final entry in _promptLabels.entries) {
      final text = (prompts[entry.key] ?? '').trim();
      if (text.isEmpty || text.runes.length > 8000) {
        return '${entry.value}要写 1～8000 个字';
      }
    }
    return null;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loaded = value;
    final settings = draft;
    if (loading && loaded == null) {
      return const PageBody(
        children: [
          SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (loaded == null || settings == null) {
      return PageBody(
        children: [
          ErrorBanner(message: error ?? '加载失败'),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryActionButton(
              label: '重新加载',
              icon: Icons.refresh,
              onPressed: _load,
            ),
          ),
        ],
      );
    }
    final price = loaded.pricePoints;
    return PageBody(
      children: [
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '当前价格（只读）',
          trailing: SecondaryActionButton(
            label: '重新加载',
            icon: Icons.refresh,
            onPressed: loading || saving ? null : _load,
          ),
          child: Text(
            price == null
                ? '报不出价，MV 不开放（默认出视频模型在下面“视频模型参数”里没有一行，或默认清晰度和其他档的计费项都停用、不存在；改价去“积分计费”页，切模型去“AI 模型配置”页）'
                : '当前一条 MV $price 积分（默认清晰度在默认出视频模型上的计费项价；改价去“积分计费”页，切模型去“AI 模型配置”页）',
            style: TextStyle(
              color: price == null ? const Color(0xFFB91C1C) : inkColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ShellCard(
          title: 'MV 参数${loaded.settingsConfigured ? '' : '（未保存过，显示的是默认值）'}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '最近保存：${formatMelodeerTime(loaded.updatedAt)}。只影响之后新建的 MV。',
                style: const TextStyle(
                  color: mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.enabled,
                onChanged: saving
                    ? null
                    : (v) => setState(() => settings.enabled = v),
                title: const Text(
                  '总开关：App 显示“做成 MV”',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.saveToAlbumEnabled,
                onChanged: saving
                    ? null
                    : (v) => setState(() => settings.saveToAlbumEnabled = v),
                title: const Text(
                  '允许保存到相册',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('$generation-defaultQualityTier'),
                      initialValue:
                          melodeerMvQualityTiers.containsKey(
                            settings.defaultQualityTier,
                          )
                          ? settings.defaultQualityTier
                          : null,
                      decoration: const InputDecoration(
                        labelText: '默认清晰度',
                        helperText: 'App 上默认选中的档',
                      ),
                      items: [
                        for (final entry in melodeerMvQualityTiers.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text('${entry.value}（${entry.key}）'),
                          ),
                      ],
                      onChanged: saving
                          ? null
                          : (v) => setState(
                              () => settings.defaultQualityTier = v ?? 'HD',
                            ),
                    ),
                  ),
                  for (final field in melodeerMvNumberFields)
                    SizedBox(
                      width: 220,
                      child: TextFormField(
                        key: ValueKey('$generation-${field.key}'),
                        initialValue: settings.numbers[field.key] == null
                            ? ''
                            : '${settings.numbers[field.key]}',
                        keyboardType: TextInputType.number,
                        onChanged: (v) => settings.numbers[field.key] =
                            int.tryParse(v.trim()),
                        decoration: InputDecoration(
                          labelText: field.label,
                          helperText:
                              '${field.helper}（${field.min}～${field.max}）',
                          helperMaxLines: 2,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        ShellCard(
          title: '视频模型参数（${settings.videoModels.length}）',
          trailing: SecondaryActionButton(
            label: '新增一行',
            icon: Icons.add,
            onPressed: saving
                ? null
                : () => setState(
                    () => settings.videoModels.add(MelodeerMvVideoModel()),
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '后台切模型在 AI 模型页把 melodeer.mv.video 的默认改掉；这里配每个模型怎么出 MV。默认模型在这里没有参数时 MV 不开放。',
                style: TextStyle(color: mutedText, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                loaded.defaultVideoModel == null
                    ? 'AI 模型页 melodeer.mv.video 场景现在没有默认模型。'
                    : '现在的默认模型：${loaded.defaultVideoModel!.label}'
                          '${settings.videoModels.any((row) => row.key == loaded.defaultVideoModel!.key) ? '' : '（这里还没有它的参数）'}',
                style: const TextStyle(
                  color: mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (settings.videoModels.isEmpty)
                const EmptyState(label: '没有视频模型参数（MV 不开放）')
              else
                for (var i = 0; i < settings.videoModels.length; i++)
                  _videoModelRow(loaded, settings.videoModels, i),
            ],
          ),
        ),
        ShellCard(
          title: '画面风格（${settings.styles.length}）',
          trailing: SecondaryActionButton(
            label: '新增风格',
            icon: Icons.add,
            onPressed: () =>
                setState(() => settings.styles.add(MelodeerMvStyle())),
          ),
          child: settings.styles.isEmpty
              ? const EmptyState(label: '没有画面风格（没有启用的风格时 MV 不开放）')
              : Column(
                  children: [
                    for (var i = 0; i < settings.styles.length; i++)
                      _styleRow(settings.styles, i),
                  ],
                ),
        ),
        ShellCard(
          title: '提示词${loaded.promptsConfigured ? '' : '（未保存过，显示的是默认值）'}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in _promptLabels.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextFormField(
                    key: ValueKey('$generation-prompt-${entry.key}'),
                    initialValue: prompts[entry.key] ?? '',
                    minLines: 3,
                    maxLines: 10,
                    onChanged: (v) => prompts[entry.key] = v,
                    decoration: InputDecoration(
                      labelText: entry.value,
                      alignLabelWithHint: true,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: PrimaryActionButton(
            label: saving ? '保存中…' : '保存',
            icon: Icons.save_outlined,
            onPressed: saving ? null : _save,
          ),
        ),
      ],
    );
  }

  Widget _styleRow(List<MelodeerMvStyle> styles, int index) {
    final style = styles[index];
    final key = '$generation-style-${identityHashCode(style)}';
    return Container(
      key: ValueKey(key),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE4E7EC)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _thumbnail(style.sampleImageUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                _text('$key-code', '编号', style.code, 140, (v) {
                  style.code = v;
                }),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: style.enabled,
                      onChanged: (v) =>
                          setState(() => style.enabled = v == true),
                    ),
                    const Text('启用'),
                  ],
                ),
                for (final language in melodeerLanguages)
                  _text(
                    '$key-name-$language',
                    '名称（${_languageLabels[language]}）',
                    style.name[language] ?? '',
                    150,
                    (v) => style.name[language] = v,
                  ),
                _text(
                  '$key-sample',
                  '示例图地址（https://）',
                  style.sampleImageUrl,
                  360,
                  (v) => setState(() => style.sampleImageUrl = v),
                ),
                _text(
                  '$key-hint',
                  '对应的画面要求（给模型）',
                  style.visualHint,
                  420,
                  (v) => style.visualHint = v,
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: '上移',
                onPressed: index == 0 ? null : () => _move(styles, index, -1),
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: '下移',
                onPressed: index == styles.length - 1
                    ? null
                    : () => _move(styles, index, 1),
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                tooltip: '删除',
                color: const Color(0xFFE11D48),
                onPressed: () => _deleteStyle(styles, index),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 视频模型参数的一行：模型、时长、最多几格，标清 / 高清 / 超清三列（清晰度参数 + 计费项和当前价）。
  Widget _videoModelRow(
    MelodeerMvSettingsValue loaded,
    List<MelodeerMvVideoModel> rows,
    int index,
  ) {
    final row = rows[index];
    final key = '$generation-video-${identityHashCode(row)}';
    final sceneKeys = loaded.videoSceneModels.map((m) => m.key).toSet();
    return Container(
      key: ValueKey(key),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE4E7EC)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(
                  width: 420,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('$key-model'),
                    isExpanded: true,
                    initialValue: row.provider.trim().isEmpty ? null : row.key,
                    decoration: InputDecoration(
                      labelText: '第 ${index + 1} 行 · 模型',
                    ),
                    items: [
                      for (final model in loaded.videoSceneModels)
                        DropdownMenuItem(
                          value: model.key,
                          child: Text(
                            model.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (row.provider.trim().isNotEmpty &&
                          !sceneKeys.contains(row.key))
                        DropdownMenuItem(
                          value: row.key,
                          child: Text(
                            '${row.provider} / ${row.model} · 不在出视频场景里',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      final parts = value.split('|');
                      setState(() {
                        row.provider = parts.first;
                        row.model = parts.sublist(1).join('|');
                      });
                    },
                  ),
                ),
                _text(
                  '$key-durations',
                  '时长（秒，如 2-30、5,10）',
                  row.durations,
                  190,
                  (v) => row.durations = v,
                ),
                _text(
                  '$key-cells',
                  '最多几格（1～6）',
                  row.maxCells == null ? '' : '${row.maxCells}',
                  130,
                  (v) => row.maxCells = int.tryParse(v.trim()),
                ),
                for (final entry in melodeerMvQualityTiers.entries)
                  _tierCell(loaded, key, entry.key, entry.value, row),
              ],
            ),
          ),
          IconButton(
            tooltip: '删除这一行',
            color: const Color(0xFFE11D48),
            onPressed: () => _deleteVideoModel(rows, index),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  /// 一档：清晰度参数 + 计费项下拉（旁边显示当前价）；两项都空表示这个模型没有这档。
  Widget _tierCell(
    MelodeerMvSettingsValue loaded,
    String rowKey,
    String tier,
    String label,
    MelodeerMvVideoModel row,
  ) {
    final param = row.tiers[tier]!;
    final code = param.chargeItemCode.trim();
    final price = loaded.chargeItemPrices[code];
    return Container(
      width: 300,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$label（$tier）· 留空表示没有这档',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          TextFormField(
            key: ValueKey('$rowKey-$tier-resolution'),
            initialValue: param.resolution,
            onChanged: (v) => param.resolution = v,
            decoration: const InputDecoration(labelText: '清晰度参数（如 720P、768P）'),
          ),
          DropdownButtonFormField<String>(
            key: ValueKey('$rowKey-$tier-charge'),
            isExpanded: true,
            initialValue: code,
            decoration: InputDecoration(
              labelText: '计费项',
              helperText: code.isEmpty
                  ? null
                  : price == null
                  ? '当前价：计费项不存在'
                  : '当前价：${price.label}',
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('不配这档')),
              for (final entry in loaded.chargeItemPrices.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(
                    '${entry.key}（${entry.value.label}）',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (code.isNotEmpty && price == null)
                DropdownMenuItem(
                  value: code,
                  child: Text('$code（不存在）', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => param.chargeItemCode = v ?? ''),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteVideoModel(
    List<MelodeerMvVideoModel> rows,
    int index,
  ) async {
    final row = rows[index];
    final confirmed = await confirmMelodeerAction(
      context,
      title: '删除视频模型参数',
      message:
          '删除第 ${index + 1} 行（${row.provider.isEmpty ? '没选模型' : '${row.provider} / ${row.model}'}）？只删页面上的草稿，点“保存”后才生效；'
          '如果它是 AI 模型页的默认出视频模型，保存后 MV 不开放。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => rows.removeAt(index));
  }

  Widget _thumbnail(String url) {
    const size = 64.0;
    final box = BoxDecoration(
      color: const Color(0xFFF6F7F9),
      borderRadius: BorderRadius.circular(8),
    );
    Widget broken() => Container(
      width: size,
      height: size,
      decoration: box,
      alignment: Alignment.center,
      child: const Text(
        '图片打不开',
        textAlign: TextAlign.center,
        style: TextStyle(color: mutedText, fontSize: 11),
      ),
    );
    if (!url.trim().startsWith('https://')) return broken();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url.trim(),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => broken(),
      ),
    );
  }

  void _move(List<MelodeerMvStyle> styles, int index, int delta) {
    setState(() {
      final item = styles.removeAt(index);
      styles.insert(index + delta, item);
    });
  }

  Future<void> _deleteStyle(List<MelodeerMvStyle> styles, int index) async {
    final confirmed = await confirmMelodeerAction(
      context,
      title: '删除画面风格',
      message: '只删页面上的草稿，点“保存”后才生效；已建的 MV 不受影响。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => styles.removeAt(index));
  }

  Widget _text(
    String key,
    String label,
    String initial,
    double width,
    ValueChanged<String> onChanged,
  ) {
    return SizedBox(
      width: width,
      child: TextFormField(
        key: ValueKey(key),
        initialValue: initial,
        onChanged: onChanged,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
