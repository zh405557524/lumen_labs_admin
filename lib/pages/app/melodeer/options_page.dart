import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌创作选项页：两个页签。
///
/// - 创作选项：字数上限、人声选项、纯音乐、风格分组和选项（增删改排序，三种语言的文字）、改编原歌限制；
///   结构见 api.md 2.3.1，保存前前端做基本校验，以后端校验为准。
/// - 灵感示例：按语言每行一条。
class MelodeerOptionsPage extends StatefulWidget {
  const MelodeerOptionsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerOptionsPage> createState() => _MelodeerOptionsPageState();
}

const _languages = ['zh-Hans', 'zh-Hant', 'en'];
const _languageLabels = {'zh-Hans': '简体', 'zh-Hant': '繁体', 'en': '英文'};

int _nextRowId = 0;

/// 三种语言的一段文字。
class _Localized {
  _Localized(this.values);

  final Map<String, String> values;

  factory _Localized.from(Object? value) {
    if (value is Map) {
      return _Localized({
        for (final language in _languages) language: '${value[language] ?? ''}',
      });
    }
    final text = value?.toString() ?? '';
    return _Localized({for (final language in _languages) language: text});
  }

  bool get complete => _languages.every((l) => values[l]!.trim().isNotEmpty);

  Map<String, String> toJson() => {
    for (final language in _languages) language: values[language]!.trim(),
  };
}

class _VocalRow {
  _VocalRow(this.code, this.label, this.enabled, this.defaultFlag);

  final int id = _nextRowId++;
  String code;
  _Localized label;
  bool enabled;
  bool defaultFlag;
}

class _OptionRow {
  _OptionRow(this.code, this.label, this.value, this.enabled);

  final int id = _nextRowId++;
  String code;
  _Localized label;
  String value;
  bool enabled;
}

class _CategoryRow {
  _CategoryRow(this.code, this.title, this.enabled, this.options);

  final int id = _nextRowId++;
  String code;
  _Localized title;
  bool enabled;
  final List<_OptionRow> options;
}

class _MelodeerOptionsPageState extends State<MelodeerOptionsPage> {
  int tab = 0;
  bool loading = true;
  bool saving = false;
  String? error;
  DateTime? optionsUpdatedAt;
  DateTime? inspirationsUpdatedAt;

  /// 每次加载递增，让输入框按新数据重建。
  int generation = 0;

  Map<String, dynamic> extra = {};
  final limits = <String, String>{
    'ideaMaxChars': '',
    'titleMaxChars': '',
    'lyricsMaxChars': '',
  };
  final vocals = <_VocalRow>[];
  bool instrumentalEnabled = true;
  bool instrumentalDefault = false;
  _Localized instrumentalLabel = _Localized.from(null);
  final categories = <_CategoryRow>[];
  bool audioReferenceEnabled = false;
  final audioReference = <String, String>{
    'minSeconds': '',
    'maxSeconds': '',
    'maxMegabytes': '',
    'formats': '',
  };
  final inspirationControllers = {
    for (final language in _languages) language: TextEditingController(),
  };
  final batchSizeController = TextEditingController();

