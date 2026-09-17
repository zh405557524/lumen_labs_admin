import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class PointsPage extends StatefulWidget {
  const PointsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<PointsPage> createState() => _PointsPageState();
}

class _PointsPageState extends State<PointsPage>
    with SingleTickerProviderStateMixin {
  late final TabController tabController;
  final userController = TextEditingController();
  final phoneController = TextEditingController();
  PageResult<AdminPointAccountRecord>? accounts;
  List<BackendPointLedgerItem> ledgers = [];
  String? status;
  String? error;
  int page = 1;
  bool loading = true;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 2, vsync: this);
    _loadAccounts();
    _loadLedgers();
  }

  @override
  void dispose() {
    tabController.dispose();
    userController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final result = await widget.repository.api.pointAccounts(
        page: page,
        pageSize: 20,
        userId: userController.text.trim(),
        phone: phoneController.text.trim(),
        status: status,
      );
      if (mounted) setState(() => accounts = result);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadLedgers() async {
    try {
      final result = await widget.repository.api.pointLedgers(
        userId: userController.text.trim(),
        phone: phoneController.text.trim(),
      );
      if (mounted) setState(() => ledgers = result.items);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    }
  }

  Future<void> _queryAll() async {
    await Future.wait([_loadAccounts(targetPage: 1), _loadLedgers()]);
  }

  Future<void> _changeStatus(AdminPointAccountRecord account) async {
    final frozen = account.status.toUpperCase() == 'FROZEN';
    final reason = await askReason(
      context,
      title: frozen ? '恢复积分账户' : '冻结积分账户',
      message: frozen
          ? '恢复后允许新的消费、扣减和冻结。目标：${account.phoneMasked}'
          : '冻结只阻止新的消费、直接扣减和新冻结；已有冻结仍可结算、释放和退款。目标：${account.phoneMasked}',
      confirmLabel: frozen ? '确认恢复' : '确认冻结',
      danger: !frozen,
    );
    if (reason == null || submitting) return;
    final targetStatus = frozen ? 'ACTIVE' : 'FROZEN';
    final signature = 'point-status:${account.userId}:$targetStatus:$reason';
    final key = widget.repository.idempotencyKeyFor(signature);
    await _submit(() async {
      await widget.repository.api.changePointAccountStatus(
        userId: account.userId,
        status: targetStatus,
        reason: reason,
        idempotencyKey: key,
      );
      await _loadAccounts();
      widget.repository.completeIdempotency(signature);
    }, frozen ? '积分账户已恢复' : '积分账户已冻结');
  }

  Future<void> _adjust(AdminPointAccountRecord account) async {
    final request = await showDialog<_PointAdjustment>(
      context: context,
      builder: (_) => _PointAdjustmentDialog(account: account),
    );
    if (request == null || submitting) return;
    final signature =
        'point-adjust:${account.userId}:${request.mode}:'
        '${request.amount}:${request.reason}';
    final key = widget.repository.idempotencyKeyFor(signature);
    await _submit(() async {
      await widget.repository.api.adjustPoints(
        userId: account.userId,
        mode: request.mode,
        amount: request.amount,
        reason: request.reason,
        idempotencyKey: key,
      );
      await Future.wait([_loadAccounts(), _loadLedgers()]);
      widget.repository.completeIdempotency(signature);
    }, '积分已调整');
  }

  Future<void> _submit(Future<void> Function() action, String success) async {
    setState(() => submitting = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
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
    return Column(
      children: [
        Material(
          color: Colors.white,
          child: TabBar(
            controller: tabController,
            tabs: const [
              Tab(text: '积分账户'),
              Tab(text: '积分流水'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [_accountsTab(), _ledgersTab()],
          ),
        ),
      ],
    );
  }

  Widget _filters() {
    return FilterCard(
      title: '筛选',
      children: [
        FilterTextField(controller: userController, hint: '用户 ID'),
        FilterTextField(controller: phoneController, hint: '手机号'),
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<String?>(
            initialValue: status,
            decoration: const InputDecoration(hintText: '全部状态'),
            items: const [
              DropdownMenuItem(value: null, child: Text('全部状态')),
              DropdownMenuItem(value: 'ACTIVE', child: Text('正常')),
              DropdownMenuItem(value: 'FROZEN', child: Text('冻结')),
            ],
            onChanged: (value) => setState(() => status = value),
          ),
        ),
        FilledButton.icon(
          onPressed: loading ? null : _queryAll,
          icon: const Icon(Icons.search),
          label: const Text('查询'),
        ),
      ],
    );
  }

  Widget _accountsTab() {
    return PageBody(
      children: [
        _filters(),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '积分账户（${accounts?.total ?? 0}）',
          trailing: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          child: (accounts?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '暂无积分账户')
              : Column(
                  children: [
                    AdminDataTable(
                      columns: const [
                        '用户',
                        '状态',
                        '可用积分',
                        '冻结积分',
                        '永久积分',
                        '会员积分',
                        '操作',
                      ],
                      rows: [
                        for (final account
                            in accounts?.items ??
                                const <AdminPointAccountRecord>[])
                          DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  '${account.phoneMasked}\n${account.userId}',
                                ),
                              ),
                              DataCell(StatusTag(account.status)),
                              DataCell(Text('${account.availablePoints}')),
                              DataCell(Text('${account.frozenPoints}')),
                              DataCell(
                                Text('${account.permanentAvailablePoints}'),
                              ),
                              DataCell(
                                Text('${account.memberAvailablePoints}'),
                              ),
                              actionCell([
                                textAction(
                                  '调整',
                                  submitting ? () {} : () => _adjust(account),
                                ),
                                textAction(
                                  account.status == 'FROZEN' ? '恢复' : '冻结',
                                  submitting
                                      ? () {}
                                      : () => _changeStatus(account),
                                  danger: account.status != 'FROZEN',
                                ),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    _PointPager(
                      page: page,
                      hasMore: accounts?.hasMore == true,
                      busy: loading,
                      onPage: (value) => _loadAccounts(targetPage: value),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _ledgersTab() {
    return PageBody(
      children: [
        _filters(),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '积分流水',
          child: ledgers.isEmpty
              ? const EmptyState(label: '暂无积分流水')
              : AdminDataTable(
                  columns: const [
                    '流水号',
                    '用户',
                    '操作',
                    '方向',
                    '数量',
                    '调整后余额',
                    '原因',
                    '时间',
                  ],
                  rows: [
                    for (final item in ledgers)
                      DataRow(
                        cells: [
                          DataCell(Text(item.id)),
                          DataCell(
                            Text('${item.phone ?? '-'}\n${item.userId}'),
                          ),
                          DataCell(Text(item.operation)),
                          DataCell(StatusTag(item.direction)),
                          DataCell(Text('${item.amount}')),
                          DataCell(Text('${item.balanceAfter}')),
                          DataCell(Text(item.reason ?? '-')),
                          DataCell(Text(item.createdAt ?? '-')),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _PointAdjustment {
  const _PointAdjustment(this.mode, this.amount, this.reason);

  final String mode;
  final int? amount;
  final String reason;
}

class _PointAdjustmentDialog extends StatefulWidget {
  const _PointAdjustmentDialog({required this.account});

  final AdminPointAccountRecord account;

  @override
  State<_PointAdjustmentDialog> createState() => _PointAdjustmentDialogState();
}

class _PointAdjustmentDialogState extends State<_PointAdjustmentDialog> {
  String mode = 'INCREASE';
  final amountController = TextEditingController();
  final reasonController = TextEditingController();

  @override
  void dispose() {
    amountController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('调整积分'),
      content: SizedBox(
        width: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '目标：${widget.account.phoneMasked}（${widget.account.userId}）\n当前可用：${widget.account.availablePoints}，状态：${widget.account.status}',
              style: const TextStyle(color: mutedText),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: mode,
              decoration: const InputDecoration(labelText: '调整方式'),
              items: const [
                DropdownMenuItem(value: 'INCREASE', child: Text('增加')),
                DropdownMenuItem(value: 'DECREASE', child: Text('扣减')),
                DropdownMenuItem(value: 'SET', child: Text('设为指定值')),
                DropdownMenuItem(value: 'CLEAR', child: Text('清零')),
              ],
              onChanged: (value) => setState(() => mode = value ?? mode),
            ),
            if (mode != 'CLEAR') ...[
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '积分数量'),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: '调整原因（必填）'),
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
            final amount = int.tryParse(amountController.text.trim());
            final reason = reasonController.text.trim();
            if (reason.isEmpty || (mode != 'CLEAR' && (amount ?? -1) < 0)) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('请填写有效数量和调整原因')));
              return;
            }
            Navigator.of(context).pop(
              _PointAdjustment(mode, mode == 'CLEAR' ? null : amount, reason),
            );
          },
          child: const Text('确认调整'),
        ),
      ],
    );
  }
}

class _PointPager extends StatelessWidget {
  const _PointPager({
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
