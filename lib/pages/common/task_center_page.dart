import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

/// 后台任务中心配置页，管理签到奖励和邀请任务展示规则。
class TaskCenterPage extends StatefulWidget {
  const TaskCenterPage({super.key, required this.repository});

  /// 后台数据仓库，负责读取与保存任务中心规则。
  final AdminRepository repository;

  @override
  State<TaskCenterPage> createState() => _TaskCenterPageState();
}

/// 任务中心配置页表单状态。
class _TaskCenterPageState extends State<TaskCenterPage> {
  /// 规则加载中的页面状态。
  bool loading = true;

  /// 保存按钮提交中的状态。
  bool saving = false;

  /// 规则加载失败时展示的错误文案。
  String? error;

  /// 任务中心启用开关。
  bool enabled = true;

  /// 7 天签到奖励输入框控制器，顺序对应第 1 至第 7 天。
  final rewardControllers = [
    for (var index = 0; index < 7; index += 1) TextEditingController(),
  ];

  /// 邀请任务标题输入框。
  final inviteTaskTitle = TextEditingController();

  /// 邀请任务说明输入框。
  final inviteTaskDescription = TextEditingController();

  /// 邀请任务目标人数输入框。
  final inviteTaskTarget = TextEditingController();

  /// 邀请任务奖励展示文案输入框。
  final inviteTaskRewardText = TextEditingController();

  /// 邀请任务按钮文案输入框。
  final inviteTaskActionText = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  @override
  void dispose() {
    for (final controller in rewardControllers) {
      controller.dispose();
    }
    inviteTaskTitle.dispose();
    inviteTaskDescription.dispose();
    inviteTaskTarget.dispose();
    inviteTaskRewardText.dispose();
    inviteTaskActionText.dispose();
    super.dispose();
  }

  /// 加载任务中心规则并回填表单。
  Future<void> _loadRules() async {
    setState(() {
      loading = true;
      error = null;
    });
    String? nextError;
    try {
      _fillRules(await widget.repository.loadTaskCenterRules());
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

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '任务中心配置',
          trailing: SecondaryActionButton(
            label: '重新加载',
            icon: Icons.refresh,
            onPressed: loading || saving ? null : _loadRules,
          ),
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '启用任务中心',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: const Text(
                        '关闭后 App 仍可展示兜底状态，但用户不能签到领取积分。',
                        style: TextStyle(
                          color: mutedText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      value: enabled,
                      onChanged: saving
                          ? null
                          : (value) => setState(() => enabled = value),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '连续签到奖励',
                      style: TextStyle(
                        color: inkColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        for (
                          var index = 0;
                          index < rewardControllers.length;
                          index += 1
                        )
                          LabeledFilterTextField(
                            controller: rewardControllers[index],
                            label: '第 ${index + 1} 天',
                            width: 120,
                            keyboardType: TextInputType.number,
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      '邀请任务展示',
                      style: TextStyle(
                        color: inkColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        LabeledFilterTextField(
                          controller: inviteTaskTitle,
                          label: '任务标题',
                          width: 280,
                        ),
                        LabeledFilterTextField(
                          controller: inviteTaskTarget,
                          label: '目标人数',
                          width: 160,
                          keyboardType: TextInputType.number,
                        ),
                        LabeledFilterTextField(
                          controller: inviteTaskRewardText,
                          label: '奖励展示文案',
                          width: 220,
                        ),
                        LabeledFilterTextField(
                          controller: inviteTaskActionText,
                          label: '按钮文案',
                          width: 180,
                        ),
                        LabeledFilterTextField(
                          controller: inviteTaskDescription,
                          label: '任务说明',
                          width: 520,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '说明：第一版每日任务只展示邀请好友；广告、视频、插屏任务不出现在 App，也不接广告 SDK。',
                      style: TextStyle(
                        color: mutedText,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PrimaryActionButton(
                        label: saving ? '保存中' : '保存配置',
                        icon: Icons.save_outlined,
                        onPressed: saving ? null : _saveRules,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  /// 将后端返回或保存后的任务中心规则写入页面表单。
  void _fillRules(TaskCenterRulesConfig rules) {
    enabled = rules.enabled;
    for (var index = 0; index < rewardControllers.length; index += 1) {
      rewardControllers[index].text = '${rules.checkInRewards[index]}';
    }
    inviteTaskTitle.text = rules.inviteTaskTitle;
    inviteTaskDescription.text = rules.inviteTaskDescription;
    inviteTaskTarget.text = '${rules.inviteTaskTarget}';
    inviteTaskRewardText.text = rules.inviteTaskRewardText;
    inviteTaskActionText.text = rules.inviteTaskActionText;
  }

  /// 校验并保存任务中心规则，成功后使用后端归一化结果回填表单。
  Future<void> _saveRules() async {
    final rewards = rewardControllers
        .map((controller) => int.tryParse(controller.text.trim()) ?? 0)
        .toList();
    if (rewards.length != 7 || rewards.any((value) => value <= 0)) {
      _showMessage('请填写 7 个大于 0 的签到奖励');
      return;
    }
    final target = int.tryParse(inviteTaskTarget.text.trim()) ?? 0;
    if (target <= 0) {
      _showMessage('目标人数必须大于 0');
      return;
    }
    setState(() => saving = true);
    try {
      final saved = await widget.repository.saveTaskCenterRules(
        TaskCenterRulesConfig(
          enabled: enabled,
          checkInRewards: rewards,
          inviteTaskTitle: inviteTaskTitle.text.trim(),
          inviteTaskDescription: inviteTaskDescription.text.trim(),
          inviteTaskTarget: target,
          inviteTaskRewardText: inviteTaskRewardText.text.trim(),
          inviteTaskActionText: inviteTaskActionText.text.trim(),
        ),
      );
      _fillRules(saved);
      _showMessage('任务中心配置已保存');
    } catch (exception) {
      _showMessage(readableError(exception));
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  /// 显示配置页操作结果提示。
  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
