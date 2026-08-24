import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class InvitePage extends StatefulWidget {
  const InvitePage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  int tab = 0;
  bool loading = true;
  String? error;

  final registerReward = TextEditingController();
  final level1Rate = TextEditingController();
  final level2Rate = TextEditingController();
  final level3Rate = TextEditingController();
  final level2Threshold = TextEditingController();
  final level3Threshold = TextEditingController();
  final indirectRate = TextEditingController();
  final minWithdrawCents = TextEditingController();
  final landingDownloadUrl = TextEditingController();

  final agentUserId = TextEditingController();
  final agentRemark = TextEditingController();
  InviteAgentConfig? agent;
  int agentLevel = 1;
  bool indirectCommissionEnabled = false;
  bool agentLoading = false;

  final withdrawalUserId = TextEditingController();
  String? withdrawalStatus;
  List<InviteWithdrawalAdminItem> withdrawals = [];
  bool withdrawalLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    registerReward.dispose();
    level1Rate.dispose();
    level2Rate.dispose();
    level3Rate.dispose();
    level2Threshold.dispose();
    level3Threshold.dispose();
    indirectRate.dispose();
    minWithdrawCents.dispose();
    landingDownloadUrl.dispose();
    agentUserId.dispose();
    agentRemark.dispose();
    withdrawalUserId.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      loading = true;
      error = null;
    });
    String? nextError;
    try {
      final result = await Future.wait<Object>([
        widget.repository.loadInviteRules(),
        widget.repository.loadInviteWithdrawals(),
      ]);
      _fillRules(result[0] as InviteRulesConfig);
      withdrawals = result[1] as List<InviteWithdrawalAdminItem>;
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
        SegmentedTabs(
          tabs: const ['规则配置', '用户代理配置', '提现管理'],
          selected: tab,
          onChanged: (value) => setState(() => tab = value),
        ),
        if (error != null) ErrorBanner(message: error!),
        if (tab == 0)
          _rulesView()
        else if (tab == 1)
          _agentView()
        else
          _withdrawalView(),
      ],
    );
  }

  Widget _rulesView() {
    return ShellCard(
      title: '邀请规则配置',
      trailing: SecondaryActionButton(
        label: '重新加载',
        icon: Icons.refresh,
        onPressed: loading ? null : _loadInitial,
      ),
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _RuleField(
                      controller: registerReward,
                      label: '注册奖励积分',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: level1Rate,
                      label: '1级个人代理直接返佣%',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: level2Rate,
                      label: '2级个人代理直接返佣%',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: level3Rate,
                      label: '3级个人代理直接返佣%',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: level2Threshold,
                      label: '升2级直邀人数',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: level3Threshold,
                      label: '升3级直邀人数',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: indirectRate,
                      label: '二级代理返佣%',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: minWithdrawCents,
                      label: '最低提现金额(分)',
                      keyboardType: TextInputType.number,
                    ),
                    _RuleField(
                      controller: landingDownloadUrl,
                      label: '邀请落地页下载地址',
                      width: 520,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  '说明：代理等级只影响直接会员首购返佣；二级代理只允许一层间邀收益，后台按用户开启后固定使用上方二级代理返佣比例。',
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
                    label: '保存规则',
                    icon: Icons.save_outlined,
                    onPressed: _saveRules,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _agentView() {
    return Column(
      children: [
        FilterCard(
          title: '查询用户代理配置',
          children: [
            FilterTextField(controller: agentUserId, hint: '手机号'),
            PrimaryActionButton(
              label: agentLoading ? '查询中' : '查询',
              icon: Icons.search,
              onPressed: agentLoading ? null : _loadAgent,
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                agentUserId.clear();
                agentRemark.clear();
                setState(() {
                  agent = null;
                  agentLevel = 1;
                  indirectCommissionEnabled = false;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '代理配置详情',
          child: agent == null
              ? const EmptyState(label: '请输入手机号后查询代理配置')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _agentHelp(),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        SizedBox(
                          width: 220,
                          child: DropdownButtonFormField<int>(
                            initialValue: agentLevel,
                            decoration: const InputDecoration(hintText: '代理等级'),
                            items: const [
                              DropdownMenuItem(value: 1, child: Text('1级')),
                              DropdownMenuItem(value: 2, child: Text('2级')),
                              DropdownMenuItem(value: 3, child: Text('3级')),
                            ],
                            onChanged: (value) =>
                                setState(() => agentLevel = value ?? 1),
                          ),
                        ),
                        SizedBox(
                          width: 360,
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              '是否开启二级代理',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                            subtitle: const Text('开启后可查看间邀用户，并按规则获得一层间接收益'),
                            value: indirectCommissionEnabled,
                            onChanged: (value) => setState(
                              () => indirectCommissionEnabled = value,
                            ),
                          ),
                        ),
                        FilterTextField(
                          controller: agentRemark,
                          hint: '配置备注',
                          width: 420,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    DetailRow('手机号', _blank(agent!.user?.phone)),
                    DetailRow('用户ID', agent!.userId),
                    DetailRow('直邀人数', '${agent!.directInviteCount}'),
                    DetailRow('当前等级', '${agent!.agentLevel}级'),
                    DetailRow(
                      '二级代理',
                      agent!.indirectCommissionEnabled ? '已开启' : '未开启',
                      valueWidget: StatusTag(
                        agent!.indirectCommissionEnabled ? '已开启' : '未开启',
                      ),
                    ),
                    DetailRow('直接邀请人', _inviteUserLabel(agent!.directInviter)),
                    if (agent!.indirectCommissionEnabled)
                      DetailRow(
                        '间接邀请人',
                        _inviteUserLabel(agent!.indirectInviter),
                      ),
                    DetailRow('最近更新', formatDate(agent!.updatedAt)),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PrimaryActionButton(
                        label: '保存代理配置',
                        icon: Icons.verified_user_outlined,
                        onPressed: _saveAgent,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _inviteeTable(
                      title: '绑定的直邀用户',
                      emptyLabel: '暂无直邀用户',
                      users: agent!.directInvitees,
                    ),
                    const SizedBox(height: 24),
                    if (agent!.indirectCommissionEnabled)
                      _inviteeTable(
                        title: '绑定的间邀用户',
                        emptyLabel: '暂无间邀用户',
                        users: agent!.indirectInvitees,
                      )
                    else
                      const EmptyState(label: '二级代理未开启，不展示间邀用户'),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _agentHelp() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: lineColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: primaryBlue),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              '代理等级影响直接会员首购返佣比例；是否开启二级代理控制该用户是否可获得一层间接收益；配置备注仅用于后台记录。',
              style: TextStyle(
                color: Color(0xFF475569),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inviteeTable({
    required String title,
    required String emptyLabel,
    required List<BackendInviteUserSummary> users,
  }) {
    return DetailSection(
      title: title,
      children: [
        if (users.isEmpty)
          EmptyState(label: emptyLabel)
        else
          AdminDataTable(
            minWidth: 980,
            columns: const [
              '用户ID',
              '手机号',
              '昵称',
              '邀请码',
              '代理等级',
              '二级代理',
              '绑定来源',
              '绑定时间',
            ],
            rows: [
              for (final user in users)
                DataRow(
                  cells: [
                    DataCell(Text(user.userId)),
                    DataCell(Text(_blank(user.phone))),
                    DataCell(Text(_blank(user.nickname))),
                    DataCell(Text(_blank(user.inviteCode))),
                    DataCell(
                      Text(
                        user.agentLevel == null ? '-' : '${user.agentLevel}级',
                      ),
                    ),
                    DataCell(
                      StatusTag(user.secondLevelEnabled ? '已开启' : '未开启'),
                    ),
                    DataCell(Text(_bindSourceLabel(user.bindSource))),
                    DataCell(Text(formatDate(user.boundAt))),
                  ],
                ),
            ],
          ),
      ],
    );
  }

  Widget _withdrawalView() {
    return Column(
      children: [
        FilterCard(
          title: '提现筛选',
          children: [
            FilterTextField(controller: withdrawalUserId, hint: '用户ID'),
            FilterSelect<String>(
              value: withdrawalStatus,
              hint: '提现状态',
              items: enumItems(const {
                null: '全部状态',
                'PENDING_REVIEW': '待审核',
                'APPROVED': '待打款',
                'REJECTED': '已驳回',
                'PAID': '已打款',
                'PAY_FAILED': '打款失败',
              }),
              onChanged: (value) => setState(() => withdrawalStatus = value),
            ),
            PrimaryActionButton(
              label: withdrawalLoading ? '加载中' : '搜索',
              icon: Icons.search,
              onPressed: withdrawalLoading ? null : _loadWithdrawals,
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                withdrawalUserId.clear();
                setState(() => withdrawalStatus = null);
                _loadWithdrawals();
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '提现申请列表',
          child: withdrawalLoading
              ? const Center(child: CircularProgressIndicator())
              : withdrawals.isEmpty
              ? const EmptyState(label: '暂无提现申请')
              : AdminDataTable(
                  minWidth: 1260,
                  columns: const [
                    '提现ID',
                    '用户ID',
                    '金额',
                    '渠道',
                    '提现账号',
                    '收款人',
                    '状态',
                    '申请时间',
                    '备注',
                    '操作',
                  ],
                  rows: [
                    for (final item in withdrawals)
                      DataRow(
                        cells: [
                          DataCell(SelectableText(item.id)),
                          DataCell(Text(item.userId)),
                          DataCell(Text(moneyFromCents(item.amountCents))),
                          DataCell(Text(item.channel)),
                          DataCell(Text(item.accountNoMasked)),
                          DataCell(Text(item.accountName)),
                          DataCell(StatusTag(item.statusLabel)),
                          DataCell(Text(formatDate(item.createdAt))),
                          DataCell(
                            Text(
                              item.reviewRemark.isEmpty
                                  ? '-'
                                  : item.reviewRemark,
                            ),
                          ),
                          actionCell(_withdrawalActions(item)),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  List<Widget> _withdrawalActions(InviteWithdrawalAdminItem item) {
    return [
      textAction('详情', () => _showWithdrawalDetail(item)),
      if (item.status == 'PENDING_REVIEW') ...[
        textAction('通过', () => _runWithdrawalAction(item, 'approve')),
        textAction(
          '驳回',
          () => _runWithdrawalAction(item, 'reject'),
          danger: true,
        ),
      ],
      if (item.status == 'APPROVED') ...[
        textAction('打款成功', () => _runWithdrawalAction(item, 'mark-paid')),
        textAction(
          '打款失败',
          () => _runWithdrawalAction(item, 'mark-failed'),
          danger: true,
        ),
      ],
    ];
  }

  Future<void> _saveRules() async {
    try {
      final updated = await widget.repository.saveInviteRules(
        InviteRulesConfig(
          registerRewardPoints: _int(registerReward, 10),
          level1Rate: _int(level1Rate, 10),
          level2Rate: _int(level2Rate, 20),
          level3Rate: _int(level3Rate, 30),
          level2Threshold: _int(level2Threshold, 10),
          level3Threshold: _int(level3Threshold, 30),
          indirectCommissionRate: _int(indirectRate, 10),
          minWithdrawCents: _int(minWithdrawCents, 100),
          landingDownloadUrl: landingDownloadUrl.text.trim(),
        ),
      );
      _fillRules(updated);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('邀请规则已保存')));
      }
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _loadAgent() async {
    final phone = agentUserId.text.trim();
    if (phone.isEmpty) {
      _showMessage('请输入手机号');
      return;
    }
    setState(() => agentLoading = true);
    try {
      final result = await widget.repository.loadInviteAgent(phone);
      setState(() {
        agent = result;
        agentLevel = result.agentLevel;
        indirectCommissionEnabled = result.indirectCommissionEnabled;
        agentRemark.text = result.remark;
      });
    } catch (exception) {
      _showError(exception);
    } finally {
      if (mounted) {
        setState(() => agentLoading = false);
      }
    }
  }

  Future<void> _saveAgent() async {
    final current = agent;
    if (current == null) {
      _showMessage('请先查询用户代理配置');
      return;
    }
    final reason = await askReason(
      context,
      title: '保存代理配置',
      message: '将更新用户 ${current.userId} 的代理等级和二级代理开关。该操作会影响后续会员首购返佣。',
      confirmLabel: '确认保存',
    );
    if (reason == null) {
      return;
    }
    try {
      final updated = await widget.repository.saveInviteAgent(
        userId: current.userId,
        agentLevel: agentLevel,
        indirectCommissionEnabled: indirectCommissionEnabled,
        remark: reason,
      );
      setState(() {
        agent = updated;
        agentRemark.text = reason;
      });
      _showMessage('代理配置已保存');
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _loadWithdrawals() async {
    setState(() => withdrawalLoading = true);
    try {
      final result = await widget.repository.loadInviteWithdrawals(
        status: withdrawalStatus,
        userId: withdrawalUserId.text.trim(),
      );
      setState(() => withdrawals = result);
    } catch (exception) {
      _showError(exception);
    } finally {
      if (mounted) {
        setState(() => withdrawalLoading = false);
      }
    }
  }

  Future<void> _runWithdrawalAction(
    InviteWithdrawalAdminItem item,
    String action,
  ) async {
    final danger = action == 'reject' || action == 'mark-failed';
    final label = switch (action) {
      'approve' => '审核通过',
      'reject' => '驳回提现',
      'mark-paid' => '标记打款成功',
      'mark-failed' => '标记打款失败',
      _ => action,
    };
    final reason = await askReason(
      context,
      title: label,
      message:
          '提现ID：${item.id}\n用户ID：${item.userId}\n金额：${moneyFromCents(item.amountCents)}',
      confirmLabel: label,
      danger: danger,
    );
    if (reason == null) {
      return;
    }
    try {
      final updated = await widget.repository.updateInviteWithdrawalStatus(
        item: item,
        action: action,
        remark: reason,
      );
      setState(() {
        final index = withdrawals.indexWhere((entry) => entry.id == item.id);
        if (index >= 0) {
          withdrawals[index] = updated;
        }
      });
      _showMessage('提现状态已更新');
    } catch (exception) {
      _showError(exception);
    }
  }

  void _showWithdrawalDetail(InviteWithdrawalAdminItem item) {
    showRightDrawer<void>(
      context,
      width: 560,
      child: DrawerScaffold(
        title: '提现详情',
        subtitle: '提现账号仅展示接口返回的脱敏信息',
        children: [
          DetailSection(
            title: '基础信息',
            children: [
              DetailRow('提现ID', item.id),
              DetailRow('用户ID', item.userId),
              DetailRow('金额', moneyFromCents(item.amountCents)),
              DetailRow('渠道', item.channel),
              DetailRow(
                '状态',
                item.statusLabel,
                valueWidget: StatusTag(item.statusLabel),
              ),
            ],
          ),
          DetailSection(
            title: '收款信息',
            children: [
              DetailRow('提现账号', item.accountNoMasked),
              DetailRow('收款人', item.accountName),
            ],
          ),
          DetailSection(
            title: '流转信息',
            children: [
              DetailRow('申请时间', formatDate(item.createdAt)),
              DetailRow('审核时间', formatDate(item.reviewedAt)),
              DetailRow('打款时间', formatDate(item.paidAt)),
              DetailRow(
                '备注',
                item.reviewRemark.isEmpty ? '-' : item.reviewRemark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _fillRules(InviteRulesConfig rules) {
    registerReward.text = '${rules.registerRewardPoints}';
    level1Rate.text = '${rules.level1Rate}';
    level2Rate.text = '${rules.level2Rate}';
    level3Rate.text = '${rules.level3Rate}';
    level2Threshold.text = '${rules.level2Threshold}';
    level3Threshold.text = '${rules.level3Threshold}';
    indirectRate.text = '${rules.indirectCommissionRate}';
    minWithdrawCents.text = '${rules.minWithdrawCents}';
    landingDownloadUrl.text = rules.landingDownloadUrl;
  }

  int _int(TextEditingController controller, int fallback) {
    return int.tryParse(controller.text.trim()) ?? fallback;
  }

  String _blank(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? '-' : text;
  }

  String _inviteUserLabel(BackendInviteUserSummary? user) {
    if (user == null || user.userId.isEmpty) {
      return '-';
    }
    return '${_blank(user.nickname)} / ${_blank(user.phone)} / ID ${user.userId}';
  }

  String _bindSourceLabel(String? value) {
    return switch ((value ?? '').toUpperCase()) {
      'APP' => 'App绑定',
      'LINK' => '链接登录',
      _ => _blank(value),
    };
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(Object exception) {
    _showMessage(readableError(exception));
  }
}

class _RuleField extends StatelessWidget {
  const _RuleField({
    required this.controller,
    required this.label,
    this.width = 240,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final double width;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          FilterTextField(
            controller: controller,
            hint: label,
            width: width,
            keyboardType: keyboardType,
          ),
        ],
      ),
    );
  }
}
