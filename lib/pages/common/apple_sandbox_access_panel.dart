import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

/// 全用户沙盒开关独立于审核账号登录状态，保存后以服务端实际生效状态为准。
class AppleSandboxAccessPanel extends StatefulWidget {
  const AppleSandboxAccessPanel({
    super.key,
    required this.repository,
    required this.sandboxMasterEnabled,
  });

  final AdminRepository repository;
  final bool? sandboxMasterEnabled;

  @override
  State<AppleSandboxAccessPanel> createState() =>
      _AppleSandboxAccessPanelState();
}

class _AppleSandboxAccessPanelState extends State<AppleSandboxAccessPanel> {
  AdminReviewSandboxAccess? access;
  String? error;
  bool loading = true;
  bool submitting = false;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AppleSandboxAccessPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sandboxMasterEnabled != widget.sandboxMasterEnabled ||
        oldWidget.repository != widget.repository) {
      _load();
    }
  }

  Future<void> _load() async {
    final requestRevision = ++revision;
    final appCode = widget.repository.selectedAppCode;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.repository.reviewSandboxAllUsers();
      if (!mounted ||
          requestRevision != revision ||
          appCode != widget.repository.selectedAppCode) {
        return;
      }
      setState(() => access = result);
    } catch (value) {
      if (mounted &&
          requestRevision == revision &&
          appCode == widget.repository.selectedAppCode) {
        setState(() => error = readableError(value));
      }
    } finally {
      if (mounted && requestRevision == revision) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _change(bool enabled) async {
    final current = access;
    if (current == null ||
        submitting ||
        loading ||
        !current.supported ||
        !widget.repository.isSuperAdmin) {
      return;
    }
    final appCode = widget.repository.selectedAppCode;
    setState(() => submitting = true);
    try {
      final reason = await askReason(
        context,
        title: enabled ? '允许所有用户使用沙盒支付' : '关闭全用户沙盒支付',
        message: enabled
            ? '开启后，所有用户的苹果沙盒交易通过验单即可获得会员权益。沙盒不会产生实际扣款，且仍需开启沙盒总开关。'
            : '关闭后，正式环境仅允许有效审核账号使用沙盒支付。',
        confirmLabel: enabled ? '确认开启' : '确认关闭',
      );
      if (reason == null ||
          !mounted ||
          appCode != widget.repository.selectedAppCode) {
        return;
      }
      final result = await widget.repository.changeReviewSandboxAllUsers(
        enabled: enabled,
        reason: reason,
      );
      if (!mounted || appCode != widget.repository.selectedAppCode) return;
      ++revision;
      setState(() {
        access = result;
        loading = false;
        error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.enabled && !result.sandboxPayAllowed
                ? '开关已保存，沙盒总开关关闭，暂未生效'
                : '全用户沙盒支付配置已更新',
          ),
        ),
      );
    } catch (value) {
      if (mounted && appCode == widget.repository.selectedAppCode) {
        setState(() => error = readableError(value));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = access;
    return ShellCard(
      title: 'Apple 沙盒支付范围',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null) ...[
            ErrorBanner(message: error!),
            TextButton(
              onPressed: loading || submitting ? null : _load,
              child: const Text('重新加载沙盒开关'),
            ),
          ],
          if (loading) const LinearProgressIndicator(),
          if (current != null) ...[
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('允许所有用户使用沙盒支付'),
              value: current.enabled,
              onChanged:
                  loading ||
                      submitting ||
                      error != null ||
                      !current.supported ||
                      !widget.repository.isSuperAdmin
                  ? null
                  : _change,
              subtitle: Text(
                !current.supported
                    ? '服务器未启用当前 App 的沙盒支付能力'
                    : current.sandboxPayAllowed
                    ? '已生效：所有用户可使用经苹果验真的沙盒交易开通会员'
                    : current.enabled
                    ? '已保存：请开启沙盒总开关后生效'
                    : '已关闭：正式环境仅允许有效审核账号使用沙盒支付',
              ),
            ),
            const Text('此开关仅调整账号范围；沙盒总开关、苹果验单和订单绑定校验仍然生效。'),
            if (!widget.repository.isSuperAdmin) const Text('仅超级管理员可修改此配置。'),
            if (submitting) const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}
