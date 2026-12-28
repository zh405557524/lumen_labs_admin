import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../models/admin_models.dart';
import '../../../models/melodeer_mv_switch.dart';

enum MvDefaultResult {
  /// 已经切好。
  saved,

  /// 什么都没写：用户取消，或条件不够。
  untouched,

  /// 写到一半停了，用户没再重试。
  stopped,
}

/// 小鹿写歌：把一个模型存成 MV 出图、出视频的默认。
///
/// 先补 MV 参数，再切默认模型。每次都先读后台最新数据再算要做什么，重试不会重复新建。
class MvDefaultModelFlow {
  MvDefaultModelFlow({
    required this.context,
    required this.api,
    required this.slot,
    required this.target,
    required this.fromList,
    required this.onProgress,
  });

  final BuildContext context;
  final ApiClient api;
  final MvModelSlot slot;

  /// 弹窗里填好的内容；[fromList] 时只用它的编号，其余以后台最新为准。
  final AiModelConfig target;
  final bool fromList;

  /// 正在做什么；做完为空。
  final ValueChanged<String?> onProgress;

  /// 页面关掉或换了 App 就不再往下写。
  bool get _alive => context.mounted && api.appCode == 'melodeer';

  Future<MvDefaultResult> run() async {
    var retry = false;
    while (true) {
      final attempt = await _attempt(retry);
      if (!_alive) return MvDefaultResult.stopped;
      onProgress(null);
      if (attempt.failure == null) return attempt.result;
      final again = await _dialog(
        title: '没有全部切完',
        lines: attempt.failure!,
        cancelLabel: '关闭',
        confirmLabel: '重试',
      );
      if (!again || !_alive) return MvDefaultResult.stopped;
      retry = true;
    }
  }

  Future<({MvDefaultResult result, List<String>? failure})> _attempt(
    bool retry,
  ) async {
    const untouched = (result: MvDefaultResult.untouched, failure: null);
    const saved = (result: MvDefaultResult.saved, failure: null);

    Future<({MvDefaultResult result, List<String>? failure})> stop(
      String message,
    ) async {
      // 重试时前面可能已经写过，交给失败框继续问。
      if (retry) {
        return (result: MvDefaultResult.stopped, failure: ['这次什么都没改。$message']);
      }
      if (_alive) {
        onProgress(null);
        await _dialog(title: '没有切换', lines: [message], confirmLabel: '知道了');
      }
      return untouched;
    }

    onProgress('正在核对后台现在的配置…');
    MvDefaultPlan plan;
    try {
      final step = await _load(retry);
      if (!_alive) return untouched;
      if (step.done) return saved;
      if (step.problem != null) return stop(step.problem!);
      plan = step.plan!;
    } catch (error) {
      return stop('读取后台配置失败：${_why(error)}');
    }

    // 现在用的就是它、MV 参数也不用动：照常保存，不用确认切换。
    final plainSave =
        !fromList &&
        plan.sameModel &&
        (plan.problem != null || plan.settings == null);
    if (!plainSave) {
      if (plan.problem != null) return stop(plan.problem!);
      onProgress(null);
      final confirmed = await _dialog(
        title: '设为默认${slot.label}模型',
        lines: plan.lines,
        cancelLabel: '取消',
        confirmLabel: '确认切换',
      );
      if (!confirmed || !_alive) {
        return retry
            ? (result: MvDefaultResult.stopped, failure: null)
            : untouched;
      }
      // 确认框可能开了很久：再读一次，后台被别人改过就不拿旧数据盖上去。
      onProgress('正在切换…');
      try {
        final latest = await _load(retry);
        if (!_alive) return untouched;
        if (latest.plan?.signature != plan.signature) {
          return stop('确认的时候后台配置被改过，请重新核对后再切换。');
        }
      } catch (error) {
        return stop('读取后台配置失败：${_why(error)}');
      }
    }

    final settings = plainSave ? null : plan.settings;
    final steps = <(String, Future<Object?> Function())>[
      if (settings != null)
        ('保存 MV 参数', () => api.saveMelodeerMvSettings(settings: settings)),
      (
        plan.sameModel ? '保存${slot.label}模型' : '切换${slot.label}模型',
        () => api.saveAiModel(item: plan.model),
      ),
    ];
    for (var i = 0; i < steps.length; i++) {
      if (!_alive) return untouched;
      onProgress('第 ${i + 1} 步，共 ${steps.length} 步：${steps[i].$1}…');
      try {
        await steps[i].$2();
      } catch (error) {
        final done = steps.take(i).map((s) => s.$1).join('、');
        final rest = steps.skip(i + 1).map((s) => s.$1).join('、');
        return (
          result: MvDefaultResult.stopped,
          failure: [
            if (done.isNotEmpty) '已经成了：$done',
            '没成：${steps[i].$1}（${_why(error)}）',
            if (rest.isNotEmpty) '还没做：$rest',
            if (_networkLost(error)) '网络断的那一下，后台也可能已经改好了，重试会先核对',
            '可以直接重试，做过的不会重复做',
          ],
        );
      }
    }
    return saved;
  }

