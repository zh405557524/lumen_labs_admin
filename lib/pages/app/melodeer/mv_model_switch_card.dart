import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../../models/melodeer_models.dart';
import '../../../models/melodeer_mv_switch.dart';

/// “MV 用哪家模型”：两个下拉加一个切换按钮。
///
/// 每次切换都先读后台最新数据再算要做什么，所以中途失败后重试不会重复新建；
/// 只提交切换涉及的改动，页面下方没保存的草稿不带上去。
class MvModelSwitchCard extends StatefulWidget {
  const MvModelSwitchCard({
    super.key,
    required this.repository,
    required this.value,
    required this.enabled,
    required this.hasDraft,
    required this.onBusy,
    required this.onSwitched,
  });

  final AdminRepository repository;

  /// 页面当前的 MV 配置；换了一份（重新加载、保存）就跟着刷新模型列表。
  final MelodeerMvSettingsValue value;
  final bool enabled;
  final bool Function() hasDraft;
  final ValueChanged<bool> onBusy;

  /// 写过后台以后回传最新配置；没读到为空，附带要给用户看的话。
  final void Function(MelodeerMvSettingsValue? fresh, String message)
  onSwitched;

  @override
  State<MvModelSwitchCard> createState() => _MvModelSwitchCardState();
}

/// 切换要用的三份后台数据。
class _Snapshot {
  const _Snapshot(this.value, this.models, this.providers);

  final MelodeerMvSettingsValue value;
  final List<AiModelConfig> models;
  final List<AiModelProvider> providers;
}

