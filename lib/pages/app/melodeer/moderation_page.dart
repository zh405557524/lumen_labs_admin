import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌审核开关页（布局参考喵喵写歌后台的作品审核配置页）：通用策略 + 各环节开关，
/// 每次切换二次确认后立即保存；只影响之后新生成的作品。
class MelodeerModerationPage extends StatefulWidget {
  const MelodeerModerationPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerModerationPage> createState() => _MelodeerModerationPageState();
}

/// 一个审核环节的说明。
class _StepSpec {
  const _StepSpec(this.key, this.title, this.stage, this.content, this.impact);

  final String key;
  final String title;
  final String stage;
  final String content;
  final String impact;
}

/// 小鹿写歌用到的审核环节（key 是共用审核策略的环节编码）。
const _steps = [
  _StepSpec(
    'taskCreateText',
    '创建前文本审核',
    '创建前',
    '审核歌名、灵感、歌词、风格等文字（帮写歌词同样适用）',
    '关闭后，提交写歌和帮写歌词时不再审核文字输入。',
  ),
  _StepSpec(
    'sourceAudio',
    '改编原歌审核',
    '源素材',
    '审核改编用的原歌音频',
    '关闭后，改编的原歌不再送第三方音频审核。',
  ),
  _StepSpec(
    'workTitle',
    '最终歌名审核',
    '生成完成',
    '审核渠道返回的歌名',
    '关闭后，最终歌名不再决定作品是否不通过或审核异常。',
  ),
  _StepSpec('workText', '最终歌词审核', '生成完成', '审核渠道返回的歌词', '关闭后，最终歌词不再送第三方文本审核。'),
  _StepSpec(
    'workAudio',
    '最终音频审核',
    '生成完成',
    '审核生成的音频',
    '关闭后，生成的音频不再等待第三方音频审核结果。',
  ),
];

class _MelodeerModerationPageState extends State<MelodeerModerationPage> {
  MelodeerModerationPolicy? policy;
  String? error;
  bool loading = true;
  bool saving = false;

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
      final loaded = await widget.repository.api.melodeerModerationPolicy();
      if (mounted) setState(() => policy = loaded);
    } catch (value) {
      if (mounted) {
        setState(() {
          policy = null;
          error = readableError(value);
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _confirmAndSave(
    String title,
    bool enabled,
    MelodeerModerationPolicy next,
  ) async {
    final action = enabled ? '开启' : '关闭';
    final confirmed = await confirmMelodeerAction(
      context,
      title: '$action$title',
      message: '本次修改只影响之后新生成的作品；已经在审核中或已完成的作品不会自动改状态。',
      confirmLabel: '确认$action',
      danger: !enabled,
    );
    if (!confirmed || !mounted) return;
    setState(() => saving = true);
    try {
      final saved = await widget.repository.api.saveMelodeerModerationPolicy(
        next,
      );
      if (!mounted) return;
      setState(() => policy = saved);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$title已$action，之后新生成的作品生效')));
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('保存失败：${readableError(value)}')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = policy;
    return PageBody(
      children: [
        ShellCard(
          title: '通用策略',
          trailing: SecondaryActionButton(
            label: '重新加载',
            icon: Icons.refresh,
            onPressed: loading || saving ? null : _load,
          ),
          child: _content(current),
        ),
        if (current != null)
          ShellCard(
            title: '小鹿写歌审核环节',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < _steps.length; index++) ...[
                  if (index > 0) _divider(),
                  _switchRow(
                    title: _steps[index].title,
                    stage: _steps[index].stage,
                    content: _steps[index].content,
                    impact: _steps[index].impact,
                    value: current.stepEnabled(_steps[index].key),
                    onChanged: (enabled) => _confirmAndSave(
                      _steps[index].title,
                      enabled,
                      current.copyWith(
                        stepKey: _steps[index].key,
                        stepEnabled: enabled,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _content(MelodeerModerationPolicy? current) {
    if (loading && current == null) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (current == null) {
      return ErrorBanner(message: error ?? '加载失败');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '只影响之后新生成的作品。自动审核提供方：${current.provider.isEmpty ? '-' : current.provider}'
            '${current.configured ? '' : '（还没保存过，当前显示的是兜底值：自动开、人工关）'}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 16),
        if (error != null) ...[
          ErrorBanner(message: error!),
          const SizedBox(height: 14),
        ],
        _switchRow(
          title: '第三方自动审核总开关',
          stage: '通用策略',
          content: '控制小鹿写歌是否调用第三方内容安全审核',
          impact: '关闭后，下方各环节都不会调用第三方；人工审核开关不受影响。',
          value: current.thirdPartyReviewEnabled,
          onChanged: (enabled) => _confirmAndSave(
            '第三方自动审核总开关',
            enabled,
            current.copyWith(thirdPartyReviewEnabled: enabled),
          ),
        ),
        _divider(),
        _switchRow(
          title: '人工审核开关',
          stage: '通用策略',
          content: '开启后，新作品生成完先进入“待人工审核”，App 显示审核中，后台通过后才能播放',
          impact: '关闭后，新作品不再等后台人工审核；不影响第三方自动审核。',
          value: current.manualReviewEnabled,
          onChanged: (enabled) => _confirmAndSave(
            '人工审核开关',
            enabled,
            current.copyWith(manualReviewEnabled: enabled),
          ),
        ),
        _divider(),
        _switchRow(
          title: '自动审核出错时拦下（failClosed）',
          stage: '通用策略',
          content: '开启后，第三方审核出错时按不通过处理或停在审核，不放行',
          impact: '关闭后，第三方审核出错时放行，只记录异常。',
          value: current.failClosed,
          onChanged: (enabled) => _confirmAndSave(
            '自动审核出错时拦下',
            enabled,
            current.copyWith(failClosed: enabled),
          ),
        ),
        if (saving || loading) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(minHeight: 3),
        ],
      ],
    );
  }

  Widget _switchRow({
    required String title,
    required String stage,
    required String content,
    required String impact,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: inkColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const StatusTag('适用 App：小鹿写歌'),
                  StatusTag('阶段：$stage'),
                  Text(
                    content,
                    style: const TextStyle(
                      color: mutedText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '关闭影响：$impact',
                style: const TextStyle(
                  color: Color(0xFF8A8FA3),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Switch(
          key: ValueKey('melodeer-moderation-$title'),
          value: value,
          onChanged: saving ? null : onChanged,
        ),
      ],
    );
  }

  Widget _divider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 18),
    child: Divider(height: 1),
  );
}