  /// 已载入的创作选项里的灵感字数上限；没配是 500。
  int ideaMaxChars = 500;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in inspirationControllers.values) {
      controller.dispose();
    }
    batchSizeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final options = await widget.repository.api.melodeerGenerationOptions();
      final inspirations = await widget.repository.api.melodeerInspirations();
      if (!mounted) return;
      setState(() {
        _fillOptions(options.value ?? const {});
        optionsUpdatedAt = options.updatedAt;
        _fillInspirations(inspirations.value ?? const {});
        inspirationsUpdatedAt = inspirations.updatedAt;
        generation += 1;
      });
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _fillOptions(Map<String, dynamic> root) {
    extra = Map.of(root)
      ..remove('limits')
      ..remove('vocalGenders')
      ..remove('instrumental')
      ..remove('styleCategories')
      ..remove('audioReference');
    final limitJson = asMap(root['limits']);
    for (final key in limits.keys) {
      limits[key] = limitJson[key] == null ? '' : '${limitJson[key]}';
    }
    final idea = limitJson['ideaMaxChars'];
    ideaMaxChars = idea is num && idea > 0 ? idea.toInt() : 500;
    vocals
      ..clear()
      ..addAll([
        for (final item in asList(root['vocalGenders']).map(asMap))
          _VocalRow(
            '${item['code'] ?? ''}',
            _Localized.from(item['label']),
            item['enabled'] != false,
            item['defaultFlag'] == true,
          ),
      ]);
    final instrumental = asMap(root['instrumental']);
    instrumentalEnabled = instrumental['enabled'] != false;
    instrumentalDefault = instrumental['defaultValue'] == true;
    instrumentalLabel = _Localized.from(instrumental['label']);
    categories
      ..clear()
      ..addAll([
        for (final item in asList(root['styleCategories']).map(asMap))
          _CategoryRow(
            '${item['code'] ?? ''}',
            _Localized.from(item['title']),
            item['enabled'] != false,
            [
              for (final option in asList(item['options']).map(asMap))
                _OptionRow(
                  '${option['code'] ?? ''}',
                  _Localized.from(option['label']),
                  '${option['value'] ?? option['code'] ?? ''}',
                  option['enabled'] != false,
                ),
            ],
          ),
      ]);
    final reference = root['audioReference'];
    audioReferenceEnabled = reference is Map;
    final referenceJson = asMap(reference);
    audioReference['minSeconds'] = '${referenceJson['minSeconds'] ?? ''}';
    audioReference['maxSeconds'] = '${referenceJson['maxSeconds'] ?? ''}';
    final bytes = (referenceJson['maxBytes'] as num?)?.toInt();
    audioReference['maxMegabytes'] = bytes == null
        ? ''
        : (bytes / 1024 / 1024).toStringAsFixed(0);
    audioReference['formats'] = asList(referenceJson['formats']).join(',');
  }

  void _fillInspirations(Map<String, dynamic> root) {
    final batchSize = root['batchSize'];
    batchSizeController.text = batchSize is num ? '${batchSize.toInt()}' : '4';
    for (final language in _languages) {
      inspirationControllers[language]!.text = asList(
        root[language],
      ).map((item) => '$item').join('\n');
    }
  }

  /// 拼出要保存的创作选项；有问题返回错误文案。
  (Map<String, dynamic>?, String?) _buildOptions() {
    final limitJson = <String, int>{};
    for (final entry in limits.entries) {
      final value = int.tryParse(entry.value.trim());
      if (value == null || value <= 0) return (null, '字数上限要填正整数');
      limitJson[entry.key] = value;
    }
    final vocalCodes = <String>{};
    for (final vocal in vocals) {
      if (vocal.code.trim().isEmpty || !vocalCodes.add(vocal.code.trim())) {
        return (null, '人声选项的编码不能为空或重复');
      }
      if (!vocal.label.complete) return (null, '人声“${vocal.code}”三种语言的文字都要填');
    }
    if (!instrumentalLabel.complete) return (null, '纯音乐三种语言的文字都要填');
    final categoryCodes = <String>{};
    for (final category in categories) {
      if (category.code.trim().isEmpty ||
          !categoryCodes.add(category.code.trim())) {
        return (null, '风格分组的编码不能为空或重复');
      }
      if (!category.title.complete) {
        return (null, '风格分组“${category.code}”三种语言的标题都要填');
      }
      final optionCodes = <String>{};
      for (final option in category.options) {
        if (option.code.trim().isEmpty ||
            !optionCodes.add(option.code.trim())) {
          return (null, '分组“${category.code}”里选项编码不能为空或重复');
        }
        if (!option.label.complete) {
          return (null, '选项“${option.code}”三种语言的文字都要填');
        }
      }
    }
    Map<String, dynamic>? reference;
    if (audioReferenceEnabled) {
      final min = int.tryParse(audioReference['minSeconds']!.trim());
      final max = int.tryParse(audioReference['maxSeconds']!.trim());
      final megabytes = int.tryParse(audioReference['maxMegabytes']!.trim());
      final formats = audioReference['formats']!
          .split(RegExp(r'[\s,，]+'))
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
      if (min == null || max == null || min <= 0 || max < min) {
        return (null, '改编原歌时长：最短、最长要是正整数，且最短不大于最长');
      }
      if (megabytes == null || megabytes <= 0 || formats.isEmpty) {
        return (null, '改编原歌：文件上限要填正整数，格式至少一个');
      }
      reference = {
        'minSeconds': min,
        'maxSeconds': max,
        'formats': formats,
        'maxBytes': megabytes * 1024 * 1024,
      };
    }
    return (
      {
        ...extra,
        'limits': limitJson,
        'vocalGenders': [
          for (var i = 0; i < vocals.length; i++)
            {
              'code': vocals[i].code.trim(),
              'label': vocals[i].label.toJson(),
              'enabled': vocals[i].enabled,
              'defaultFlag': vocals[i].defaultFlag,
              'sortOrder': i + 1,
            },
        ],
        'instrumental': {
          'enabled': instrumentalEnabled,
          'defaultValue': instrumentalDefault,
          'label': instrumentalLabel.toJson(),
        },
        'styleCategories': [
          for (var i = 0; i < categories.length; i++)
            {
              'code': categories[i].code.trim(),
              'title': categories[i].title.toJson(),
              'enabled': categories[i].enabled,
              'sortOrder': i + 1,
              'options': [
                for (var j = 0; j < categories[i].options.length; j++)
                  {
                    'code': categories[i].options[j].code.trim(),
                    'label': categories[i].options[j].label.toJson(),
                    'value': categories[i].options[j].value.trim().isEmpty
                        ? categories[i].options[j].code.trim()
                        : categories[i].options[j].value.trim(),
                    'enabled': categories[i].options[j].enabled,
                    'sortOrder': j + 1,
                  },
              ],
            },
        ],
        'audioReference': ?reference,
      },
      null,
    );
  }

  Future<void> _saveOptions() async {
    final (value, invalid) = _buildOptions();
    if (invalid != null || value == null) {
      _toast(invalid ?? '内容不完整');
      return;
    }
    setState(() => saving = true);
    try {
      final saved = await widget.repository.api.saveMelodeerGenerationOptions(
        value,
      );
      if (!mounted) return;
      setState(() {
        _fillOptions(saved.value ?? const {});
        optionsUpdatedAt = saved.updatedAt;
        generation += 1;
      });
      _toast('创作选项已保存，App 立即读到新值');
    } catch (error) {
      _toast('保存失败：${readableError(error)}');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _saveInspirations() async {
    final batchSize = int.tryParse(batchSizeController.text.trim());
    if (batchSize == null || batchSize < 1 || batchSize > 10) {
      _toast('每批显示几条要填 1～10 的整数');
      return;
    }
    final value = <String, dynamic>{
      'batchSize': batchSize,
      for (final language in _languages)
        language: inspirationControllers[language]!.text
            .split('\n')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
    };
    setState(() => saving = true);
    try {
      final saved = await widget.repository.api.saveMelodeerInspirations(value);
      if (!mounted) return;
      setState(() {
        _fillInspirations(saved.value ?? const {});
        inspirationsUpdatedAt = saved.updatedAt;
      });
      _toast('灵感示例已保存，App 立即读到新值');
    } catch (error) {
      _toast('保存失败：${readableError(error)}');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (loading && generation == 0) {
      return const PageBody(
        children: [
          SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (generation == 0) {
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
    return PageBody(
      children: [
        Row(
          children: [
            SegmentedTabs(
              tabs: const ['创作选项', '灵感示例'],
              selected: tab,
              onChanged: (value) => setState(() => tab = value),
            ),
            const Spacer(),
            SecondaryActionButton(
              label: '重新加载',
              icon: Icons.refresh,
              onPressed: loading || saving ? null : _load,
            ),
            const SizedBox(width: 12),
            PrimaryActionButton(
              label: saving ? '保存中…' : '保存',
              icon: Icons.save_outlined,
              onPressed: saving
                  ? null
                  : tab == 0
                  ? _saveOptions
                  : _saveInspirations,
            ),
          ],
        ),
        if (error != null) ErrorBanner(message: error!),
        if (tab == 0) ..._optionsCards() else _inspirationsCard(),
      ],
    );
  }

  // ---------- 创作选项 ----------

  List<Widget> _optionsCards() {
    return [
      Text(
        '最近保存：${formatMelodeerTime(optionsUpdatedAt)}。保存后 App 端立即读到新值；文字要写简体、繁体、英文三种。',
        style: const TextStyle(color: mutedText, fontWeight: FontWeight.w700),
      ),
      ShellCard(
        title: '字数上限',
        child: Wrap(
          spacing: 18,
          runSpacing: 18,
          children: [
            _textField('limit-idea', '灵感最多字数', limits['ideaMaxChars']!, (v) {
              limits['ideaMaxChars'] = v;
            }, width: 200),
            _textField('limit-title', '歌名最多字数', limits['titleMaxChars']!, (v) {
              limits['titleMaxChars'] = v;
            }, width: 200),
            _textField(
              'limit-lyrics',
              '歌词最多字数',
              limits['lyricsMaxChars']!,
              (v) => limits['lyricsMaxChars'] = v,
              width: 200,
            ),
          ],
        ),
      ),
      ShellCard(
        title: '人声选项',
        trailing: SecondaryActionButton(
          label: '加一项',
          icon: Icons.add,
          onPressed: () => setState(
            () => vocals.add(_VocalRow('', _Localized.from(null), true, false)),
          ),
        ),
        child: vocals.isEmpty
            ? const EmptyState(label: '没有人声选项')
            : Column(
                children: [
                  for (var i = 0; i < vocals.length; i++)
                    _rowCard(
                      key: 'vocal-${vocals[i].id}',
                      onUp: i == 0 ? null : () => _move(vocals, i, -1),
                      onDown: i == vocals.length - 1
                          ? null
                          : () => _move(vocals, i, 1),
                      onDelete: () => setState(() => vocals.removeAt(i)),
                      children: [
                        _textField(
                          'vocal-${vocals[i].id}-code',
                          '编码',
                          vocals[i].code,
                          (v) => vocals[i].code = v,
                          width: 140,
                        ),
                        ..._localizedFields(
                          'vocal-${vocals[i].id}',
                          '文字',
                          vocals[i].label,
                        ),
                        _check('启用', vocals[i].enabled, (v) {
                          setState(() => vocals[i].enabled = v);
                        }),
                        _check('默认', vocals[i].defaultFlag, (v) {
                          setState(() {
                            for (final vocal in vocals) {
                              vocal.defaultFlag = false;
                            }
                            vocals[i].defaultFlag = v;
                          });
                        }),
                      ],
                    ),
                ],
              ),
      ),
      ShellCard(
        title: '纯音乐',
        child: Wrap(
          spacing: 18,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _check('提供纯音乐选项', instrumentalEnabled, (v) {
              setState(() => instrumentalEnabled = v);
            }),
            _check('默认选中', instrumentalDefault, (v) {
              setState(() => instrumentalDefault = v);
            }),
            ..._localizedFields('instrumental', '文字', instrumentalLabel),
          ],
        ),
      ),
      ShellCard(
        title: '风格分组和选项',
        trailing: SecondaryActionButton(
          label: '加分组',
          icon: Icons.add,
          onPressed: () => setState(
            () => categories.add(
              _CategoryRow('', _Localized.from(null), true, []),
            ),
          ),
        ),
        child: categories.isEmpty
            ? const EmptyState(label: '没有风格分组')
            : Column(
                children: [
                  for (var i = 0; i < categories.length; i++) _categoryCard(i),
                ],
              ),
      ),
      ShellCard(
        title: '改编原歌限制',
        child: Wrap(
          spacing: 18,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _check('限制改编原歌', audioReferenceEnabled, (v) {
              setState(() => audioReferenceEnabled = v);
            }),
            if (audioReferenceEnabled) ...[
              _textField(
                'ref-min',
                '最短（秒）',
                audioReference['minSeconds']!,
                (v) => audioReference['minSeconds'] = v,
                width: 140,
              ),
              _textField(
                'ref-max',
                '最长（秒）',
                audioReference['maxSeconds']!,
                (v) => audioReference['maxSeconds'] = v,
                width: 140,
              ),
              _textField(
                'ref-size',
                '文件上限（MB）',
                audioReference['maxMegabytes']!,
                (v) => audioReference['maxMegabytes'] = v,
                width: 160,
              ),
              _textField(
                'ref-formats',
                '格式（逗号分隔）',
                audioReference['formats']!,
                (v) => audioReference['formats'] = v,
                width: 240,
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _categoryCard(int index) {
    final category = categories[index];
    return _rowCard(
      key: 'category-${category.id}',
      onUp: index == 0 ? null : () => _move(categories, index, -1),
      onDown: index == categories.length - 1
          ? null
          : () => _move(categories, index, 1),
      onDelete: () => setState(() => categories.removeAt(index)),
      children: [
        _textField(
          'category-${category.id}-code',
          '分组编码',
          category.code,
          (v) => category.code = v,
          width: 140,
        ),
        ..._localizedFields('category-${category.id}', '标题', category.title),
        _check('启用', category.enabled, (v) {
          setState(() => category.enabled = v);
        }),
        SizedBox(
          width: double.infinity,
          child: Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.only(left: 24),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: Color(0xFFE4E7EC), width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var j = 0; j < category.options.length; j++)
                  _rowCard(
                    key: 'option-${category.options[j].id}',
                    onUp: j == 0 ? null : () => _move(category.options, j, -1),
                    onDown: j == category.options.length - 1
                        ? null
                        : () => _move(category.options, j, 1),
                    onDelete: () =>
                        setState(() => category.options.removeAt(j)),
                    children: [
                      _textField(
                        'option-${category.options[j].id}-code',
                        '选项编码',
                        category.options[j].code,
                        (v) => category.options[j].code = v,
                        width: 130,
                      ),
                      ..._localizedFields(
                        'option-${category.options[j].id}',
                        '文字',
                        category.options[j].label,
                      ),
                      _textField(
                        'option-${category.options[j].id}-value',
                        '给模型的值',
                        category.options[j].value,
                        (v) => category.options[j].value = v,
                        width: 160,
                      ),
                      _check('启用', category.options[j].enabled, (v) {
                        setState(() => category.options[j].enabled = v);
                      }),
                    ],
                  ),
                TextButton.icon(
                  onPressed: () => setState(
                    () => category.options.add(
                      _OptionRow('', _Localized.from(null), '', true),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('加选项'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _move<T>(List<T> list, int index, int delta) {
    setState(() {
      final item = list.removeAt(index);
      list.insert(index + delta, item);
    });
  }

  Widget _rowCard({
    required String key,
    required List<Widget> children,
    required VoidCallback? onUp,
    required VoidCallback? onDown,
    required VoidCallback onDelete,
  }) {
    return Container(
      key: ValueKey('$generation-$key'),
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
              children: children,
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: '上移',
                onPressed: onUp,
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: '下移',
                onPressed: onDown,
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                tooltip: '删除',
                onPressed: onDelete,
                color: const Color(0xFFE11D48),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _localizedFields(String key, String label, _Localized value) => [
    for (final language in _languages)
      _textField(
        '$key-$language',
        '$label（${_languageLabels[language]}）',
        value.values[language]!,
        (v) => value.values[language] = v,
        width: 170,
      ),
  ];

  Widget _textField(
    String key,
    String label,
    String initial,
    ValueChanged<String> onChanged, {
    double width = 200,
  }) {
    return SizedBox(
      width: width,
      child: TextFormField(
        key: ValueKey('$generation-$key'),
        initialValue: initial,
        onChanged: onChanged,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(value: value, onChanged: (v) => onChanged(v == true)),
        Text(label),
      ],
    );
  }

  // ---------- 灵感示例 ----------

  Widget _inspirationsCard() {
    return ShellCard(
      title: '灵感示例（每行一条，App 按用户语言每次显示一批）',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '最近保存：${formatMelodeerTime(inspirationsUpdatedAt)}。每种语言最多 200 条，每条不超过 $ideaMaxChars 个字（创作选项里的灵感字数上限）；空行不保存。',
            style: const TextStyle(
              color: mutedText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: LabeledFilterTextField(
              controller: batchSizeController,
              label: '每批显示几条（1～10）',
              helper: 'App 每次显示这么多条，换一批再取',
              width: 240,
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 18,
            runSpacing: 18,
            children: [
              for (final language in _languages)
                SizedBox(
                  width: 360,
                  child: TextField(
                    controller: inspirationControllers[language],
                    minLines: 8,
                    maxLines: 16,
                    decoration: InputDecoration(
                      labelText: _languageLabels[language],
                      alignLabelWithHint: true,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