class _MvModelSwitchCardState extends State<MvModelSwitchCard>
    with AutomaticKeepAliveClientMixin {
  List<AiModelConfig>? models;
  List<AiModelProvider> providers = [];
  final picked = <MvModelSlot, String?>{};
  bool loading = false;
  bool busy = false;
  String progress = '';
  String? loadError;
  String? problem;
  String? success;

  /// 每次重读加一，迟到的旧结果作废。
  int loadToken = 0;

  @override
  bool get wantKeepAlive => true;

  ApiClient get _api => widget.repository.api;

  @override
  void initState() {
    super.initState();
    _loadModels();
  }

  @override
  void didUpdateWidget(MvModelSwitchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!busy && !identical(oldWidget.value, widget.value)) _loadModels();
  }

  Future<void> _loadModels() async {
    final token = ++loadToken;
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final modelsFuture = _api.aiModels();
      final providersFuture = _api.aiModelProviders();
      final result = await (modelsFuture, providersFuture).wait;
      if (!mounted || token != loadToken) return;
      setState(() => _apply(result.$1, result.$2));
    } on ParallelWaitError catch (error) {
      if (!mounted || token != loadToken) return;
      final errors = error.errors as (AsyncError?, AsyncError?);
      setState(
        () => loadError =
            '模型列表没读到：${_why((errors.$1 ?? errors.$2)?.error ?? error)}',
      );
    } finally {
      if (mounted && token == loadToken) setState(() => loading = false);
    }
  }

  void _apply(
    List<AiModelConfig> newModels,
    List<AiModelProvider> newProviders,
  ) {
    final first = models == null;
    models = newModels;
    providers = newProviders;
    for (final slot in MvModelSlot.values) {
      final options = mvModelOptions(slot, newModels, newProviders);
      final keep = options.any((o) => o.key == picked[slot]);
      if (first || !keep) {
        picked[slot] = options.where((o) => o.inUse).firstOrNull?.key;
      }
    }
  }

  Future<_Snapshot> _fetch() async {
    final value = await _api.melodeerMvSettings();
    final newModels = await _api.aiModels();
    final newProviders = await _api.aiModelProviders();
    return _Snapshot(value, newModels, newProviders);
  }

  MvSwitchPlan _plan(_Snapshot snapshot) => buildMvSwitchPlan(
    value: snapshot.value,
    models: snapshot.models,
    providers: snapshot.providers,
    picked: picked,
  );

  void _setBusy(bool value, [String text = '']) {
    if (!mounted) return;
    if (busy != value) widget.onBusy(value);
    setState(() {
      busy = value;
      progress = text;
    });
  }

  void _stop(String message) {
    _setBusy(false);
    if (mounted) setState(() => problem = message);
  }

  Future<void> _switch() async {
    setState(() {
      problem = null;
      success = null;
    });
    final hasDraft = widget.hasDraft();
    if (hasDraft && !await _confirmDraft()) return;
    if (!mounted) return;

    _setBusy(true, '正在核对后台现在的配置…');
    MvSwitchPlan plan;
    try {
      final snapshot = await _fetch();
      if (!mounted) return;
      plan = _plan(snapshot);
      setState(() => _apply(snapshot.models, snapshot.providers));
    } catch (error) {
      _stop('没有切换，什么都没改。读取后台配置失败：${_why(error)}');
      return;
    }
    if (plan.problem != null) {
      _stop(plan.problem!);
      return;
    }
    if (plan.isEmpty) {
      _stop('后台已经在用选中的模型了，不用再切换。');
      return;
    }
    final confirmed = await _confirmPlan(plan);
    if (!mounted) return;
    if (!confirmed) {
      _setBusy(false);
      return;
    }

    // 确认框可能开了很久：再读一次，后台被别人改过就重新确认，不拿旧数据盖上去。
    _setBusy(true, '正在切换…');
    try {
      final latest = _plan(await _fetch());
      if (!mounted) return;
      if (latest.signature != plan.signature) {
        _stop('没有切换，什么都没改。确认的时候后台配置被改过，请再点一次“切换”重新核对。');
        return;
      }
      plan = latest;
    } catch (error) {
      _stop('没有切换，什么都没改。读取后台配置失败：${_why(error)}');
      return;
    }
    await _run(plan);
  }

  /// 先存 MV 参数，再切出图，最后切出视频；一步没成就停。
  Future<void> _run(MvSwitchPlan plan) async {
    final steps = <(String, Future<Object?> Function())>[
      if (plan.settings != null)
        (
          '保存 MV 参数',
          () => _api.saveMelodeerMvSettings(settings: plan.settings!),
        ),
      for (final entry in plan.models.entries)
        ('切换${entry.key.label}模型', () => _api.saveAiModel(item: entry.value)),
    ];
    String? failure;
    for (var i = 0; i < steps.length; i++) {
      _setBusy(true, '第 ${i + 1} 步，共 ${steps.length} 步：${steps[i].$1}…');
      try {
        await steps[i].$2();
      } catch (error) {
        final done = steps.take(i).map((s) => s.$1).join('、');
        final rest = steps.skip(i + 1).map((s) => s.$1).join('、');
        failure = [
          '没有全部切完。',
          if (done.isNotEmpty) '已经成了：$done。',
          '没成：${steps[i].$1}（${_why(error)}）。',
          if (rest.isNotEmpty) '还没做：$rest。',
          if (error is ApiException &&
              error.code == null &&
              error.statusCode == null)
            '网络断的那一下后台也可能已经改好了，以上面显示的“现在用的”为准。',
        ].join();
        break;
      }
    }

    _Snapshot? fresh;
    try {
      fresh = await _fetch();
    } catch (_) {
      // 下面用 fresh 为空提示用户重新加载。
    }
    if (!mounted) return;
    final result =
        failure ?? '已切换。${plan.lines.take(plan.models.length).join('；')}。';
    if (fresh == null) {
      _setBusy(false);
      widget.onSwitched(null, '$result最新配置没读到，请点“重新加载”。');
      return;
    }
    setState(() {
      _apply(fresh!.models, fresh.providers);
      if (failure == null) {
        success = result;
      } else {
        problem = '$result可以直接再点“切换”重试，做过的不会重复做。';
      }
    });
    widget.onSwitched(fresh.value, result);
    _setBusy(false);
  }

  /// 失败原因换成能看懂的话。
  String _why(Object error) {
    if (error is! ApiException) return '请求失败';
    if (error.message.contains('商家不存在或未启用')) {
      return '这个渠道在后台没有或是停用的，先到“AI 模型配置”里的“模型商家”处理';
    }
    if (error.message.contains('计费项不存在或未启用')) {
      return '这个模型绑的计费项没有或是停用的，先到“积分计费”页处理';
    }
    if (error.statusCode == 401) return '登录过期了，请重新登录';
    if (error.statusCode == 403) return '这个账号没有权限';
    if (error.code == null) {
      return error.statusCode == null ? '网络不通或超时' : '服务器出错，请稍后再试';
    }
    return error.message;
  }

  Future<bool> _confirmDraft() => _dialog(
    title: '下面有没保存的改动',
    lines: const ['切换不会带上这些改动，切换后页面会刷新，它们会丢掉', '想留着，就先取消，点页面最下面的“保存”，再来切换'],
    confirmLabel: '不要这些改动，继续切换',
  );

  Future<bool> _confirmPlan(MvSwitchPlan plan) =>
      _dialog(title: '确认切换 MV 模型', lines: plan.lines, confirmLabel: '确认切换');

  Future<bool> _dialog({
    required String title,
    required List<String> lines,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      '• $line',
                      style: const TextStyle(color: inkColor, height: 1.5),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ShellCard(title: 'MV 用哪家模型', child: _content());
  }

  Widget _content() {
    final loaded = models;
    if (loaded == null) {
      if (loadError == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ErrorBanner(message: loadError!),
          const SizedBox(height: 12),
          SecondaryActionButton(
            label: '重新读取模型',
            icon: Icons.refresh,
            onPressed: loading ? null : _loadModels,
          ),
        ],
      );
    }
    final options = {
      for (final slot in MvModelSlot.values)
        slot: mvModelOptions(slot, loaded, providers),
    };
    final chosen = {
      for (final slot in MvModelSlot.values)
        slot: options[slot]!.where((o) => o.key == picked[slot]).firstOrNull,
    };
    final changed = chosen.values.any((o) => o != null && !o.inUse);
    final otherProvider = chosen.values.any(
      (o) => o != null && o.providerCode.toLowerCase() != mvPrivacyProvider,
    );
    final canEdit = widget.enabled && !busy && !loading;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 18,
            runSpacing: 18,
            children: [
              for (final slot in MvModelSlot.values)
                SizedBox(
                  width: math.min(440, constraints.maxWidth),
                  child: _dropdown(slot, options[slot]!, canEdit),
                ),
            ],
          ),
          if (otherProvider) ...[
            const SizedBox(height: 12),
            const Text(
              mvPrivacyHint,
              style: TextStyle(
                color: Color(0xFFB45309),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (loadError != null) ...[
            const SizedBox(height: 12),
            ErrorBanner(message: loadError!),
          ],
          if (problem != null) ...[
            const SizedBox(height: 12),
            ErrorBanner(message: problem!),
          ],
          if (success != null) ...[
            const SizedBox(height: 12),
            Text(
              success!,
              style: const TextStyle(
                color: Color(0xFF15803D),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PrimaryActionButton(
                label: busy ? '切换中…' : '切换',
                icon: Icons.swap_horiz,
                onPressed: canEdit && changed ? _switch : null,
              ),
              Text(
                busy
                    ? progress
                    : changed
                    ? '点“切换”后会先让你确认'
                    : '选一个不同的模型才能切换',
                style: const TextStyle(color: mutedText),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdown(
    MvModelSlot slot,
    List<MvModelOption> options,
    bool canEdit,
  ) {
    final inUse = options.where((o) => o.inUse).firstOrNull;
    return DropdownButtonFormField<String>(
      // 选中项由外面定，换了就重建，免得刷新后还显示旧的。
      key: ValueKey('mv-switch-${slot.name}-${picked[slot]}'),
      isExpanded: true,
      initialValue: picked[slot],
      decoration: InputDecoration(
        labelText: '${slot.label}模型',
        helperText: '现在用的：${inUse?.name ?? '没有，MV 不开放'}',
        helperMaxLines: 2,
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option.key,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: canEdit
          ? (value) => setState(() {
              picked[slot] = value;
              problem = null;
              success = null;
            })
          : null,
    );
  }
}
