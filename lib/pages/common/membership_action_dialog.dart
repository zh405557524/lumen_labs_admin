import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/formatters.dart';
import '../../models/admin_models.dart';

/// 会员权益调整表单的提交内容。
class MembershipAction {
  const MembershipAction(this.action, this.reason, this.endAt);

  final String action;
  final String reason;
  final DateTime? endAt;
}

class MembershipActionDialog extends StatefulWidget {
  const MembershipActionDialog({super.key, required this.member});

  final AdminMembershipRecord member;

  @override
  State<MembershipActionDialog> createState() => _MembershipActionDialogState();
}

class _MembershipActionDialogState extends State<MembershipActionDialog> {
  late String action;
  final endAtController = TextEditingController();
  final reasonController = TextEditingController();

  bool get needsEndAt =>
      const {'OPEN', 'EXTEND', 'SHORTEN', 'SET_EXPIRE_AT'}.contains(action);

  @override
  void initState() {
    super.initState();
    action = widget.member.status.toUpperCase() == 'NONE' ? 'OPEN' : 'EXTEND';
  }

  @override
  void dispose() {
    endAtController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('调整会员权益'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '目标：${widget.member.phoneMasked}（${widget.member.userId}）\n当前状态：${widget.member.status}，到期：${formatDate(widget.member.endAt)}',
              style: const TextStyle(color: mutedText),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: action,
              decoration: const InputDecoration(labelText: '动作'),
              items: const [
                DropdownMenuItem(value: 'OPEN', child: Text('开通')),
                DropdownMenuItem(value: 'EXTEND', child: Text('延长')),
                DropdownMenuItem(value: 'SHORTEN', child: Text('缩短')),
                DropdownMenuItem(value: 'PAUSE', child: Text('暂停')),
                DropdownMenuItem(value: 'RESUME', child: Text('恢复')),
                DropdownMenuItem(value: 'CANCEL', child: Text('取消')),
                DropdownMenuItem(value: 'SET_EXPIRE_AT', child: Text('设置到期时间')),
              ],
              onChanged: (value) => setState(() => action = value ?? action),
            ),
            if (needsEndAt) ...[
              const SizedBox(height: 12),
              TextField(
                controller: endAtController,
                decoration: const InputDecoration(
                  labelText: '绝对结束时间',
                  hintText: '2026-12-31T23:59:59',
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: '操作原因（必填）'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            final reason = reasonController.text.trim();
            final endAt = DateTime.tryParse(endAtController.text.trim());
            if (reason.isEmpty || (needsEndAt && endAt == null)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(needsEndAt ? '请填写有效的结束时间和原因' : '请填写原因')),
              );
              return;
            }
            Navigator.of(
              context,
            ).pop(MembershipAction(action, reason, needsEndAt ? endAt : null));
          },
          child: const Text('确认提交'),
        ),
      ],
    );
  }
}
