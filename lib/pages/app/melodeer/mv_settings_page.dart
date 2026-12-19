import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌 MV 配置页：总开关、保存到相册、8 个数字项、画面风格、三段提示词；顶部只读显示当前 MV 价格。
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
                ? '没配价格，MV 不开放（计费项 ${loaded.chargeItemCode}，改价去“积分计费”页；出图、出视频模型在“AI 模型配置”页切换）'
                : '当前一条 MV $price 积分（计费项 ${loaded.chargeItemCode}，改价去“积分计费”页；出图、出视频模型在“AI 模型配置”页切换）',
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