  Future<({bool done, String? problem, MvDefaultPlan? plan})> _load(
    bool retry,
  ) async {
    final value = await api.melodeerMvSettings();
    final models = await api.aiModels();
    final providers = await api.aiModelProviders();

    final byId = models
        .where((m) => target.id.isNotEmpty && m.id == target.id)
        .firstOrNull;
    if (target.id.isNotEmpty && byId == null) {
      return (done: false, problem: '这个模型后台已经没有了，请刷新页面。', plan: null);
    }
    var model = fromList ? byId! : target;
    if (model.id.isEmpty) {
      final same = models
          .where(
            (m) =>
                MvModelSlot.of(m.sceneCode, m.capabilityType) == slot &&
                mvSwitchKey(m.providerCode, m.modelCode) ==
                    mvSwitchKey(model.providerCode, model.modelCode),
          )
          .firstOrNull;
      if (same != null) {
        if (!retry) {
          return (
            done: false,
            problem: '这个模型后台已经有了，不用再新增。刷新页面，在列表里点它的“设为默认”。',
            plan: null,
          );
        }
        // 上一次其实已经建好，接着用那一条。
        model = model.copyWith(id: same.id);
      }
    }
    final plan = buildMvDefaultPlan(
      slot: slot,
      target: model,
      value: value,
      models: models,
      providers: providers,
    );
    final stored = models.where((m) => m.id == plan.model.id).firstOrNull;
    final done =
        (retry || fromList) &&
        plan.sameModel &&
        plan.problem == null &&
        plan.settings == null &&
        stored != null &&
        jsonEncode(stored.toPayload()) == jsonEncode(plan.model.toPayload());
    return (done: done, problem: null, plan: plan);
  }

  bool _networkLost(Object error) =>
      error is ApiException && error.code == null && error.statusCode == null;

  /// 失败原因换成能看懂的话。
  String _why(Object error) {
    if (error is! ApiException) return '请求失败';
    if (error.message.contains('商家不存在或未启用')) {
      return '这个商家在后台没有或是停用的，先到“模型商家”处理';
    }
    if (error.message.contains('计费项不存在或未启用')) {
      return '这个模型绑的计费项没有或是停用的，先到“计费项与绑定”处理';
    }
    if (error.statusCode == 401) return '登录过期了，请重新登录';
    if (error.statusCode == 403) return '这个账号没有权限';
    if (error.code == null) {
      return error.statusCode == null ? '网络不通或超时' : '服务器出错，请稍后再试';
    }
    return error.message;
  }

  Future<bool> _dialog({
    required String title,
    required List<String> lines,
    String? cancelLabel,
    required String confirmLabel,
  }) => showLinesDialog(
    context,
    title: title,
    lines: lines,
    cancelLabel: cancelLabel,
    confirmLabel: confirmLabel,
  );
}

/// 逐条列出说明的确认框；没有 [cancelLabel] 就只有一个按钮。
Future<bool> showLinesDialog(
  BuildContext context, {
  required String title,
  required List<String> lines,
  String? cancelLabel,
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
        if (cancelLabel != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelLabel),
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
