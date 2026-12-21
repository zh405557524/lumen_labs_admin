import 'dart:convert';

/// 单个提示词的文件定义，包含后台预览使用的变量样例。
class MvPrompt {
  MvPrompt(this.definition);
  final Map<String, dynamic> definition;
  String get code => definition['promptCode'] as String;
  String get key => code.split('.').last;
  String get name => definition['displayName'] as String;
  String get fallback => definition['templates']['userPrompt'] as String;
  List<Map<String, dynamic>> get variables =>
      (definition['variables'] as List).cast<Map<String, dynamic>>();
  static final _slot = RegExp(r'\{([a-zA-Z][a-zA-Z0-9_]*)\}');

  /// 发布前检查必需变量以及未知占位符，不解析输出 JSON 示例。
  String? problem(String text) {
    if (text.trim().isEmpty || text.runes.length > 8000) {
      return '提示词须为 1～8000 字';
    }
    final expected = variables.map((e) => e['name'] as String).toSet();
    final found = _slot.allMatches(text).map((m) => m[1]!).toSet();
    final missing = variables
        .where((v) => v['required'] != false)
        .map((v) => v['name'] as String)
        .toSet()
        .difference(found);
    if (missing.isNotEmpty) return '缺少变量 ${missing.join('、')}';
    final extra = found.difference(expected);
    return extra.isEmpty ? null : '未知变量 ${extra.join('、')}';
  }

  /// 本地替换样例，不调用模型。
  String preview(String text) {
    final values = {for (final v in variables) v['name']: v['example']};
    return text.replaceAllMapped(
      _slot,
      (m) => values[m[1]]?.toString() ?? m[0]!,
    );
  }
}

/// 目录与发布状态分离，导出仅含可移植的模板，不含管理员或历史信息。
class MvPromptSet {
  MvPromptSet.fromJson(Map<String, dynamic> data)
    : revision = data['revision'] as String,
      prompts = (data['catalog']['prompts'] as List)
          .map((v) => MvPrompt(v as Map<String, dynamic>))
          .toList(),
      overrides = Map<String, String>.from(data['overrides'] as Map),
      history = Map<String, dynamic>.from(data['history'] as Map);
  final String revision;
  final List<MvPrompt> prompts;
  final Map<String, String> overrides;
  final Map<String, dynamic> history;
  String current(MvPrompt p) => overrides[p.key] ?? p.fallback;

  String exportJson(Map<String, String> drafts) =>
      const JsonEncoder.withIndent('  ').convert({
        'appCode': 'melodeer',
        'schemaVersion': 1,
        'prompts': [
          for (final p in prompts)
            {
              ...p.definition,
              'templates': {'userPrompt': drafts[p.key] ?? current(p)},
            },
        ],
      });

  /// 校验整份文件后才写入页面草稿，也接受此前导出的三字段 JSON。
  Map<String, String> readDrafts(String raw) {
    final data = jsonDecode(raw);
    if (data is! Map) throw const FormatException('需要 JSON 对象');
    final result = <String, String>{};
    if (data.containsKey('prompts')) {
      if (data['appCode'] != 'melodeer' ||
          data['schemaVersion'] != 1 ||
          data['prompts'] is! List) {
        throw const FormatException('需要小鹿写歌版本 1 的提示词目录');
      }
      for (final entry in data['prompts']) {
        if (entry is! Map) throw const FormatException('模板格式错误');
        final p = prompts
            .where((v) => v.code == entry['promptCode'])
            .firstOrNull;
        if (p == null ||
            result.containsKey(p.key) ||
            entry['templates'] is! Map ||
            entry['templates']['userPrompt'] is! String ||
            entry['templates'].length != 1 ||
            entry['capability'] != p.definition['capability']) {
          throw const FormatException('模板重复、类型不符或格式错误');
        }
        result[p.key] = entry['templates']['userPrompt'] as String;
      }
    } else {
      for (final p in prompts) {
        if (data[p.key] is String) result[p.key] = data[p.key] as String;
      }
    }
    // 三项及五项旧目录保留新模板的当前草稿。
    const legacy = {'storyboard', 'image', 'video'};
    const previous = {...legacy, 'story', 'director'};
    final keys = result.keys.toSet();
    final old = [
      legacy,
      previous,
    ].any((set) => keys.length == set.length && keys.containsAll(set));
    for (final p in prompts) {
      if (old && !keys.contains(p.key)) continue;
      final issue = p.problem(result[p.key] ?? '');
      if (issue != null) throw FormatException('${p.name}：$issue');
    }
    return result;
  }
}
