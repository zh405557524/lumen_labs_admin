import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class PointsPage extends StatefulWidget {
  const PointsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<PointsPage> createState() => _PointsPageState();
}

class _PointsPageState extends State<PointsPage> {
  int tab = 0;
  final phone = TextEditingController();
  final userId = TextEditingController();
  final minPoints = TextEditingController();
  final maxPoints = TextEditingController();
  final ledgerReason = TextEditingController();
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    phone.dispose();
    userId.dispose();
    minPoints.dispose();
    maxPoints.dispose();
    ledgerReason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    await widget.repository.loadUsers();
    if (!mounted) {
      return;
    }
    setState(() => loading = false);
  }

  List<PointAccount> get accounts {
    return widget.repository.pointAccounts.where((account) {
      final min = int.tryParse(minPoints.text.trim());
      final max = int.tryParse(maxPoints.text.trim());
      return (phone.text.trim().isEmpty ||
              account.phone.contains(phone.text.trim())) &&
          (userId.text.trim().isEmpty ||
              account.userId.contains(userId.text.trim())) &&
          (min == null || account.points >= min) &&
          (max == null || account.points <= max);
    }).toList();
  }

  List<PointLedger> get ledgers {
    return widget.repository.pointLedgers.where((ledger) {
      return (phone.text.trim().isEmpty ||
              ledger.phone.contains(phone.text.trim())) &&
          (userId.text.trim().isEmpty ||
              ledger.userId.contains(userId.text.trim())) &&
          (ledgerReason.text.trim().isEmpty ||
              ledger.reason.contains(ledgerReason.text.trim()));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        SegmentedTabs(
          tabs: const ['积分账户', '积分流水'],
          selected: tab,
          onChanged: (value) => setState(() => tab = value),
        ),
        if (tab == 0) _accountView() else _ledgerView(),
      ],
    );
  }

  Widget _accountView() {
    return Column(
      children: [
        FilterCard(
          title: '积分筛选',
          children: [
            FilterTextField(controller: phone, hint: '手机号'),
            FilterTextField(controller: userId, hint: '用户ID'),
            FilterTextField(
              controller: minPoints,
              hint: '最小积分',
              keyboardType: TextInputType.number,
            ),
            FilterTextField(
              controller: maxPoints,
              hint: '最大积分',
              keyboardType: TextInputType.number,
            ),
            PrimaryActionButton(
              label: '搜索',
              icon: Icons.search,
              onPressed: () => setState(() {}),
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                phone.clear();
                userId.clear();
                minPoints.clear();
                maxPoints.clear();
                setState(() {});
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '积分账户列表',
          child: _dataState(
            emptyLabel: '暂无真实积分账户数据',
            child: AdminDataTable(
              minWidth: 980,
              columns: const [
                '用户ID',
                '手机号',
                '昵称',
                '当前积分',
                '积分状态',
                '最近变动时间',
                '操作',
              ],
              rows: [
                for (final account in accounts)
                  DataRow(
                    cells: [
                      DataCell(Text(account.userId)),
                      DataCell(Text(maskPhone(account.phone))),
                      DataCell(Text(account.nickname)),
                      DataCell(
                        Text(
                          '${account.points}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      DataCell(StatusTag(pointStatusLabel(account.status))),
                      DataCell(Text(formatDate(account.lastChangedAt))),
                      actionCell([
                        textAction('查看流水', () {
                          setState(() {
                            tab = 1;
                            userId.text = account.userId;
                          });
                          _loadLedgers(userId: account.userId);
                        }),
                        textAction('调整积分', () => _showAdjustDialog(account)),
                        textAction(
                          account.status == PointAccountStatus.frozen
                              ? '解冻'
                              : '冻结',
                          () => _toggleFreeze(account),
                        ),
                      ]),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _ledgerView() {
    return Column(
      children: [
        FilterCard(
          title: '流水筛选',
          children: [
            FilterTextField(controller: phone, hint: '手机号'),
            FilterTextField(controller: userId, hint: '用户ID'),
            FilterTextField(controller: ledgerReason, hint: '变动原因'),
            PrimaryActionButton(
              label: '搜索',
              icon: Icons.search,
              onPressed: () => _loadLedgers(
                userId: userId.text.trim(),
                phone: phone.text.trim(),
              ),
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                phone.clear();
                userId.clear();
                ledgerReason.clear();
                _loadLedgers();
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '积分流水记录',
          child: _dataState(
            emptyLabel: '暂无真实积分流水数据',
            child: AdminDataTable(
              minWidth: 1040,
              columns: const [
                '流水ID',
                '用户ID',
                '手机号',
                '变动类型',
                '变动金额',
                '变动原因',
                '变动后余额',
                '变动时间',
              ],
              rows: [
                for (final ledger in ledgers)
                  DataRow(
                    cells: [
                      DataCell(Text(ledger.id)),
                      DataCell(Text(ledger.userId)),
                      DataCell(Text(maskPhone(ledger.phone))),
                      DataCell(StatusTag(ledger.type)),
                      DataCell(
                        Text(
                          ledger.amount > 0
                              ? '+${ledger.amount}'
                              : '${ledger.amount}',
                          style: TextStyle(
                            color: ledger.amount >= 0
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFE11D48),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      DataCell(Text(ledger.reason)),
                      DataCell(Text('${ledger.balanceAfter}')),
                      DataCell(Text(formatDate(ledger.changedAt))),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dataState({required String emptyLabel, required Widget child}) {
    if (loading || widget.repository.userDataLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.repository.userDataError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorBanner(message: widget.repository.userDataError!),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryActionButton(label: '重新加载', onPressed: _load),
          ),
        ],
      );
    }
    if ((tab == 0 && accounts.isEmpty) || (tab == 1 && ledgers.isEmpty)) {
      return EmptyState(label: emptyLabel);
    }
    return child;
  }

  Future<void> _toggleFreeze(PointAccount account) async {
    final frozen = account.status != PointAccountStatus.frozen;
    final reason = await askReason(
      context,
      title: frozen ? '冻结积分账户' : '解冻积分账户',
      message: frozen ? '冻结后用户积分不可继续消费，但历史积分流水保留。' : '解冻后用户积分可继续消费。',
      confirmLabel: frozen ? '确认冻结' : '确认解冻',
      danger: frozen,
    );
    if (reason == null) {
      return;
    }
    widget.repository.setPointFrozen(account, frozen, reason);
    setState(() {});
  }

  Future<void> _loadLedgers({String? userId, String? phone}) async {
    setState(() => loading = true);
    await widget.repository.loadPointLedgers(
      userId: userId?.isEmpty == true ? null : userId,
      phone: phone?.isEmpty == true ? null : phone,
    );
    if (!mounted) {
      return;
    }
    setState(() => loading = false);
  }

  Future<void> _showAdjustDialog(PointAccount account) async {
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    var mode = '增加积分';
    var amount = 0;
    var after = account.points;
    void recompute() {
      amount = int.tryParse(amountController.text.trim()) ?? 0;
      after = switch (mode) {
        '增加积分' => account.points + amount,
        '扣减积分' => account.points - amount,
        '设置为指定积分' => amount,
        '清零积分' => 0,
        _ => account.points,
      };
      if (after < 0) {
        after = 0;
      }
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('调整积分'),
              content: SizedBox(
                width: 560,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '用户ID：${account.userId}\n手机号：${maskPhone(account.phone)}\n当前积分：${account.points}\n积分状态：${pointStatusLabel(account.status)}',
                      style: const TextStyle(color: mutedText, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: mode,
                      decoration: const InputDecoration(labelText: '调整方式'),
                      items: const ['增加积分', '扣减积分', '设置为指定积分', '清零积分']
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          mode = value ?? mode;
                          recompute();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '调整数量'),
                      onChanged: (_) => setDialogState(recompute),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '调整后积分：$after',
                        style: const TextStyle(
                          color: primaryBlue,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: '调整原因'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () {
                    if (reasonController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('请填写调整原因')));
                      return;
                    }
                    if (mode != '清零积分' &&
                        (int.tryParse(amountController.text.trim()) ?? 0) <=
                            0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('请输入大于 0 的调整数量')),
                      );
                      return;
                    }
                    Navigator.of(context).pop(true);
                  },
                  child: const Text('确认调整'),
                ),
              ],
            );
          },
        );
      },
    );
    if (ok == true) {
      try {
        setState(() => loading = true);
        await widget.repository.adjustPoints(
          account: account,
          mode: mode,
          amount: amount,
          reason: reasonController.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('积分已调整')));
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(readableError(error))));
        }
      } finally {
        if (mounted) {
          setState(() => loading = false);
        }
      }
    }
    amountController.dispose();
    reasonController.dispose();
  }
}
