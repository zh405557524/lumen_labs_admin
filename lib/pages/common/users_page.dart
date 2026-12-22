import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';
import 'apple_sandbox_access_panel.dart';
import 'membership_action_dialog.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage>
    with SingleTickerProviderStateMixin {
  late final TabController tabController;
  final keywordController = TextEditingController();
  PageResult<BackendUserListItem>? users;
  AdminUserSummary? summary;
  List<BackendTestUserItem> testUsers = [];
  AdminReviewAccount? reviewAccount;
  String? status;
  DateTimeRange? registeredRange;

  /// 系统筛选（钢琴视奏才有，2.11.4）：IOS / ANDROID / UNKNOWN，空为全部。
  String? osType;
  String? error;
  int page = 1;
  int pageSize = 10;
  bool loading = true;
  bool submitting = false;

  bool get _isSolfeggio => widget.repository.selectedAppCode == 'solfeggio';

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 3, vsync: this);
    _loadUsers();
    _loadTestUsers();
    _loadReviewAccount();
  }

  @override
  void dispose() {
    tabController.dispose();
    keywordController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final endExclusive = registeredRange == null
          ? null
          : DateTime(
              registeredRange!.end.year,
              registeredRange!.end.month,
              registeredRange!.end.day + 1,
            );
      final values = await Future.wait<Object>([
        widget.repository.api.users(
          page: page,
          pageSize: pageSize,
          keyword: keywordController.text.trim(),
          status: status,
          createdFrom: registeredRange?.start.toIso8601String(),
          createdTo: endExclusive?.toIso8601String(),
          osType: _isSolfeggio ? osType : null,
        ),
        widget.repository.api.userSummary(),
      ]);
      if (!mounted) return;
      setState(() {
        users = values[0] as PageResult<BackendUserListItem>;
        summary = values[1] as AdminUserSummary;
      });
    } catch (value) {
      if (!mounted) return;
      if (value is ApiException &&
          value.code == '-400' &&
          _isSolfeggio &&
          osType != null) {
        // 系统筛选无效：提示后清掉系统筛选重查（计划 F-03 第 1 条）。
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('筛选条件无效')));
        setState(() {
          osType = null;
          loading = false;
        });
        await _loadUsers(targetPage: 1);
        return;
      }
      setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadTestUsers() async {
    try {
      final result = await widget.repository.api.testUsers();
      if (mounted) setState(() => testUsers = result.items);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    }
  }

  Future<void> _loadReviewAccount() async {
    try {
      final result = await widget.repository.api.reviewAccount();
      if (mounted) setState(() => reviewAccount = result);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    }
  }

  Future<void> _pickRegisteredRange() async {
    final now = DateTime.now();
    final value = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: registeredRange,
      helpText: '选择注册日期',
    );
    if (value == null || !mounted) return;
    setState(() => registeredRange = value);
  }

  Future<void> _changeStatus(BackendUserListItem user) async {
    final frozen = user.status?.toUpperCase() == 'FROZEN';
    final reason = await askReason(
      context,
      title: frozen ? '恢复用户' : '冻结用户',
      message: frozen
          ? '恢复后用户可重新登录并使用服务。目标：${user.phone ?? user.id}'
          : '冻结后现有访问令牌会立即失效。目标：${user.phone ?? user.id}',
      confirmLabel: frozen ? '确认恢复' : '确认冻结',
      danger: !frozen,
    );
    if (reason == null || submitting) return;
    final targetStatus = frozen ? 'ACTIVE' : 'FROZEN';
    final signature = 'user-status:${user.id}:$targetStatus:$reason';
    final key = widget.repository.idempotencyKeyFor(signature);
    await _submit(() async {
      await widget.repository.api.changeUserStatus(
        userId: user.id,
        status: targetStatus,
        reason: reason,
        idempotencyKey: key,
      );
      widget.repository.completeIdempotency(signature);
      await _loadUsers();
    }, frozen ? '用户已恢复' : '用户已冻结');
  }

  Future<void> _deleteUser(BackendUserListItem user) async {
    if (!widget.repository.isSuperAdmin) return;
    final reason = await askReason(
      context,
      title: _isSolfeggio ? '发起账号注销' : '删除用户',
      message: _isSolfeggio
          ? '账号会立即停止登录并进入 30 天撤销期；到期后将删除练习、曲谱、身份和权益数据，仅最小化保留法定交易记录。目标：${user.phone ?? user.id}'
          : '用户将进入不可恢复的 DELETED 终态，令牌全部失效；订单、积分、会员和资源记录会保留。目标：${user.phone ?? user.id}',
      confirmLabel: _isSolfeggio ? '确认发起注销' : '确认删除',
      danger: true,
    );
    if (reason == null || submitting) return;
    final signature = 'user-delete:${user.id}:$reason';
    final key = widget.repository.idempotencyKeyFor(signature);
    await _submit(() async {
      await widget.repository.api.deleteUser(
        userId: user.id,
        reason: reason,
        idempotencyKey: key,
      );
      widget.repository.completeIdempotency(signature);
      await _loadUsers();
    }, _isSolfeggio ? '注销申请已创建，30 天后执行最终删除' : '用户已删除');
  }

  Future<void> _cancelDeletion(BackendUserListItem user) async {
    if (!widget.repository.isSuperAdmin || !_isSolfeggio) return;
    final reason = await askReason(
      context,
      title: '撤销账号注销',
      message: '撤销后账号恢复正常，但原登录令牌不会恢复，用户必须重新登录。目标：${user.phone ?? user.id}',
      confirmLabel: '确认撤销',
    );
    if (reason == null || submitting) return;
    final signature = 'user-delete-cancel:${user.id}:$reason';
    final key = widget.repository.idempotencyKeyFor(signature);
    await _submit(() async {
      await widget.repository.api.cancelUserDeletion(
        userId: user.id,
        reason: reason,
        idempotencyKey: key,
      );
      widget.repository.completeIdempotency(signature);
      await _loadUsers();
    }, '注销申请已撤销，用户需要重新登录');
  }

  Future<void> _openDetail(BackendUserListItem user) async {
    await showRightDrawer<void>(
      context,
      width: 420,
      child: _UserDetailDrawer(
        repository: widget.repository,
        user: user,
        onChanged: () => _loadUsers(),
      ),
    );
  }

  Future<void> _changeReview({required bool sandbox}) async {
    final account = reviewAccount;
    if (account == null || submitting) return;
    final current = sandbox ? account.reviewSandboxEnabled : account.frozen;
    final reason = await askReason(
      context,
      title: sandbox ? '切换审核沙盒' : '切换审核账号状态',
      message: sandbox
          ? '将审核账号沙盒模式切换为 ${current ? '关闭' : '开启'}。'
          : '将审核账号切换为 ${current ? '正常' : '冻结'}。',
      confirmLabel: '确认提交',
      danger: !sandbox && !current,
    );
    if (reason == null) return;
    await _submit(() async {
      final updated = sandbox
          ? await widget.repository.api.changeReviewSandbox(
              enabled: !current,
              reason: reason,
            )
          : await widget.repository.api.changeReviewFrozen(
              frozen: !current,
              reason: reason,
            );
      if (mounted) setState(() => reviewAccount = updated);
    }, '审核账号配置已更新');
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
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            tabs: const [
              Tab(text: '真实用户'),
              Tab(text: '测试用户'),
              Tab(text: '审核账号'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [_userTab(), _testUserTab(), _reviewTab()],
          ),
        ),
      ],
    );
  }

  Widget _userTab() {
    return PageBody(
      children: [
        const AdminPageHeader(
          title: '用户运营 / 用户与审核账号',
          subtitle: '管理当前 App 的真实用户，查看 360° 业务数据并执行账号操作。',
        ),
        ShellCard(
          title: '筛选条件',
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  FilterTextField(
                    controller: keywordController,
                    hint: '输入用户 ID、手机号、昵称或邀请码',
                    width: 300,
                  ),
                  FilterSelect<String>(
                    value: status,
                    hint: '全部状态',
                    width: 180,
                    items: const [
                      DropdownMenuItem(value: null, child: Text('全部状态')),
                      DropdownMenuItem(value: 'ACTIVE', child: Text('正常')),
                      DropdownMenuItem(value: 'FROZEN', child: Text('已冻结')),
                      DropdownMenuItem(
                        value: 'DELETE_REQUESTED',
                        child: Text('注销处理中'),
                      ),
                      DropdownMenuItem(value: 'DELETED', child: Text('已删除')),
                    ],
                    onChanged: (value) => setState(() => status = value),
                  ),
                  if (_isSolfeggio)
                    FilterSelect<String>(
                      key: ValueKey('os-type-${osType ?? 'all'}'),
                      value: osType,
                      hint: '全部系统',
                      width: 160,
                      items: const [
                        DropdownMenuItem(value: null, child: Text('全部系统')),
                        DropdownMenuItem(value: 'IOS', child: Text('iOS')),
                        DropdownMenuItem(
                          value: 'ANDROID',
                          child: Text('Android'),
                        ),
                        DropdownMenuItem(value: 'UNKNOWN', child: Text('未知')),
                      ],
                      onChanged: (value) => setState(() => osType = value),
                    ),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _pickRegisteredRange,
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: Text(
                        registeredRange == null
                            ? '注册日期'
                            : '${_day(registeredRange!.start)} ~ ${_day(registeredRange!.end)}',
                      ),
                    ),
                  ),
                  PrimaryActionButton(
                    label: '搜索',
                    icon: Icons.search,
                    onPressed: loading ? null : () => _loadUsers(targetPage: 1),
                  ),
                  SecondaryActionButton(
                    label: '重置',
                    onPressed: loading
                        ? null
                        : () {
                            keywordController.clear();
                            setState(() {
                              status = null;
                              registeredRange = null;
                              osType = null;
                            });
                            _loadUsers(targetPage: 1);
                          },
                  ),
                ],
              ),
              if (status != null ||
                  registeredRange != null ||
                  (_isSolfeggio && osType != null)) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 7),
                      child: Text('已选择条件：', style: TextStyle(color: mutedText)),
                    ),
                    if (status != null)
                      InputChip(
                        label: Text('用户状态：${_statusLabel(status!)}'),
                        onDeleted: () => setState(() => status = null),
                      ),
                    if (registeredRange != null)
                      InputChip(
                        label: Text(
                          '注册日期：${_day(registeredRange!.start)} ~ ${_day(registeredRange!.end)}',
                        ),
                        onDeleted: () => setState(() => registeredRange = null),
                      ),
                    if (_isSolfeggio && osType != null)
                      InputChip(
                        label: Text('系统：${osTypeLabel(osType)}'),
                        onDeleted: loading
                            ? null
                            : () {
                                setState(() => osType = null);
                                _loadUsers(targetPage: 1);
                              },
                      ),
                    TextButton(
                      onPressed: () => setState(() {
                        status = null;
                        registeredRange = null;
                        osType = null;
                      }),
                      child: const Text('清空全部'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (error != null) ErrorBanner(message: error!),
        if (summary != null)
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 12.0;
              final columns = constraints.maxWidth >= 920 ? 4 : 2;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SummaryMetricCard(
                    width: width,
                    label: '用户总数',
                    value: '${summary!.totalUsers}',
                    icon: Icons.group_outlined,
                  ),
                  SummaryMetricCard(
                    width: width,
                    label: '冻结用户',
                    value: '${summary!.frozenUsers}',
                    icon: Icons.lock_outline,
                    accent: const Color(0xFFF79009),
                  ),
                  SummaryMetricCard(
                    width: width,
                    label: '已删除用户',
                    value: '${summary!.deletedUsers}',
                    icon: Icons.delete_outline,
                    accent: const Color(0xFFD92D20),
                  ),
                  SummaryMetricCard(
                    width: width,
                    label: '今日注册',
                    value: '${summary!.registeredToday}',
                    icon: Icons.person_add_alt_1_outlined,
                    accent: const Color(0xFF7F56D9),
                  ),
                ],
              );
            },
          ),
        ShellCard(
          title: '用户列表（共 ${users?.total ?? 0} 条）',
          trailing: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: (users?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '没有符合条件的用户')
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: _isSolfeggio ? 1400 : 1040,
                      columns: [
                        '昵称',
                        '手机号 / 用户 ID',
                        '用户状态',
                        '会员状态',
                        '可用积分',
                        '订单数',
                        if (_isSolfeggio) ...['系统', 'App 版本', '最近活跃'],
                        '注册时间',
                        '操作',
                      ],
                      rows: [
                        for (final user in users?.items ?? const [])
                          DataRow(
                            onSelectChanged: (_) => _openDetail(user),
                            cells: [
                              DataCell(_UserIdentity(user: user)),
                              DataCell(
                                Text('${user.phone ?? '-'}\nID: ${user.id}'),
                              ),
                              DataCell(
                                StatusTag(_statusLabel(user.status ?? '')),
                              ),
                              DataCell(
                                StatusTag(_membershipLabel(user.vipStatus)),
                              ),
                              DataCell(Text('${user.availablePoints}')),
                              DataCell(Text('${user.orderCount}')),
                              if (_isSolfeggio) ...[
                                DataCell(
                                  Text(osTypeLabel(user.client?.osType)),
                                ),
                                DataCell(Text(_clientVersion(user.client))),
                                DataCell(Text(_clientLastActive(user.client))),
                              ],
                              DataCell(Text(_shortDateTime(user.createdAt))),
                              actionCell([
                                textAction('查看详情', () => _openDetail(user)),
                                if ({
                                  'ACTIVE',
                                  'FROZEN',
                                }.contains(user.status?.toUpperCase()))
                                  textAction(
                                    user.status?.toUpperCase() == 'FROZEN'
                                        ? '恢复'
                                        : '冻结',
                                    submitting
                                        ? () {}
                                        : () => _changeStatus(user),
                                    danger:
                                        user.status?.toUpperCase() != 'FROZEN',
                                  ),
                                if (widget.repository.isSuperAdmin &&
                                    _isSolfeggio &&
                                    user.status?.toUpperCase() ==
                                        'DELETE_REQUESTED')
                                  textAction(
                                    '撤销注销',
                                    submitting
                                        ? () {}
                                        : () => _cancelDeletion(user),
                                  ),
                                if (widget.repository.isSuperAdmin &&
                                    user.status?.toUpperCase() != 'DELETED' &&
                                    user.status?.toUpperCase() !=
                                        'DELETE_REQUESTED')
                                  textAction(
                                    _isSolfeggio ? '发起注销' : '删除',
                                    submitting
                                        ? () {}
                                        : () => _deleteUser(user),
                                    danger: true,
                                  ),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    _UserPager(
                      page: page,
                      pageSize: pageSize,
                      total: users?.total ?? 0,
                      busy: loading,
                      onPage: (value) => _loadUsers(targetPage: value),
                      onPageSize: (value) {
                        setState(() => pageSize = value);
                        _loadUsers(targetPage: 1);
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _testUserTab() {
    return PageBody(
      children: [
        const AdminPageHeader(
          title: '用户运营 / 测试用户',
          subtitle: '测试账号仅用于非生产业务验证，不计入真实用户指标。',
        ),
        ShellCard(
          title: '测试用户',
          trailing: FilledButton.icon(
            onPressed: submitting
                ? null
                : () => _submit(() async {
                    await widget.repository.api.createTestUser();
                    await _loadTestUsers();
                  }, '测试用户已创建'),
            icon: const Icon(Icons.add),
            label: const Text('创建测试用户'),
          ),
          child: testUsers.isEmpty
              ? const EmptyState(label: '暂无测试用户')
              : AdminDataTable(
                  columns: const ['用户', '状态', '会员', '积分', '创建时间', '操作'],
                  rows: [
                    for (final user in testUsers)
                      DataRow(
                        cells: [
                          DataCell(Text('${user.nickname}\n${user.phone}')),
                          DataCell(StatusTag(_statusLabel(user.status))),
                          DataCell(StatusTag(_membershipLabel(user.vipStatus))),
                          DataCell(Text('${user.availablePoints}')),
                          DataCell(Text(_shortDateTime(user.createdAt))),
                          actionCell([
                            textAction(
                              '删除',
                              submitting
                                  ? () {}
                                  : () => _submit(() async {
                                      await widget.repository.api
                                          .deleteTestUser(user.id);
                                      await _loadTestUsers();
                                    }, '测试用户已删除'),
                              danger: true,
                            ),
                          ]),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _reviewTab() {
    final account = reviewAccount;
    return PageBody(
      children: [
        const AdminPageHeader(
          title: '用户运营 / 审核账号',
          subtitle: '管理 App Store 和 Google Play 审核账号的状态与沙盒能力。',
        ),
        if (error != null) ErrorBanner(message: error!),
        if (_isSolfeggio)
          AppleSandboxAccessPanel(
            key: ValueKey(
              'sandbox-all-users:${widget.repository.selectedAppCode}',
            ),
            repository: widget.repository,
            sandboxMasterEnabled: account?.reviewSandboxEnabled,
          ),
        ShellCard(
          title: 'App Store / Google Play 审核账号',
          child: account == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    DetailRow('App', account.appCode),
                    DetailRow('手机号', account.phone),
                    DetailRow('用户 ID', account.userId ?? '-'),
                    DetailRow('账号状态', account.frozen ? 'FROZEN' : 'ACTIVE'),
                    DetailRow(
                      '审核沙盒',
                      account.reviewSandboxEnabled ? '已开启' : '已关闭',
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      children: [
                        OutlinedButton(
                          onPressed: submitting
                              ? null
                              : () => _changeReview(sandbox: false),
                          child: Text(account.frozen ? '恢复账号' : '冻结账号'),
                        ),
                        OutlinedButton(
                          onPressed:
                              submitting || !account.reviewSandboxSupported
                              ? null
                              : () => _changeReview(sandbox: true),
                          child: Text(
                            account.reviewSandboxEnabled ? '关闭沙盒' : '开启沙盒',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _UserIdentity extends StatelessWidget {
  const _UserIdentity({required this.user});

  final BackendUserListItem user;

  @override
  Widget build(BuildContext context) {
    final text = (user.nickname?.trim().isNotEmpty ?? false)
        ? user.nickname!.trim()
        : '未设置昵称';
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: softBlue,
          child: Text(text.characters.first.toUpperCase()),
        ),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _UserPager extends StatelessWidget {
  const _UserPager({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.busy,
    required this.onPage,
    required this.onPageSize,
  });

  final int page;
  final int pageSize;
  final int total;
  final bool busy;
  final ValueChanged<int> onPage;
  final ValueChanged<int> onPageSize;

  @override
  Widget build(BuildContext context) {
    final pages = total == 0 ? 1 : (total / pageSize).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 2),
      child: Row(
        children: [
          Text('共 $total 条记录', style: const TextStyle(color: mutedText)),
          const Spacer(),
          DropdownButton<int>(
            value: pageSize,
            items: const [10, 20, 50]
                .map(
                  (value) =>
                      DropdownMenuItem(value: value, child: Text('$value 条/页')),
                )
                .toList(),
            onChanged: busy
                ? null
                : (value) => value == null ? null : onPageSize(value),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: busy || page <= 1 ? null : () => onPage(page - 1),
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            '$page / $pages',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          IconButton(
            onPressed: busy || page >= pages ? null : () => onPage(page + 1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

/// 从其他页面（如钢琴视奏导入任务页）按用户号打开用户详情侧栏。
///
/// 只有用户号和昵称时用占位列表项打开，侧栏内部会按用户号重新读取完整详情。
Future<void> showUserDetailDrawer(
  BuildContext context, {
  required AdminRepository repository,
  required String userId,
  String? nickname,
  VoidCallback? onChanged,
}) {
  return showRightDrawer<void>(
    context,
    width: 420,
    child: _UserDetailDrawer(
      repository: repository,
      user: BackendUserListItem(
        id: userId,
        nickname: nickname,
        availablePoints: 0,
        frozenPoints: 0,
        vipStatus: 'NONE',
        orderCount: 0,
      ),
      onChanged: onChanged ?? () {},
    ),
  );
}

class _UserDetailDrawer extends StatefulWidget {
  const _UserDetailDrawer({
    required this.repository,
    required this.user,
    required this.onChanged,
  });

  final AdminRepository repository;
  final BackendUserListItem user;
  final VoidCallback onChanged;

  @override
  State<_UserDetailDrawer> createState() => _UserDetailDrawerState();
}

class _UserDetailDrawerState extends State<_UserDetailDrawer> {
  BackendUserDetail? detail;
  List<BackendPointLedgerItem> ledgers = [];
  String? error;
  bool loading = true;
  bool submitting = false;

  bool get _isSolfeggio => widget.repository.selectedAppCode == 'solfeggio';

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
      final values = await Future.wait<Object>([
        widget.repository.api.userDetail(widget.user.id),
        widget.repository.api.pointLedgers(
          userId: widget.user.id,
          pageSize: 50,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        detail = values[0] as BackendUserDetail;
        ledgers = (values[1] as PageResult<BackendPointLedgerItem>).items;
      });
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _adjustPoints() async {
    final result = await _pointDialog(context);
    if (result == null || submitting) return;
    final signature =
        'user-points:${widget.user.id}:${result.$1}:${result.$2}:${result.$3}';
    setState(() => submitting = true);
    try {
      await widget.repository.api.adjustPoints(
        userId: widget.user.id,
        mode: result.$1,
        amount: result.$2,
        reason: result.$3,
        idempotencyKey: widget.repository.idempotencyKeyFor(signature),
      );
      widget.repository.completeIdempotency(signature);
      await _load();
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('积分已调整')));
      }
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(value))));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> _adjustMembership() async {
    final value = detail;
    if (value == null || submitting) return;
    final request = await showDialog<MembershipAction>(
      context: context,
      builder: (_) => MembershipActionDialog(
        member: AdminMembershipRecord(
          userId: widget.user.id,
          phoneMasked: value.account.phone ?? value.account.nickname ?? '-',
          nickname: value.profile.nickname ?? value.account.nickname ?? '-',
          entitlementCode: value.membership.entitlementCode ?? 'VIP',
          status: value.membership.status,
          endAt: DateTime.tryParse(value.membership.endAt ?? ''),
        ),
      ),
    );
    if (request == null || !mounted || submitting) return;
    final signature =
        'membership:${widget.user.id}:${request.action}:'
        '${request.endAt?.toIso8601String() ?? ''}:${request.reason}';
    setState(() => submitting = true);
    try {
      await widget.repository.api.adjustMembership(
        userId: widget.user.id,
        action: request.action,
        reason: request.reason,
        endAt: request.endAt,
        idempotencyKey: widget.repository.idempotencyKeyFor(signature),
      );
      widget.repository.completeIdempotency(signature);
      await _load();
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('会员权益已更新')));
      }
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(value))));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> _toggleFrozen() async {
    final current = detail?.account.status ?? widget.user.status ?? '';
    final frozen = current.toUpperCase() == 'FROZEN';
    final reason = await askReason(
      context,
      title: frozen ? '恢复用户' : '冻结用户',
      message: frozen ? '恢复后用户可重新登录。' : '冻结后现有访问令牌会立即失效。',
      confirmLabel: frozen ? '确认恢复' : '确认冻结',
      danger: !frozen,
    );
    if (reason == null || submitting) return;
    final target = frozen ? 'ACTIVE' : 'FROZEN';
    final signature = 'drawer-user-status:${widget.user.id}:$target:$reason';
    setState(() => submitting = true);
    try {
      await widget.repository.api.changeUserStatus(
        userId: widget.user.id,
        status: target,
        reason: reason,
        idempotencyKey: widget.repository.idempotencyKeyFor(signature),
      );
      widget.repository.completeIdempotency(signature);
      await _load();
      widget.onChanged();
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(value))));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> _changeDeletion({required bool cancel}) async {
    if (!widget.repository.isSuperAdmin || !_isSolfeggio) return;
    final reason = await askReason(
      context,
      title: cancel ? '撤销账号注销' : '发起账号注销',
      message: cancel
          ? '撤销后账号恢复正常，但原登录令牌不会恢复，用户必须重新登录。'
          : '账号会立即停止登录并进入 30 天撤销期；到期后执行最终删除。',
      confirmLabel: cancel ? '确认撤销' : '确认发起注销',
      danger: !cancel,
    );
    if (reason == null || submitting) return;
    final signature = cancel
        ? 'drawer-user-delete-cancel:${widget.user.id}:$reason'
        : 'drawer-user-delete:${widget.user.id}:$reason';
    setState(() => submitting = true);
    try {
      final key = widget.repository.idempotencyKeyFor(signature);
      if (cancel) {
        await widget.repository.api.cancelUserDeletion(
          userId: widget.user.id,
          reason: reason,
          idempotencyKey: key,
        );
      } else {
        await widget.repository.api.deleteUser(
          userId: widget.user.id,
          reason: reason,
          idempotencyKey: key,
        );
      }
      widget.repository.completeIdempotency(signature);
      await _load();
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cancel ? '注销申请已撤销，用户需要重新登录' : '注销申请已创建，30 天后执行最终删除'),
          ),
        );
      }
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(value))));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = detail;
    final accountStatus = (value?.account.status ?? widget.user.status ?? '')
        .toUpperCase();
    final canOperateActiveAccount = {
      'ACTIVE',
      'FROZEN',
    }.contains(accountStatus);
    final deletionRequested = accountStatus == 'DELETE_REQUESTED';
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '用户 360 详情',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (value != null)
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: softBlue,
                    child: Text(
                      (value.profile.nickname ?? value.account.nickname ?? 'U')
                          .characters
                          .first
                          .toUpperCase(),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                value.profile.nickname ??
                                    value.account.nickname ??
                                    '未设置昵称',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusTag(_statusLabel(value.account.status ?? '')),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'ID: ${value.account.id}  ·  ${value.account.phone ?? '-'}',
                          style: const TextStyle(color: mutedText),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '注册时间：${_shortDateTime(value.account.createdAt)}',
                          style: const TextStyle(
                            color: mutedText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: '总览'),
              Tab(text: '订单'),
              Tab(text: '积分'),
              Tab(text: '邀请'),
              Tab(text: '反馈'),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: loading && value == null
                ? const Center(child: CircularProgressIndicator())
                : error != null && value == null
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: ErrorBanner(message: error!),
                  )
                : TabBarView(
                    children: [
                      _overview(value!),
                      _orders(value),
                      _points(value),
                      _invite(value),
                      _feedback(value),
                    ],
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
                const Spacer(),
                Flexible(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: submitting || !canOperateActiveAccount
                            ? null
                            : _adjustPoints,
                        child: const Text('调整积分'),
                      ),
                      OutlinedButton(
                        onPressed:
                            submitting ||
                                !canOperateActiveAccount ||
                                value == null
                            ? null
                            : _adjustMembership,
                        child: const Text('调整会员状态'),
                      ),
                      if (canOperateActiveAccount)
                        FilledButton(
                          onPressed: submitting ? null : _toggleFrozen,
                          child: Text(
                            accountStatus == 'FROZEN' ? '恢复用户' : '冻结用户',
                          ),
                        ),
                      if (_isSolfeggio &&
                          widget.repository.isSuperAdmin &&
                          (canOperateActiveAccount || deletionRequested))
                        OutlinedButton(
                          onPressed: submitting
                              ? null
                              : () =>
                                    _changeDeletion(cancel: deletionRequested),
                          child: Text(deletionRequested ? '撤销注销' : '发起注销'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _overview(BackendUserDetail value) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        _DrawerSection(
          title: '基本信息',
          children: [
            DetailRow(
              '昵称',
              value.profile.nickname ?? value.account.nickname ?? '-',
            ),
            DetailRow('手机号', value.account.phone ?? '-'),
            DetailRow('邮箱', value.account.email ?? '-'),
            DetailRow('邀请码', value.profile.inviteCode ?? '-'),
            DetailRow('App', value.account.appCode ?? '-'),
            if (_isSolfeggio) ...[
              DetailRow('系统', osTypeLabel(value.client?.osType)),
              DetailRow('App 版本', _clientVersion(value.client)),
              DetailRow('最近活跃', _clientLastActive(value.client)),
            ],
          ],
        ),
        _DrawerSection(
          title: '会员权益',
          children: [
            DetailRow('会员状态', _membershipLabel(value.membership.status)),
            DetailRow('权益码', value.membership.entitlementCode ?? '-'),
            DetailRow('生效时间', _shortDateTime(value.membership.startAt)),
            DetailRow('到期时间', _shortDateTime(value.membership.endAt)),
          ],
        ),
        _DrawerSection(
          title: '业务概览',
          children: [
            DetailRow('订单数', '${value.stats.orderCount}'),
            DetailRow('反馈数', '${value.stats.feedbackCount}'),
            DetailRow('可用积分', '${value.points.availablePoints}'),
            DetailRow('冻结积分', '${value.points.frozenPoints}'),
          ],
        ),
        if (value.accountDeletion case final deletion?)
          _DrawerSection(
            title: '账号注销',
            children: [
              DetailRow('任务状态', _deletionStatusLabel(deletion.status)),
              DetailRow('申请时间', _shortDateTime(deletion.requestedAt)),
              DetailRow('删除期限', _shortDateTime(deletion.eraseAfter)),
            ],
          ),
      ],
    );
  }

  Widget _orders(BackendUserDetail value) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: value.recentOrders.isEmpty
          ? [const EmptyState(label: '暂无订单')]
          : [
              for (final order in value.recentOrders)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    order.orderNo,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${order.productType} · ${_shortDateTime(order.createdAt)}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        widget.repository.selectedAppCode == 'melodeer'
                            ? formatStorePrice(order.storePrice)
                            : '¥${(order.amountCents / 100).toStringAsFixed(2)}',
                      ),
                      StatusTag(order.status),
                    ],
                  ),
                ),
            ],
    );
  }

  Widget _points(BackendUserDetail value) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniMetric(
                label: '可用积分',
                value: '${value.points.availablePoints}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniMetric(
                label: '冻结积分',
                value: '${value.points.frozenPoints}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (ledgers.isEmpty)
          const EmptyState(label: '暂无积分流水')
        else
          for (final item in ledgers)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: softBlue,
                child: Icon(
                  item.direction.toUpperCase().contains('IN')
                      ? Icons.add
                      : Icons.remove,
                  color: primaryBlue,
                ),
              ),
              title: Text(item.reason ?? item.operation),
              subtitle: Text(_shortDateTime(item.createdAt)),
              trailing: Text(
                '${item.direction.toUpperCase().contains('IN') ? '+' : '-'}${item.amount}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
      ],
    );
  }

  Widget _invite(BackendUserDetail value) {
    final relation = value.inviteRelation;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        _DrawerSection(
          title: '邀请关系',
          children: [
            DetailRow(
              '直接邀请人',
              relation?.directInviter?.nickname ??
                  relation?.directInviter?.phone ??
                  '- ',
            ),
            DetailRow(
              '间接邀请人',
              relation?.indirectInviter?.nickname ??
                  relation?.indirectInviter?.phone ??
                  '-',
            ),
            DetailRow(
              '二级邀请',
              relation?.secondLevelEnabled == true ? '已开启' : '未开启',
            ),
          ],
        ),
      ],
    );
  }

  Widget _feedback(BackendUserDetail value) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: value.recentFeedbacks.isEmpty
          ? [const EmptyState(label: '暂无用户反馈')]
          : [
              for (final item in value.recentFeedbacks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    item.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${item.type} · ${_shortDateTime(item.createdAt)}',
                  ),
                  trailing: StatusTag(item.status),
                ),
            ],
    );
  }
}

class _DrawerSection extends StatelessWidget {
  const _DrawerSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: lineColor),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
          const Divider(height: 18),
          ...children,
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: softBlue,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: mutedText)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

Future<(String, int?, String)?> _pointDialog(BuildContext context) {
  String mode = 'INCREASE';
  final amount = TextEditingController();
  final reason = TextEditingController();
  return showDialog<(String, int?, String)>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('调整积分'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: mode,
                decoration: const InputDecoration(labelText: '调整方式'),
                items: const [
                  DropdownMenuItem(value: 'INCREASE', child: Text('增加')),
                  DropdownMenuItem(value: 'DECREASE', child: Text('减少')),
                  DropdownMenuItem(value: 'SET', child: Text('设为')),
                  DropdownMenuItem(value: 'CLEAR', child: Text('清零')),
                ],
                onChanged: (value) =>
                    setState(() => mode = value ?? 'INCREASE'),
              ),
              const SizedBox(height: 12),
              if (mode != 'CLEAR')
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '积分数量'),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: reason,
                maxLines: 3,
                decoration: const InputDecoration(labelText: '操作原因'),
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
              final parsed = mode == 'CLEAR'
                  ? null
                  : int.tryParse(amount.text.trim());
              if ((mode != 'CLEAR' && (parsed == null || parsed < 0)) ||
                  reason.text.trim().isEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('请填写合法积分数量和操作原因')));
                return;
              }
              Navigator.of(context).pop((mode, parsed, reason.text.trim()));
            },
            child: const Text('确认调整'),
          ),
        ],
      ),
    ),
  ).whenComplete(() {
    amount.dispose();
    reason.dispose();
  });
}

