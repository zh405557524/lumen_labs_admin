import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  int tab = 0;
  final phone = TextEditingController();
  final userId = TextEditingController();
  final nickname = TextEditingController();
  final createdRange = TextEditingController();
  UserAccountStatus? status;
  bool loading = true;
  bool testLoading = false;
  List<AdminUser> users = [];
  List<BackendTestUserItem> testUsers = [];
  final Set<String> selectedTestUserIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    phone.dispose();
    userId.dispose();
    nickname.dispose();
    createdRange.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final result = await widget.repository.loadUsers();
    if (!mounted) {
      return;
    }
    setState(() {
      users = result;
      loading = false;
    });
  }

  Future<void> _loadTestUsers({bool force = false}) async {
    setState(() => testLoading = true);
    final result = await widget.repository.loadTestUsers(force: force);
    if (!mounted) {
      return;
    }
    setState(() {
      testUsers = result;
      selectedTestUserIds.removeWhere(
        (id) => !testUsers.any((user) => user.id == id),
      );
      testLoading = false;
    });
  }

  List<AdminUser> get filtered {
    return users.where((user) {
      final matchPhone =
          phone.text.trim().isEmpty || user.phone.contains(phone.text.trim());
      final matchId =
          userId.text.trim().isEmpty || user.id.contains(userId.text.trim());
      final matchName =
          nickname.text.trim().isEmpty ||
          user.nickname.contains(nickname.text.trim());
      final matchStatus = status == null || user.status == status;
      return matchPhone && matchId && matchName && matchStatus;
    }).toList();
  }

  void _reset() {
    phone.clear();
    userId.clear();
    nickname.clear();
    createdRange.clear();
    setState(() => status = null);
  }

  Future<void> _createTestUser() async {
    setState(() => testLoading = true);
    try {
      final created = await widget.repository.createTestUser();
      if (!mounted) {
        return;
      }
      setState(() {
        testUsers = widget.repository.testUsers;
        testLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('测试用户已创建：${created.phone}')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => testLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(error))));
    }
  }

  Future<void> _batchDeleteTestUsers() async {
    final selectedUsers = _selectedTestUsers();
    if (selectedUsers.isEmpty) {
      return;
    }
    final previewPhones = selectedUsers
        .take(6)
        .map((user) => user.phone)
        .join('\n');
    final moreText = selectedUsers.length > 6
        ? '\n等共 ${selectedUsers.length} 个测试用户'
        : '';
    final reason = await askReason(
      context,
      title: '批量删除测试用户',
      message:
          '将删除并清理选中的 ${selectedUsers.length} 个测试用户：\n$previewPhones$moreText\n\n会清理用户、资料、验证码、邀请关系、积分/会员、订单、作品等相关测试数据，删除后不可恢复。',
      confirmLabel: '确认批量删除',
      danger: true,
    );
    if (reason == null) {
      return;
    }
    setState(() => testLoading = true);
    try {
      final result = await widget.repository.batchDeleteTestUsers(
        selectedUsers,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        testUsers = widget.repository.testUsers;
        selectedTestUserIds.removeAll(result.deletedUserIds);
        testLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已删除并清理 ${result.deletedCount} 个测试用户')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => testLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(error))));
    }
  }

  Future<void> _deleteTestUser(BackendTestUserItem user) async {
    final reason = await askReason(
      context,
      title: '删除测试用户',
      message: '手机号：${user.phone}\n昵称：${user.nickname}\n此操作会将测试账号软删除，并阻止后续登录。',
      confirmLabel: '确认删除',
      danger: true,
    );
    if (reason == null) {
      return;
    }
    setState(() => testLoading = true);
    try {
      await widget.repository.deleteTestUser(user);
      if (!mounted) {
        return;
      }
      setState(() {
        testUsers = widget.repository.testUsers;
        selectedTestUserIds.remove(user.id);
        testLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('测试用户已删除')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => testLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(error))));
    }
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已复制')));
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedTabs(
            tabs: const ['用户列表', '测试用户'],
            selected: tab,
            onChanged: (value) {
              setState(() => tab = value);
              if (value == 1 && testUsers.isEmpty && !testLoading) {
                _loadTestUsers(force: true);
              }
            },
          ),
        ),
        if (tab == 0) ...[
          FilterCard(
            title: '用户筛选',
            children: [
              FilterTextField(controller: phone, hint: '手机号'),
              FilterTextField(controller: userId, hint: '用户ID'),
              FilterTextField(controller: nickname, hint: '昵称'),
              FilterSelect<UserAccountStatus>(
                value: status,
                hint: '账号状态',
                items: enumItems({
                  null: '全部状态',
                  UserAccountStatus.normal: '正常',
                  UserAccountStatus.disabled: '禁用',
                  UserAccountStatus.deleted: '已删除',
                }),
                onChanged: (value) => setState(() => status = value),
              ),
              FilterTextField(
                controller: createdRange,
                hint: '注册时间范围',
                width: 260,
              ),
              PrimaryActionButton(
                label: '搜索',
                icon: Icons.search,
                onPressed: () => setState(() {}),
              ),
              SecondaryActionButton(label: '重置', onPressed: _reset),
            ],
          ),
          ShellCard(
            title: '用户列表',
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : widget.repository.userDataError != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ErrorBanner(message: widget.repository.userDataError!),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SecondaryActionButton(
                          label: '重新加载',
                          onPressed: _load,
                        ),
                      ),
                    ],
                  )
                : filtered.isEmpty
                ? const EmptyState(label: '暂无真实用户数据')
                : AdminDataTable(
                    minWidth: 1450,
                    columns: const [
                      '用户ID',
                      '头像',
                      '手机号',
                      '昵称',
                      '会员状态',
                      '积分余额',
                      '注册时间',
                      '最后登录时间',
                      '账号状态',
                      '操作',
                    ],
                    rows: [
                      for (final user in filtered)
                        DataRow(
                          cells: [
                            DataCell(Text(user.id)),
                            DataCell(
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: const Color(0xFFE0ECFF),
                                child: Text(
                                  user.avatarText,
                                  style: const TextStyle(
                                    color: primaryBlue,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(Text(maskPhone(user.phone))),
                            DataCell(Text(user.nickname)),
                            DataCell(
                              StatusTag(memberStatusLabel(user.memberStatus)),
                            ),
                            DataCell(Text('${user.points}')),
                            DataCell(Text(formatDate(user.registeredAt))),
                            DataCell(Text(formatDate(user.lastLoginAt))),
                            DataCell(StatusTag(userStatusLabel(user.status))),
                            actionCell([
                              iconAction(
                                Icons.visibility_outlined,
                                '查看详情',
                                () => _showDetail(user),
                              ),
                              textAction(
                                '删除',
                                () => _deleteUser(user),
                                danger: true,
                              ),
                            ]),
                          ],
                        ),
                    ],
                  ),
          ),
        ] else ...[
          ..._testUserCards(),
        ],
      ],
    );
  }

  List<Widget> _testUserCards() {
    final selectedCount = selectedTestUserIds.length;
    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          border: Border.all(color: lineColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          children: [
            Icon(Icons.science_outlined, color: primaryBlue),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                '测试用户是真实 App 用户，会生成完整手机号、邀请码、积分账户和用户资料。验证码由本地生成，可在验证码调试中查看，不会调用第三方短信。',
                style: TextStyle(
                  color: Color(0xFF475569),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
      ShellCard(
        title: '测试用户',
        trailing: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (testUsers.isNotEmpty)
              SecondaryActionButton(
                label: selectedCount == testUsers.length ? '取消全选' : '全选本页',
                icon: selectedCount == testUsers.length
                    ? Icons.check_box_outline_blank
                    : Icons.check_box_outlined,
                onPressed: testLoading ? null : _toggleAllTestUsers,
              ),
            if (selectedCount > 0)
              Text(
                '已选择 $selectedCount 个',
                style: const TextStyle(
                  color: mutedText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            if (selectedCount > 0)
              SecondaryActionButton(
                label: '清除选择',
                icon: Icons.close,
                onPressed: testLoading
                    ? null
                    : () => setState(selectedTestUserIds.clear),
              ),
            if (selectedCount > 0)
              PrimaryActionButton(
                label: '批量删除',
                icon: Icons.delete_sweep_outlined,
                danger: true,
                onPressed: testLoading ? null : _batchDeleteTestUsers,
              ),
            SecondaryActionButton(
              label: '重新加载',
              icon: Icons.refresh,
              onPressed: testLoading ? null : () => _loadTestUsers(force: true),
            ),
            PrimaryActionButton(
              label: '创建测试用户',
              icon: Icons.person_add_alt_1,
              onPressed: testLoading ? null : _createTestUser,
            ),
          ],
        ),
        child: testLoading
            ? const Center(child: CircularProgressIndicator())
            : widget.repository.testUserDataError != null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ErrorBanner(message: widget.repository.testUserDataError!),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SecondaryActionButton(
                      label: '重新加载',
                      onPressed: () => _loadTestUsers(force: true),
                    ),
                  ),
                ],
              )
            : testUsers.isEmpty
            ? const EmptyState(label: '暂无测试用户')
            : AdminDataTable(
                minWidth: 1360,
                columns: const [
                  '选择',
                  '用户ID',
                  '头像',
                  '手机号',
                  '昵称',
                  '会员状态',
                  '积分余额',
                  '注册时间',
                  '最后登录时间',
                  '账号状态',
                  '操作',
                ],
                rows: [
                  for (final user in testUsers)
                    DataRow(
                      selected: selectedTestUserIds.contains(user.id),
                      cells: [
                        DataCell(
                          Checkbox(
                            value: selectedTestUserIds.contains(user.id),
                            onChanged: testLoading
                                ? null
                                : (selected) => _toggleTestUserSelection(
                                    user.id,
                                    selected ?? false,
                                  ),
                          ),
                        ),
                        DataCell(Text(user.id)),
                        DataCell(
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: const Color(0xFFE0ECFF),
                            child: Text(
                              _testAvatarText(user),
                              style: const TextStyle(
                                color: primaryBlue,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        DataCell(SelectableText(user.phone)),
                        DataCell(Text(user.nickname)),
                        DataCell(StatusTag(_vipStatusLabel(user.vipStatus))),
                        DataCell(Text('${user.availablePoints}')),
                        DataCell(Text(formatDate(user.createdAt))),
                        DataCell(Text(formatDate(user.updatedAt))),
                        DataCell(
                          StatusTag(backendUserStatusLabel(user.status)),
                        ),
                        _testUserActionCell(user),
                      ],
                    ),
                ],
              ),
      ),
    ];
  }

  List<BackendTestUserItem> _selectedTestUsers() {
    return testUsers
        .where((user) => selectedTestUserIds.contains(user.id))
        .toList();
  }

  void _toggleTestUserSelection(String userId, bool selected) {
    setState(() {
      if (selected) {
        selectedTestUserIds.add(userId);
      } else {
        selectedTestUserIds.remove(userId);
      }
    });
  }

  void _toggleAllTestUsers() {
    setState(() {
      if (selectedTestUserIds.length == testUsers.length) {
        selectedTestUserIds.clear();
      } else {
        selectedTestUserIds
          ..clear()
          ..addAll(testUsers.map((user) => user.id));
      }
    });
  }

  String _blankAsDash(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? '-' : text;
  }

  String _latestDebugCode(BackendTestUserItem user) {
    final code = user.latestSms?.debugCode?.trim();
    return code == null || code.isEmpty ? '-' : code;
  }

  bool _hasLatestDebugCode(BackendTestUserItem user) {
    return _latestDebugCode(user) != '-';
  }

  bool _isDeleted(BackendTestUserItem user) {
    return user.status.toUpperCase() == 'DELETED';
  }

  String _testAvatarText(BackendTestUserItem user) {
    final source = user.nickname.trim().isNotEmpty ? user.nickname : user.id;
    return source.substring(0, 1);
  }

  DataCell _testUserActionCell(BackendTestUserItem user) {
    return DataCell(
      SizedBox(
        width: 184,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _compactIconAction(
              Icons.visibility_outlined,
              '查看详情',
              () => _showTestUserDetail(user),
            ),
            _compactIconAction(Icons.copy, '复制手机号', () => _copy(user.phone)),
            if (_blankAsDash(user.inviteCode) != '-')
              _compactIconAction(
                Icons.local_offer_outlined,
                '复制邀请码',
                () => _copy(user.inviteCode!.trim()),
              ),
            _compactIconAction(
              Icons.sms_outlined,
              '查看验证码',
              () => _showTestSmsDetail(user),
            ),
            if (!_isDeleted(user))
              _compactIconAction(
                Icons.delete_outline,
                '删除',
                () => _deleteTestUser(user),
                danger: true,
              ),
          ],
        ),
      ),
    );
  }

  Widget _compactIconAction(
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    bool danger = false,
  }) {
    return IconButton(
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      padding: EdgeInsets.zero,
      tooltip: tooltip,
      onPressed: onPressed,
      color: danger ? const Color(0xFFE11D48) : inkColor,
      icon: Icon(icon, size: 19),
    );
  }

  String _vipStatusLabel(String value) {
    return switch (value.toUpperCase()) {
      'ACTIVE' => '生效中',
      'EXPIRED' => '已过期',
      'NONE' => '未开通',
      '' => '-',
      _ => value,
    };
  }

  void _showTestSmsDetail(BackendTestUserItem user) {
    final sms = user.latestSms;
    if (sms == null || !_hasLatestDebugCode(user)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('该测试用户暂无本地验证码')));
      return;
    }
    showRightDrawer<void>(
      context,
      width: 560,
      child: DrawerScaffold(
        title: '最新验证码',
        subtitle: user.phone,
        footer: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _copy(user.phone),
                child: const Text('复制手机号'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => _copy(sms.debugCode!.trim()),
                child: const Text('复制验证码'),
              ),
            ),
          ],
        ),
        children: [
          DetailSection(
            title: '测试账号',
            children: [
              DetailRow('用户ID:', user.id),
              DetailRow('手机号:', user.phone),
              DetailRow('昵称:', user.nickname),
              DetailRow('邀请码:', _blankAsDash(user.inviteCode)),
            ],
          ),
          DetailSection(
            title: '验证码',
            children: [
              DetailRow('验证码:', sms.debugCode!.trim()),
              DetailRow('发送渠道:', smsProviderLabel(sms.provider)),
              DetailRow('状态:', smsStatusLabel(sms.status)),
              DetailRow('过期时间:', formatDate(sms.expiresAt)),
              DetailRow('验证时间:', formatDate(sms.verifiedAt)),
              DetailRow('创建时间:', formatDate(sms.createdAt)),
            ],
          ),
          DetailSection(
            title: '请求信息',
            children: [
              DetailRow('请求IP:', _blankAsDash(sms.requestIp)),
              DetailRow('设备ID:', _blankAsDash(sms.deviceId)),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showTestUserDetail(BackendTestUserItem testUser) async {
    final detail = await widget.repository.loadUserDetail(
      testUser.id,
      fallbackTestUser: testUser,
    );
    if (!mounted) {
      return;
    }
    if (detail == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('测试用户详情加载失败')));
      return;
    }
    _showDetail(detail, testUser: testUser, showFullPhone: true);
  }

  Future<void> _deleteUser(AdminUser user) async {
    final reason = await askReason(
      context,
      title: '确认删除用户',
      message:
          '用户ID：${user.id}\n手机号：${maskPhone(user.phone)}\n昵称：${user.nickname}\n此操作会将账号状态变为“已删除”。',
      confirmLabel: '确认删除',
      danger: true,
    );
    if (reason == null) {
      return;
    }
    widget.repository.deleteUser(user, reason);
    setState(() {});
  }

  Future<void> _disableUser(AdminUser user) async {
    final reason = await askReason(
      context,
      title: '禁用用户',
      message: '禁用后该用户无法继续登录。',
      confirmLabel: '确认禁用',
      danger: true,
    );
    if (reason == null) {
      return;
    }
    widget.repository.disableUser(user, reason);
    setState(() {});
  }

  void _showDetail(
    AdminUser user, {
    BackendTestUserItem? testUser,
    bool showFullPhone = false,
  }) {
    showRightDrawer<void>(
      context,
      width: 560,
      child: DrawerScaffold(
        title: '用户详情',
        subtitle: '查看用户的详细信息',
        children: [
          DetailSection(
            title: '基础信息',
            children: [
              DetailRow('用户ID:', user.id),
              DetailRow(
                '手机号:',
                showFullPhone ? user.phone : maskPhone(user.phone),
              ),
              DetailRow('昵称:', user.nickname),
              DetailRow(
                '账号状态:',
                userStatusLabel(user.status),
                valueWidget: StatusTag(userStatusLabel(user.status)),
              ),
            ],
          ),
          DetailSection(
            title: '会员信息',
            trailing: Wrap(
              spacing: 8,
              children: [
                OutlinedButton(onPressed: () {}, child: const Text('查看会员记录')),
                FilledButton(onPressed: () {}, child: const Text('调整会员状态')),
              ],
            ),
            children: [
              DetailRow(
                '会员状态:',
                memberStatusLabel(user.memberStatus),
                valueWidget: StatusTag(memberStatusLabel(user.memberStatus)),
              ),
              DetailRow('会员套餐:', user.memberPackage),
              DetailRow('到期时间:', formatShortDate(user.memberEndAt)),
            ],
          ),
          DetailSection(
            title: '积分信息',
            children: [DetailRow('当前积分:', '${user.points}')],
          ),
          DetailSection(
            title: '订单信息',
            children: [
              DetailRow('订单数:', '${user.orderCount}'),
              DetailRow('订单金额:', moneyFromCents(user.orderAmountCents)),
            ],
          ),
          DetailSection(
            title: '登录信息',
            children: [
              DetailRow('最后登录:', formatDate(user.lastLoginAt)),
              DetailRow('登录IP:', user.loginIp),
            ],
          ),
          DetailSection(
            title: '邀请关系',
            children: [
              DetailRow(
                '直接邀请人:',
                _inviteUserLabel(user.inviteRelation?.directInviter),
              ),
              DetailRow(
                '二级代理:',
                user.inviteRelation?.secondLevelEnabled == true ? '已开启' : '未开启',
                valueWidget: StatusTag(
                  user.inviteRelation?.secondLevelEnabled == true
                      ? '已开启'
                      : '未开启',
                ),
              ),
              if (user.inviteRelation?.secondLevelEnabled == true)
                DetailRow(
                  '间接邀请人:',
                  _inviteUserLabel(user.inviteRelation?.indirectInviter),
                ),
            ],
          ),
          if (testUser != null)
            DetailSection(
              title: '测试信息',
              children: [
                DetailRow('邀请码:', _blankAsDash(testUser.inviteCode)),
                DetailRow('最新验证码:', _latestDebugCode(testUser)),
                DetailRow(
                  '验证码渠道:',
                  testUser.latestSms == null
                      ? '-'
                      : smsProviderLabel(testUser.latestSms!.provider),
                ),
              ],
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              border: Border.all(color: const Color(0xFFFECACA)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '危险操作区',
                  style: TextStyle(
                    color: Color(0xFFB91C1C),
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _disableUser(user);
                      },
                      child: const Text('禁用用户'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _deleteUser(user);
                      },
                      child: const Text('删除用户'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _inviteUserLabel(BackendInviteUserSummary? user) {
    if (user == null || user.userId.isEmpty) {
      return '-';
    }
    final nickname = _blankAsDash(user.nickname);
    final phone = _blankAsDash(user.phone);
    return '$nickname / $phone / ID ${user.userId}';
  }
}
