import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌情景写歌配置页：场景 → 题 → 卡片三层编辑（三种语言并排，emoji 图标），整份保存。
///
/// 结构见 data-model 3.5；保存前做前端基本检查（编号、多选上限、风格题的对应风格），以后端检查为准。
/// 删除、排序都只改页面草稿，点保存才生效；保存失败时编辑内容保留，顶部红条显示后端指出的位置。
class MelodeerScenariosPage extends StatefulWidget {
  const MelodeerScenariosPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerScenariosPage> createState() => _MelodeerScenariosPageState();
}

const _languageLabels = {'zh-Hans': '简体', 'zh-Hant': '繁体', 'en': '英文'};

class _MelodeerScenariosPageState extends State<MelodeerScenariosPage> {
  MelodeerScenarioConfig? config;
  DateTime? updatedAt;
  bool loading = true;
  bool saving = false;
  String? loadError;
  String? saveError;
  int scenarioIndex = 0;
  int questionIndex = 0;

  /// 每次载入或保存后递增，让输入框按新数据重建。
  int generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final loaded = await widget.repository.api.melodeerScenarios();
      if (!mounted) return;
      setState(() => _fill(loaded));
    } catch (value) {
      if (mounted) setState(() => loadError = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _fill(MelodeerConfigValue value) {
    config = MelodeerScenarioConfig.fromJson(value.value);
    updatedAt = value.updatedAt;
    saveError = null;
    scenarioIndex = 0;
    questionIndex = 0;
    generation += 1;
  }

  Future<void> _save() async {
    final current = config;
    if (current == null) return;
    final problem = current.localProblem();
    if (problem != null) {
      _toast(problem);
      return;
    }
    setState(() {
      saving = true;
      saveError = null;
    });
    try {
      final saved = await widget.repository.api.saveMelodeerScenarios(
        current.toJson(),
      );
      if (!mounted) return;
      setState(() => _fill(saved));
      _toast('已保存，App 下次进入情景写歌时生效');
    } catch (value) {
      // 编辑内容不清，顶部红条显示后端写明的位置。
      if (mounted) setState(() => saveError = '保存失败：${readableError(value)}');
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

  Future<void> _delete<T>(List<T> list, int index, String what) async {
    final confirmed = await confirmMelodeerAction(
      context,
      title: '删除$what',
      message: '只删页面上的草稿，点“保存”后才生效。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      list.removeAt(index);
      final last = list.isEmpty ? 0 : list.length - 1;
      if (what == '场景') {
        scenarioIndex = scenarioIndex.clamp(0, last);
        questionIndex = 0;
      } else if (what == '题') {
        questionIndex = questionIndex.clamp(0, last);
      }
    });
  }

  void _move<T>(
    List<T> list,
    int index,
    int delta, {
    bool selectScenario = false,
    bool selectQuestion = false,
  }) {
    setState(() {
      final item = list.removeAt(index);
      list.insert(index + delta, item);
      if (selectScenario) scenarioIndex = index + delta;
      if (selectQuestion) questionIndex = index + delta;
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = config;
    if (loading && current == null) {
      return const PageBody(
        children: [
          SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (current == null) {
      return PageBody(
        children: [
          ErrorBanner(message: loadError ?? '加载失败'),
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
    final scenarios = current.scenarios;
    final scenario = scenarios.isEmpty
        ? null
        : scenarios[scenarioIndex.clamp(0, scenarios.length - 1)];
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '最近保存：${formatMelodeerTime(updatedAt)}。保存后 App 下次进入情景写歌时生效，已建的任务不受影响。',
                style: const TextStyle(
                  color: mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SecondaryActionButton(
              label: '重新加载',
              icon: Icons.refresh,
              onPressed: loading || saving ? null : _load,
            ),
            const SizedBox(width: 12),
            PrimaryActionButton(
              label: saving ? '保存中…' : '保存',
              icon: Icons.save_outlined,
              onPressed: saving ? null : _save,
            ),
          ],
        ),
        if (saveError != null) ErrorBanner(message: saveError!),
        if (loadError != null) ErrorBanner(message: loadError!),
        ShellCard(
          title: '场景（${scenarios.length}）',
          trailing: SecondaryActionButton(
            label: '新增场景',
            icon: Icons.add,
            onPressed: () => setState(() {
              scenarios.add(MelodeerScenario());
              scenarioIndex = scenarios.length - 1;
              questionIndex = 0;
            }),
          ),
          child: scenarios.isEmpty
              ? const EmptyState(label: '还没有场景：App 的情景写歌入口显示“暂未开放”')
              : _chips(
                  labels: [
                    for (final item in scenarios)
                      '${item.icon} ${_name(item.name, item.code)}${item.enabled ? '' : '（停用）'}',
                  ],
                  selected: scenarioIndex,
                  onSelect: (index) => setState(() {
                    scenarioIndex = index;
                    questionIndex = 0;
                  }),
                ),
        ),
        if (scenario != null) ..._scenarioCards(scenarios, scenario),
      ],
    );
  }

  List<Widget> _scenarioCards(
    List<MelodeerScenario> scenarios,
    MelodeerScenario scenario,
  ) {
    final index = scenarioIndex.clamp(0, scenarios.length - 1);
    final key = 's${identityHashCode(scenario)}';
    final questions = scenario.questions;
    final question = questions.isEmpty
        ? null
        : questions[questionIndex.clamp(0, questions.length - 1)];
    return [
      ShellCard(
        title: '场景 ${scenario.code.isEmpty ? '（未填编号）' : scenario.code}',
        trailing: _orderButtons(
          onUp: index == 0
              ? null
              : () => _move(scenarios, index, -1, selectScenario: true),
          onDown: index == scenarios.length - 1
              ? null
              : () => _move(scenarios, index, 1, selectScenario: true),
          onDelete: () => _delete(scenarios, index, '场景'),
        ),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _text('$key-code', '编号', scenario.code, (v) {
              setState(() => scenario.code = v);
            }, width: 160),
            _text('$key-icon', 'emoji 图标', scenario.icon, (v) {
              setState(() => scenario.icon = v);
            }, width: 110),
            _check('启用', scenario.enabled, (v) {
              setState(() => scenario.enabled = v);
            }),
            ..._localized(
              '$key-name',
              '名称',
              scenario.name,
              onChanged: () {
                setState(() {});
              },
            ),
            ..._localized('$key-desc', '说明', scenario.description),
            ..._localized('$key-template', '句式', scenario.template, width: 360),
            const SizedBox(
              width: double.infinity,
              child: Text(
                '句式里 {题目编号} 是答案的位置，[ ] 里是可省的一段（没答就整段去掉），例：写一首生日歌[，送给{who}]',
                style: TextStyle(color: mutedText),
              ),
            ),
          ],
        ),
      ),
      ShellCard(
        title: '题目（${questions.length}）',
        trailing: SecondaryActionButton(
          label: '新增题',
          icon: Icons.add,
          onPressed: () => setState(() {
            questions.add(MelodeerScenarioQuestion());
            questionIndex = questions.length - 1;
          }),
        ),
        child: questions.isEmpty
            ? const EmptyState(label: '这个场景还没有题')
            : _chips(
                labels: [
                  for (final item in questions)
                    '${_name(item.title, item.code)}${item.enabled ? '' : '（停用）'}',
                ],
                selected: questionIndex,
                onSelect: (value) => setState(() => questionIndex = value),
              ),
      ),
      if (question != null) ..._questionCards(questions, question),
    ];
  }

  List<Widget> _questionCards(
    List<MelodeerScenarioQuestion> questions,
    MelodeerScenarioQuestion question,
  ) {
    final index = questionIndex.clamp(0, questions.length - 1);
    final key = 'q${identityHashCode(question)}';
    final options = question.options;
    return [
      ShellCard(
        title: '题 ${question.code.isEmpty ? '（未填编号）' : question.code}',
        trailing: _orderButtons(
          onUp: index == 0
              ? null
              : () => _move(questions, index, -1, selectQuestion: true),
          onDown: index == questions.length - 1
              ? null
              : () => _move(questions, index, 1, selectQuestion: true),
          onDelete: () => _delete(questions, index, '题'),
        ),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _text('$key-code', '编号', question.code, (v) {
              setState(() => question.code = v);
            }, width: 160),
            SizedBox(
              width: 150,
              child: DropdownButtonFormField<String>(
                key: ValueKey('$generation-$key-mode'),
                initialValue: question.selectMode == 'MULTIPLE'
                    ? 'MULTIPLE'
                    : 'SINGLE',
                decoration: const InputDecoration(labelText: '选择方式'),
                items: const [
                  DropdownMenuItem(value: 'SINGLE', child: Text('单选')),
                  DropdownMenuItem(value: 'MULTIPLE', child: Text('多选')),
                ],
                onChanged: (value) =>
                    setState(() => question.selectMode = value ?? 'SINGLE'),
              ),
            ),
            if (question.selectMode == 'MULTIPLE')
              _text(
                '$key-max',
                '最多选几项',
                '${question.maxSelect}',
                (v) => question.maxSelect = int.tryParse(v.trim()) ?? 0,
                width: 120,
              ),
            _check('风格题', question.isStyle, (v) {
              setState(() => question.isStyle = v);
            }),
            _check('启用', question.enabled, (v) {
              setState(() => question.enabled = v);
            }),
            ..._localized(
              '$key-title',
              '题目',
              question.title,
              onChanged: () {
                setState(() {});
              },
            ),
          ],
        ),
      ),
      ShellCard(
        title: '卡片（${options.length}）',
        trailing: SecondaryActionButton(
          label: '新增卡片',
          icon: Icons.add,
          onPressed: () =>
              setState(() => options.add(MelodeerScenarioOption())),
        ),
        child: options.isEmpty
            ? const EmptyState(label: '这道题还没有卡片（启用的题至少要两张启用的卡片）')
            : Column(
                children: [
                  for (var i = 0; i < options.length; i++)
                    _optionRow(question, options, i),
                ],
              ),
      ),
    ];
  }

  Widget _optionRow(
    MelodeerScenarioQuestion question,
    List<MelodeerScenarioOption> options,
    int index,
  ) {
    final option = options[index];
    final key = 'o${identityHashCode(option)}';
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
              children: [
                _text('$key-code', '编号', option.code, (v) {
                  option.code = v;
                }, width: 130),
                _text('$key-icon', 'emoji', option.icon, (v) {
                  option.icon = v;
                }, width: 80),
                ..._localized('$key-label', '文字', option.label),
                if (question.isStyle)
                  _text('$key-style', '对应风格', option.styleValue, (v) {
                    option.styleValue = v;
                  }, width: 160),
                _check('启用', option.enabled, (v) {
                  setState(() => option.enabled = v);
                }),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: '上移',
                onPressed: index == 0 ? null : () => _move(options, index, -1),
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: '下移',
                onPressed: index == options.length - 1
                    ? null
                    : () => _move(options, index, 1),
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                tooltip: '删除',
                onPressed: () => _delete(options, index, '卡片'),
                color: const Color(0xFFE11D48),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chips({
    required List<String> labels,
    required int selected,
    required ValueChanged<int> onSelect,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < labels.length; i++)
          ChoiceChip(
            label: Text(labels[i]),
            selected: i == selected,
            onSelected: (_) => onSelect(i),
          ),
      ],
    );
  }

  Widget _orderButtons({
    required VoidCallback? onUp,
    required VoidCallback? onDown,
    required VoidCallback onDelete,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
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
    );
  }

  String _name(Map<String, String> text, String code) {
    final name = text['zh-Hans']?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return code.trim().isEmpty ? '（未命名）' : code.trim();
  }

  List<Widget> _localized(
    String key,
    String label,
    Map<String, String> value, {
    double width = 200,
    VoidCallback? onChanged,
  }) => [
    for (final language in melodeerLanguages)
      _text(
        '$key-$language',
        '$label（${_languageLabels[language]}）',
        value[language] ?? '',
        (v) {
          value[language] = v;
          onChanged?.call();
        },
        width: width,
      ),
  ];

  Widget _text(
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
}