String _statusLabel(String value) => switch (value.toUpperCase()) {
  'ACTIVE' => '正常',
  'FROZEN' => '已冻结',
  'DELETE_REQUESTED' => '注销处理中',
  'DELETED' => '已删除',
  _ => value.isEmpty ? '-' : value,
};

String _deletionStatusLabel(String value) => switch (value.toUpperCase()) {
  'PENDING' => '等待删除',
  'PROCESSING' => '删除处理中',
  'RETRYING' => '等待重试',
  'CANCELLED' => '已撤销',
  'COMPLETED' => '已完成',
  'FAILED' => '处理失败',
  _ => value.isEmpty ? '-' : value,
};

String _membershipLabel(String value) => switch (value.toUpperCase()) {
  'ACTIVE' => '会员生效中',
  'EXPIRED' => '已过期',
  'NONE' => '非会员',
  _ => value.isEmpty ? '-' : value,
};

String _shortDateTime(String? value) {
  if (value == null || value.trim().isEmpty) return '-';
  return value.replaceFirst('T', ' ').split('.').first;
}

String _day(DateTime value) {
  String two(int input) => input.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)}';
}

/// 钢琴视奏用户的 App 版本，空显示“未知”。
String _clientVersion(AdminUserClient? client) => client?.appVersion ?? '未知';

/// 钢琴视奏用户的最近活跃时间（洛杉矶时间），空显示“未知”。
String _clientLastActive(AdminUserClient? client) =>
    client?.lastActiveAt == null
    ? '未知'
    : formatLosAngelesDateTime(client!.lastActiveAt);
