import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class MembersPage extends StatefulWidget {
  const MembersPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<MembersPage> {
  final keywordController = TextEditingController();
  PageResult<AdminMembershipRecord>? result;
  String? status;
  String? error;
  int page = 1;
  bool loading = true;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    keywordController.dispose();
    super.dispose();
  }

  Future<void> _load({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final loaded = await widget.repository.api.memberships(
        page: page,
        pageSize: 20,
        keyword: keywordController.text.trim(),
        status: status,
      );
      if (mounted) setState(() => result = loaded);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _adjust(AdminMembershipRecord member) async {
    final request = await showDialog<_MembershipAction>(
      context: context,
      builder: (_) => _MembershipActionDialog(member: member),
    );
    if (request == null || submitting) return;
    final signature =
        'membership:${member.userId}:${request.action}:'
        '${request.endAt?.toIso8601String() ?? ''}:${request.reason}';
    final key = widget.repository.idempotencyKeyFor(signature);
    setState(() => submitting = true);
    try {
      await widget.repository.api.adjustMembership(
        userId: member.userId,
        action: request.action,
        reason: request.reason,
        endAt: request.endAt,
        idempotencyKey: key,
      );
      await _load();
      widget.repository.completeIdempotency(signature);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('会员权益已更新')));
    } catch (value) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(value))));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        FilterCard(
          title: '筛选会员',
          children: [
            FilterTextField(controller: keywordController, hint: '用户 ID / 手机号'),
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<String?>(
                initialValue: status,
                decoration: const InputDecoration(hintText: '全部状态'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('全部状态')),
                  DropdownMenuItem(value: 'ACTIVE', child: Text('生效中')),
                  DropdownMenuItem(value: 'PAUSED', child: Text('已暂停')),
                  DropdownMenuItem(value: 'CANCELLED', child: Text('已取消')),
                  DropdownMenuItem(value: 'EXPIRED', child: Text('已过期')),
                ],
                onChanged: (value) => setState(() => status = value),
              ),
            ),
            FilledButton.icon(
              onPressed: loading ? null : () => _load(targetPage: 1),
              icon: const Icon(Icons.search),
              label: const Text('查询'),
            ),
          ],
        ),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '会员权益（${result?.total ?? 0}）',
          trailing: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          child: (result?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '暂无会员数据')
              : Column(
                  children: [
                    AdminDataTable(
                      columns: const [
                        '用户',
                        '权益',
                        '状态',
                        '开始时间',
                        '结束时间',
                        '来源订单',
                        '操作',
                      ],
                      rows: [
                        for (final member
                            in result?.items ?? const <AdminMembershipRecord>[])
                          DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  '${member.nickname}\n${member.phoneMasked}',
                                ),
                              ),
                              DataCell(Text(member.entitlementCode)),
                              DataCell(StatusTag(member.status)),
                              DataCell(Text(formatDate(member.startAt))),
                              DataCell(Text(formatDate(member.endAt))),
                              DataCell(Text(member.sourceOrderNo ?? '-')),
                              actionCell([
                                textAction(
                                  '调整',
                                  submitting ? () {} : () => _adjust(member),
                                ),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    _MembershipPager(
                      page: page,
                      hasMore: result?.hasMore == true,
                      busy: loading,
                      onPage: (value) => _load(targetPage: value),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _MembershipAction {
  const _MembershipAction(this.action, this.reason, this.endAt);

  final String action;
  final String reason;
  final DateTime? endAt;
}

class _MembershipActionDialog extends StatefulWidget {
  const _MembershipActionDialog({required this.member});

  final AdminMembershipRecord member;

  @override
  State<_MembershipActionDialog> createState() =>
      _MembershipActionDialogState();
}

class _MembershipActionDialogState extends State<_MembershipActionDialog> {
  String action = 'EXTEND';
  final endAtController = TextEditingController();
  final reasonController = TextEditingController();

  bool get needsEndAt =>
      const {'OPEN', 'EXTEND', 'SHORTEN', 'SET_EXPIRE_AT'}.contains(action);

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
                  hintText: '2026-12-31T23:59:59+08:00',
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
            ).pop(_MembershipAction(action, reason, needsEndAt ? endAt : null));
          },
          child: const Text('确认提交'),
        ),
      ],
    );
  }
}

class _MembershipPager extends StatelessWidget {
  const _MembershipPager({
    required this.page,
    required this.hasMore,
    required this.busy,
    required this.onPage,
  });

  final int page;
  final bool hasMore;
  final bool busy;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: busy || page <= 1 ? null : () => onPage(page - 1),
            child: const Text('上一页'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text('第 $page 页'),
          ),
          OutlinedButton(
            onPressed: busy || !hasMore ? null : () => onPage(page + 1),
            child: const Text('下一页'),
          ),
        ],
      ),
    );
  }
}
