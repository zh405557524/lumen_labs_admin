import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/mv_prompts.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌 AI 提示词管理，草稿与示例预览只在页面中保存。
class MelodeerPromptsPage extends StatefulWidget {
  const MelodeerPromptsPage({super.key, required this.repository});
  final AdminRepository repository;
  @override
  State<MelodeerPromptsPage> createState() => _PromptsState();
}

class _PromptsState extends State<MelodeerPromptsPage> {
  MvPromptSet? data;
  final drafts = <String, String>{};
  int selected = 0;
  int generation = 0;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _run(Future<void> Function() task) async {
    if (busy || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await task();
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException ? e.message : readableError(e),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> _replaceDrafts() async =>
      drafts.isEmpty ||
      await confirmMelodeerAction(
        context,
        title: '替换未发布的草稿？',
        message: '当前页面的未发布改动将被替换。可先导出 JSON 备份。',
        confirmLabel: '替换',
      );

  Future<void> _load() async {
    if (!await _replaceDrafts()) return;
    await _run(() async {
      final loaded = await widget.repository.mvPrompts();
      if (!mounted) return;
      data = loaded;
      selected = 0;
      drafts.clear();
      generation++;
    });
  }

  Future<void> _publish(
    MvPrompt p,
    String? text, {
    bool rollback = false,
  }) async {
    final current = data!;
    final action = text == null
        ? '恢复默认'
        : rollback
        ? '回滚并发布'
        : '发布';
    if (text != null && p.problem(text) != null) {
      _notify(p.problem(text)!);
      return;
    }
    final yes = await confirmMelodeerAction(
      context,
      title: '$action · ${p.name}',
      message: '确认后立即用于后续的${p.name}请求。其他模板不变。当前模板的未发布改动将被替换。',
      confirmLabel: '确认$action',
    );
    if (!yes || !mounted) return;
    await _run(() async {
      final updated = await widget.repository.publishMvPrompt(
        p.key,
        current.revision,
        text,
      );
      if (!mounted) return;
      data = updated;
      drafts.remove(p.key);
      generation++;
      _notify('${p.name}已更新');
    });
  }

  Future<void> _import() => _run(() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    if (files == null || !mounted) return;
    final bytes = files.files.single.bytes;
    if (bytes == null || bytes.length > 1024 * 1024) {
      throw const FormatException('请选择 1 MB 内的 JSON 文件');
    }
    final parsed = data!.readDrafts(utf8.decode(bytes));
    if (!await _replaceDrafts() || !mounted) return;
    drafts.addAll(parsed);
    drafts.removeWhere(
      (k, v) => data!.current(data!.prompts.firstWhere((p) => p.key == k)) == v,
    );
    generation++;
    _notify(drafts.isEmpty ? '与当前生效内容一致' : '已载入草稿，请逐项确认发布');
  });

  Future<void> _export() => _run(() async {
    await FilePicker.saveFile(
      fileName: 'ai-prompts.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: Uint8List.fromList(utf8.encode(data!.exportJson(drafts))),
    );
  });

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d == null || d.prompts.isEmpty) {
      return PageBody(
        children: [
          if (busy)
            const Center(child: CircularProgressIndicator())
          else ...[
            ErrorBanner(message: error ?? '没有可用模板'),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: _load, child: const Text('重新加载')),
            ),
          ],
        ],
      );
    }
    final p = d.prompts[selected];
    final text = drafts[p.key] ?? d.current(p);
    final history = (d.history[p.key] as List?) ?? const [];
    final issue = p.problem(text);
    final custom = d.overrides.containsKey(p.key);
    return PageBody(
      children: [
        if (error != null) ErrorBanner(message: error!),
        if (busy) const LinearProgressIndicator(),
        ShellCard(
          title: 'MV 制作',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final (i, item) in d.prompts.indexed)
                    ChoiceChip(
                      label: Text(
                        '${item.name}${drafts.containsKey(item.key) ? " · 草稿" : ""}',
                      ),
                      selected: selected == i,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => selected = i),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy ? null : _import,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('导入 JSON'),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : _export,
                    icon: const Icon(Icons.download),
                    label: Text(drafts.isEmpty ? '导出 JSON' : '导出含草稿的 JSON'),
                  ),
                  TextButton.icon(
                    onPressed: busy ? null : _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('刷新'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (d.prompts.any((item) => item.key == 'story'))
                const Text(
                  '电脑只提取并上传 BPM、拍点和能量曲线。服务端用 Claude 结合歌词做音乐艺术分析、创作全曲故事。同一歌曲版本复用已有分析与故事，修改模板只影响后续处理。每次新建 MV 会按选段创作导演剧本和分镜。',
                ),
              const Text('导入只更新本页草稿，离开页面后草稿会丢失。预览仅替换示例变量，不调用模型。'),
            ],
          ),
        ),
        ShellCard(
          title: p.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SelectableText(
                '${p.code}   ·   ${p.definition['capability']}   ·   当前生效：${custom ? "已发布版本" : "文件默认值"}',
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: ValueKey('$generation-${p.key}'),
                initialValue: text,
                readOnly: busy,
                minLines: 8,
                maxLines: 16,
                style: const TextStyle(fontSize: 14, height: 1.55),
                decoration: InputDecoration(
                  labelText: '提示词模板',
                  alignLabelWithHint: true,
                  errorText: issue,
                  errorMaxLines: 3,
                  counterText: '${text.runes.length} / 8000',
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() {
                  if (v == d.current(p)) {
                    drafts.remove(p.key);
                  } else {
                    drafts[p.key] = v;
                  }
                }),
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (drafts.containsKey(p.key))
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              drafts.remove(p.key);
                              generation++;
                            }),
                      child: const Text('撤销编辑'),
                    ),
                  OutlinedButton(
                    onPressed: busy || !custom ? null : () => _publish(p, null),
                    child: const Text('恢复默认'),
                  ),
                  PrimaryActionButton(
                    label: '发布',
                    icon: Icons.publish,
                    onPressed:
                        busy || issue != null || !drafts.containsKey(p.key)
                        ? null
                        : () => _publish(p, text),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ExpansionTile(
                title: const Text('变量说明与示例'),
                children: [
                  for (final v in p.variables)
                    ListTile(
                      title: SelectableText(
                        '{${v["name"]}}  ·  ${v["label"]}  ·  ${v["required"] == false ? "可选" : "必填"}',
                      ),
                      subtitle: SelectableText(v['example'].toString()),
                    ),
                ],
              ),
              _content('示例预览', p.preview(text)),
              _content('文件默认值', p.fallback),
              ExpansionTile(
                key: ValueKey('history-${p.key}'),
                title: Text('历史版本（${history.length}）'),
                children: [
                  if (history.isEmpty) const ListTile(title: Text('暂无发布历史')),
                  for (final h in history)
                    ExpansionTile(
                      title: Text(
                        '${DateTime.parse(h["replacedAt"]).toLocal().toString().split(".").first}  ·  由 ${h["replacedBy"]} 替换',
                      ),
                      children: [
                        SelectableText(h['template']),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () =>
                                    _publish(p, h['template'], rollback: true),
                          child: const Text('回滚并发布'),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content(String title, String body) => ExpansionTile(
    title: Text(title),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    childrenPadding: const EdgeInsets.all(16),
    children: [SelectableText(body)],
  );
}
