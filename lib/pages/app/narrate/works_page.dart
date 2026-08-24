import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../core/formatters.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../page_helpers.dart';

class WorksPage extends StatefulWidget {
  const WorksPage({super.key, required this.repository, this.onNavigate});

  final AdminRepository repository;
  final ValueChanged<AdminSection>? onNavigate;

  @override
  State<WorksPage> createState() => _WorksPageState();
}

class _WorksPageState extends State<WorksPage> {
  final userId = TextEditingController();
  final phone = TextEditingController();
  final nickname = TextEditingController();
  final workId = TextEditingController();
  final title = TextEditingController();
  final createdFrom = TextEditingController();
  final createdTo = TextEditingController();
  final userWorkId = TextEditingController();
  final userWorkTitle = TextEditingController();
  final userCreatedFrom = TextEditingController();
  final userCreatedTo = TextEditingController();
  String? workType;
  String? status;
  bool? memberWork;
  String? userWorkType;
  String? userStatus;
  bool loading = true;
  bool detailModeLoading = false;
  List<WorkItem> works = [];
  List<WorkItem> userWorks = [];
  WorkUserOverview? userOverview;
  String? selectedUserId;

  bool get _isCatsinger =>
      widget.repository.selectedAppCode.trim().toLowerCase() == 'catsinger';

  @override
  void initState() {
    super.initState();
    _loadDynamic();
  }

  @override
  void dispose() {
    userId.dispose();
    phone.dispose();
    nickname.dispose();
    workId.dispose();
    title.dispose();
    createdFrom.dispose();
    createdTo.dispose();
    userWorkId.dispose();
    userWorkTitle.dispose();
    userCreatedFrom.dispose();
    userCreatedTo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (selectedUserId != null) {
      return _userDetailView();
    }
    return _dynamicView();
  }

  Widget _dynamicView() {
    final overview = widget.repository.workOverview;
    return PageBody(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 72) / 4;
            return Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                _MetricCard(
                  width: width,
                  label: '今日新增作品',
                  value: '${overview.todayNewWorks}',
                  icon: Icons.add,
                  color: primaryBlue,
                ),
                _MetricCard(
                  width: width,
                  label: '今日创作用户',
                  value: '${overview.todayCreatorCount}',
                  icon: Icons.group_outlined,
                  color: const Color(0xFF16A34A),
                ),
                _MetricCard(
                  width: width,
                  label: '待审核作品',
                  value: '${overview.pendingReviewWorks}',
                  icon: Icons.visibility_outlined,
                  color: const Color(0xFFF97316),
                ),
                _MetricCard(
                  width: width,
                  label: '异常作品',
                  value: '${overview.abnormalWorks}',
                  icon: Icons.warning_amber_outlined,
                  color: const Color(0xFFE11D48),
                ),
              ],
            );
          },
        ),
        FilterCard(
          title: '作品筛选',
          children: [
            FilterTextField(controller: userId, hint: '用户ID'),
            FilterTextField(controller: phone, hint: '手机号'),
            FilterTextField(controller: nickname, hint: '昵称'),
            FilterTextField(controller: workId, hint: '作品ID'),
            FilterTextField(controller: title, hint: '作品标题'),
            FilterSelect<String>(
              value: workType,
              hint: '作品类型',
              items: _workTypeItems(widget.repository.selectedAppCode),
              onChanged: (value) => setState(() => workType = value),
            ),
            FilterSelect<String>(
              value: status,
              hint: '作品状态',
              items: _workStatusItems(),
              onChanged: (value) => setState(() => status = value),
            ),
            if (!_isCatsinger)
              FilterSelect<bool>(
                value: memberWork,
                hint: '是否会员作品',
                items: const [
                  DropdownMenuItem<bool?>(value: null, child: Text('全部')),
                  DropdownMenuItem<bool?>(value: true, child: Text('会员作品')),
                  DropdownMenuItem<bool?>(value: false, child: Text('普通作品')),
                ],
                onChanged: (value) => setState(() => memberWork = value),
              ),
            FilterTextField(controller: createdFrom, hint: '开始时间', width: 220),
            FilterTextField(controller: createdTo, hint: '结束时间', width: 220),
            PrimaryActionButton(
              label: '搜索',
              icon: Icons.search,
              onPressed: _loadDynamic,
            ),
            SecondaryActionButton(label: '重置', onPressed: _resetDynamic),
          ],
        ),
        ShellCard(
          title: '作品动态列表',
          child: _tableState(
            loading: loading,
            emptyLabel: '暂无真实作品数据',
            child: AdminDataTable(
              minWidth: 1680,
              columns: const [
                '作品ID',
                '封面',
                '作品标题',
                '类型',
                '用户信息',
                '手机号',
                '会员',
                '状态',
                '创建时间',
                '更新时间',
                '操作',
              ],
              rows: [for (final work in works) _dynamicRow(work)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _userDetailView() {
    final overview = userOverview;
    return PageBody(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => selectedUserId = null),
            icon: const Icon(Icons.arrow_back),
            label: const Text('返回作品列表'),
          ),
        ),
        if (detailModeLoading || overview == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          _UserInfoCard(
            overview: overview,
            onUsers: () => widget.onNavigate?.call(AdminSection.users),
            onOrders: () => widget.onNavigate?.call(AdminSection.orders),
            onPoints: () => widget.onNavigate?.call(AdminSection.points),
            onMembers: () => widget.onNavigate?.call(AdminSection.members),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 96) / 5;
              return Wrap(
                spacing: 24,
                runSpacing: 16,
                children: [
                  _MetricCard(
                    width: width,
                    label: '作品总数',
                    value: '${overview.stats.totalWorks}',
                    icon: Icons.folder_outlined,
                    color: inkColor,
                  ),
                  _MetricCard(
                    width: width,
                    label: '正常作品',
                    value: '${overview.stats.normalWorks}',
                    icon: Icons.check_circle_outline,
                    color: const Color(0xFF16A34A),
                  ),
                  _MetricCard(
                    width: width,
                    label: '隐藏作品',
                    value: '${overview.stats.hiddenWorks}',
                    icon: Icons.visibility_off_outlined,
                    color: const Color(0xFF9333EA),
                  ),
                  _MetricCard(
                    width: width,
                    label: '已删除作品',
                    value: '${overview.stats.deletedWorks}',
                    icon: Icons.delete_outline,
                    color: const Color(0xFFE11D48),
                  ),
                  _MetricCard(
                    width: width,
                    label: '最近创作时间',
                    value: formatShortDate(overview.stats.latestCreatedAt),
                    icon: Icons.schedule,
                    color: primaryBlue,
                  ),
                ],
              );
            },
          ),
          FilterCard(
            title: '作品筛选',
            children: [
              FilterTextField(controller: userWorkId, hint: '作品ID'),
              FilterTextField(controller: userWorkTitle, hint: '作品标题'),
              FilterSelect<String>(
                value: userWorkType,
                hint: '作品类型',
                items: _workTypeItems(widget.repository.selectedAppCode),
                onChanged: (value) => setState(() => userWorkType = value),
              ),
              FilterSelect<String>(
                value: userStatus,
                hint: '作品状态',
                items: _workStatusItems(),
                onChanged: (value) => setState(() => userStatus = value),
              ),
              FilterTextField(controller: userCreatedFrom, hint: '开始时间'),
              FilterTextField(controller: userCreatedTo, hint: '结束时间'),
              PrimaryActionButton(
                label: '搜索',
                icon: Icons.search,
                onPressed: _reloadUserWorks,
              ),
              SecondaryActionButton(label: '重置', onPressed: _resetUserWorks),
            ],
          ),
          ShellCard(
            title: '作品列表（共 ${userWorks.length} 件）',
            child: _tableState(
              loading: detailModeLoading,
              emptyLabel: '该用户暂无作品',
              child: AdminDataTable(
                minWidth: 1380,
                columns: const [
                  '作品ID',
                  '封面',
                  '作品标题',
                  '类型',
                  '状态',
                  '创建时间',
                  '更新时间',
                  '可见状态',
                  '操作',
                ],
                rows: [for (final work in userWorks) _userWorkRow(work)],
              ),
            ),
          ),
        ],
      ],
    );
  }

  DataRow _dynamicRow(WorkItem work) {
    return DataRow(
      cells: [
        DataCell(Text(work.id)),
        DataCell(_WorkThumb(work: work)),
        DataCell(SizedBox(width: 190, child: Text(work.title))),
        DataCell(StatusTag(workTypeLabel(work.workType), color: primaryBlue)),
        DataCell(_UserCell(user: work.user)),
        DataCell(Text(maskPhone(work.phone))),
        DataCell(
          work.memberWork || work.memberStatus != MemberStatus.none
              ? const Icon(Icons.workspace_premium, color: Color(0xFFF59E0B))
              : const Text('-'),
        ),
        DataCell(StatusTag(work.statusLabel)),
        DataCell(Text(formatDate(work.createdAt))),
        DataCell(Text(formatDate(work.updatedAt))),
        actionCell([
          iconAction(
            Icons.visibility_outlined,
            '查看作品',
            () => _showDetail(work),
          ),
          iconAction(
            Icons.group_outlined,
            '查看该用户全部作品',
            () => _openUserWorks(work.user.userId),
          ),
          _reviewAction(work),
          _visibilityAction(work),
          iconAction(
            Icons.delete_outline,
            '删除作品',
            () => _confirmAction(work, 'delete'),
            danger: true,
          ),
        ]),
      ],
    );
  }

  DataRow _userWorkRow(WorkItem work) {
    return DataRow(
      cells: [
        DataCell(Text(work.id)),
        DataCell(_WorkThumb(work: work)),
        DataCell(SizedBox(width: 220, child: Text(work.title))),
        DataCell(StatusTag(workTypeLabel(work.workType), color: primaryBlue)),
        DataCell(StatusTag(work.statusLabel)),
        DataCell(Text(formatDate(work.createdAt))),
        DataCell(Text(formatDate(work.updatedAt))),
        DataCell(
          StatusTag(
            work.visible ? '可见' : '不可见',
            color: work.visible ? const Color(0xFF16A34A) : mutedText,
          ),
        ),
        actionCell([
          iconAction(
            Icons.visibility_outlined,
            '查看详情',
            () => _showDetail(work),
          ),
          _reviewAction(work),
          _visibilityAction(work),
          iconAction(
            Icons.delete_outline,
            '删除',
            () => _confirmAction(work, 'delete'),
            danger: true,
          ),
        ]),
      ],
    );
  }

  Widget _visibilityAction(WorkItem work) {
    final restore = work.status == 'HIDDEN' || work.status == 'DELETED';
    return iconAction(
      restore ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      restore ? '恢复作品' : '隐藏作品',
      () => _confirmAction(work, restore ? 'restore' : 'hide'),
      danger: !restore,
    );
  }

  Widget _reviewAction(WorkItem work) {
    if (work.status == 'PENDING_REVIEW' || work.status == 'REJECTED') {
      return iconAction(
        Icons.check_circle_outline,
        '审核通过',
        () => _confirmAction(work, 'approve'),
      );
    }
    if (work.status == 'APPROVED' || work.status == 'ACTIVE') {
      return iconAction(
        Icons.cancel_outlined,
        '审核驳回',
        () => _confirmAction(work, 'reject'),
        danger: true,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _tableState({
    required bool loading,
    required String emptyLabel,
    required Widget child,
  }) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.repository.workDataError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorBanner(message: widget.repository.workDataError!),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryActionButton(
              label: '重新加载',
              onPressed: selectedUserId == null
                  ? _loadDynamic
                  : _reloadUserWorks,
            ),
          ),
        ],
      );
    }
    final isEmpty = selectedUserId == null ? works.isEmpty : userWorks.isEmpty;
    if (isEmpty) {
      return EmptyState(label: emptyLabel);
    }
    return child;
  }

  Future<void> _loadDynamic() async {
    setState(() => loading = true);
    final result = await widget.repository.loadWorks(
      userId: userId.text,
      phone: phone.text,
      nickname: nickname.text,
      workId: workId.text,
      title: title.text,
      workType: workType,
      status: status,
      createdFrom: createdFrom.text,
      createdTo: createdTo.text,
      memberWork: memberWork,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      works = result;
      loading = false;
    });
  }

  Future<void> _openUserWorks(String id) async {
    setState(() {
      selectedUserId = id;
      detailModeLoading = true;
    });
    await _reloadUserWorks();
  }

  Future<void> _reloadUserWorks() async {
    final id = selectedUserId;
    if (id == null) {
      return;
    }
    setState(() => detailModeLoading = true);
    try {
      final overview = await widget.repository.loadWorkUserOverview(id);
      final result = await widget.repository.loadWorks(
        userId: id,
        workId: userWorkId.text,
        title: userWorkTitle.text,
        workType: userWorkType,
        status: userStatus,
        createdFrom: userCreatedFrom.text,
        createdTo: userCreatedTo.text,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        userOverview = overview;
        userWorks = result;
        detailModeLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        widget.repository.workDataError = readableError(error);
        userWorks = [];
        detailModeLoading = false;
      });
    }
  }

  void _resetDynamic() {
    userId.clear();
    phone.clear();
    nickname.clear();
    workId.clear();
    title.clear();
    createdFrom.clear();
    createdTo.clear();
    setState(() {
      workType = null;
      status = null;
      memberWork = null;
    });
    _loadDynamic();
  }

  void _resetUserWorks() {
    userWorkId.clear();
    userWorkTitle.clear();
    userCreatedFrom.clear();
    userCreatedTo.clear();
    setState(() {
      userWorkType = null;
      userStatus = null;
    });
    _reloadUserWorks();
  }

  Future<void> _showDetail(WorkItem work) async {
    WorkDetail detail;
    try {
      detail = await widget.repository.loadWorkDetail(work.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(error))));
      }
      return;
    }
    if (!mounted) {
      return;
    }
    showRightDrawer<void>(
      context,
      width: 620,
      child: DrawerScaffold(
        title: '作品详情',
        subtitle: detail.work.title,
        children: [
          DetailSection(
            title: '作品基础信息',
            children: [
              DetailRow('作品ID:', detail.work.id),
              DetailRow('作品标题:', detail.work.title),
              DetailRow('作品类型:', workTypeLabel(detail.work.workType)),
              DetailRow(
                '作品状态:',
                detail.work.statusLabel,
                valueWidget: StatusTag(detail.work.statusLabel),
              ),
              DetailRow('创建时间:', formatDate(detail.work.createdAt)),
              DetailRow('更新时间:', formatDate(detail.work.updatedAt)),
            ],
          ),
          DetailSection(
            title: '用户信息',
            children: [
              DetailRow('用户ID:', detail.user.userId),
              DetailRow('手机号:', maskPhone(detail.user.phone)),
              DetailRow('昵称:', detail.user.nickname),
              DetailRow(
                '会员状态:',
                memberStatusLabel(detail.user.memberStatus),
                valueWidget: StatusTag(
                  memberStatusLabel(detail.user.memberStatus),
                ),
              ),
            ],
          ),
          DetailSection(
            title: '作品内容',
            children: [
              _WorkPreview(content: detail.content),
              if (detail.content.mediaUrl?.trim().isNotEmpty == true)
                DetailRow('媒体地址:', detail.content.mediaUrl!),
              if (detail.content.durationMs != null)
                DetailRow('时长:', _formatDuration(detail.content.durationMs!)),
              if (detail.content.styleTags.isNotEmpty)
                DetailRow('曲风:', detail.content.styleTags.join(' / ')),
              if (detail.content.prompt?.trim().isNotEmpty == true)
                DetailRow('提示词:', detail.content.prompt!),
              if (detail.content.lyrics?.trim().isNotEmpty == true)
                DetailRow('歌词:', detail.content.lyrics!),
              if (detail.content.failureReason?.trim().isNotEmpty == true)
                DetailRow('原因:', detail.content.failureReason!),
            ],
          ),
          DetailSection(
            title: '调试信息',
            children: [
              DetailRow('AppCode:', detail.debug.appCode ?? '-'),
              DetailRow('Provider:', detail.debug.provider ?? '-'),
              DetailRow('媒体ID:', detail.debug.providerMediaId ?? '-'),
              DetailRow('任务ID:', detail.debug.generationTaskId ?? '-'),
              DetailRow('过期时间:', formatDate(detail.debug.expiredAt)),
              DetailRow('后台操作:', formatDate(detail.debug.adminUpdatedAt)),
            ],
          ),
          DetailSection(
            title: '操作记录',
            children: detail.operationLogs.isEmpty
                ? [const Text('暂无操作记录', style: TextStyle(color: mutedText))]
                : [
                    for (final log in detail.operationLogs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          '${formatDate(log.createdAt)} ${log.operator} ${log.operation}：${log.beforeStatus} -> ${log.afterStatus}\n原因：${log.reason}',
                          style: const TextStyle(height: 1.5),
                        ),
                      ),
                  ],
          ),
          _DangerZone(
            work: detail.work,
            onAction: (action) {
              Navigator.of(context).pop();
              _confirmAction(work, action);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAction(WorkItem work, String action) async {
    final actionLabel = _actionLabel(action);
    final reason = await askReason(
      context,
      title: actionLabel,
      message:
          '作品ID：${work.id}\n作品标题：${work.title}\n所属用户：${work.user.nickname}（${work.user.userId}）\n请填写操作原因。',
      confirmLabel: '确认$actionLabel',
      danger: action == 'reject' || action == 'hide' || action == 'delete',
    );
    if (reason == null) {
      return;
    }
    try {
      setState(() {
        loading = selectedUserId == null;
        detailModeLoading = selectedUserId != null;
      });
      await widget.repository.updateWorkStatus(
        work: work,
        action: action,
        reason: reason,
      );
      if (selectedUserId == null) {
        await _loadDynamic();
      } else {
        await _reloadUserWorks();
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$actionLabel 已完成')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(error))));
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          detailModeLoading = false;
        });
      }
    }
  }

  String _actionLabel(String action) {
    return switch (action) {
      'approve' => '审核通过',
      'reject' => '审核驳回',
      'hide' => '隐藏作品',
      'restore' => '恢复作品',
      'delete' => '删除作品',
      _ => action,
    };
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width.clamp(220, 460),
      height: 124,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: mutedText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: inkColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserInfoCard extends StatelessWidget {
  const _UserInfoCard({
    required this.overview,
    required this.onUsers,
    required this.onOrders,
    required this.onPoints,
    required this.onMembers,
  });

  final WorkUserOverview overview;
  final VoidCallback onUsers;
  final VoidCallback onOrders;
  final VoidCallback onPoints;
  final VoidCallback onMembers;

  @override
  Widget build(BuildContext context) {
    final user = overview.user;
    return ShellCard(
      title: '用户信息',
      trailing: Wrap(
        spacing: 10,
        children: [
          OutlinedButton.icon(
            onPressed: onUsers,
            icon: const Icon(Icons.account_circle_outlined),
            label: const Text('用户详情'),
          ),
          OutlinedButton.icon(
            onPressed: onOrders,
            icon: const Icon(Icons.shopping_cart_outlined),
            label: const Text('查看订单'),
          ),
          OutlinedButton.icon(
            onPressed: onPoints,
            icon: const Icon(Icons.control_point_duplicate),
            label: const Text('查看积分'),
          ),
          OutlinedButton.icon(
            onPressed: onMembers,
            icon: const Icon(Icons.workspace_premium_outlined),
            label: const Text('查看会员'),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: const Color(0xFFE0ECFF),
            child: Text(
              user.avatarText,
              style: const TextStyle(
                color: primaryBlue,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Wrap(
              spacing: 36,
              runSpacing: 12,
              children: [
                _InfoPair('昵称', user.nickname),
                _InfoPair('用户ID', user.userId),
                _InfoPair('手机号', maskPhone(user.phone)),
                _InfoPair('注册时间', formatDate(user.registeredAt)),
                _InfoPair('最后登录', formatDate(user.lastLoginAt)),
                _InfoPair(
                  '会员状态',
                  memberStatusLabel(user.memberStatus),
                  tag: true,
                ),
                _InfoPair(
                  '账号状态',
                  userStatusLabel(user.accountStatus),
                  tag: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPair extends StatelessWidget {
  const _InfoPair(this.label, this.value, {this.tag = false});

  final String label;
  final String value;
  final bool tag;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: mutedText)),
          const SizedBox(height: 4),
          tag
              ? StatusTag(value)
              : Text(
                  value,
                  style: const TextStyle(
                    color: inkColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ],
      ),
    );
  }
}

class _UserCell extends StatelessWidget {
  const _UserCell({required this.user});

  final WorkUserInfo user;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: const Color(0xFFE0ECFF),
            child: Text(
              user.avatarText,
              style: const TextStyle(
                color: primaryBlue,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                Text(
                  user.userId,
                  style: const TextStyle(color: mutedText, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkThumb extends StatelessWidget {
  const _WorkThumb({required this.work});

  final WorkItem work;

  @override
  Widget build(BuildContext context) {
    final color = _typeColor(work.workType);
    return Container(
      width: 48,
      height: 48,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: work.coverUrl != null && work.coverUrl!.startsWith('http')
          ? Image.network(
              work.coverUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Icon(_typeIcon(work.workType), color: color),
            )
          : Icon(_typeIcon(work.workType), color: color),
    );
  }
}

class _WorkPreview extends StatelessWidget {
  const _WorkPreview({required this.content});

  final WorkContentPreview content;

  @override
  Widget build(BuildContext context) {
    final color = _typeColor(content.workType);
    if (content.workType == 'TEXT') {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: lineColor),
        ),
        child: SelectableText(content.summary),
      );
    }
    return Container(
      height: 150,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_typeIcon(content.workType), color: color, size: 42),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  workTypeLabel(content.workType),
                  style: const TextStyle(
                    color: inkColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(content.summary, style: const TextStyle(color: mutedText)),
                if (content.fileName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    content.fileName!,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DangerZone extends StatelessWidget {
  const _DangerZone({required this.work, required this.onAction});

  final WorkItem work;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final restore = work.status == 'HIDDEN' || work.status == 'DELETED';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFECACA)),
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
              if (work.status == 'PENDING_REVIEW' || work.status == 'REJECTED')
                FilledButton(
                  onPressed: () => onAction('approve'),
                  child: const Text('审核通过'),
                ),
              if (work.status == 'APPROVED' || work.status == 'ACTIVE')
                OutlinedButton(
                  onPressed: () => onAction('reject'),
                  child: const Text('审核驳回'),
                ),
              OutlinedButton(
                onPressed: () => onAction(restore ? 'restore' : 'hide'),
                child: Text(restore ? '恢复作品' : '隐藏作品'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE11D48),
                ),
                onPressed: () => onAction('delete'),
                child: const Text('删除作品'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<DropdownMenuItem<String?>> _workTypeItems(String appCode) {
  if (appCode.trim().toLowerCase() == 'catsinger') {
    return const [
      DropdownMenuItem<String?>(value: null, child: Text('全部类型')),
      DropdownMenuItem<String?>(value: 'AUDIO', child: Text('歌曲')),
    ];
  }
  return const [
    DropdownMenuItem<String?>(value: null, child: Text('全部类型')),
    DropdownMenuItem<String?>(value: 'IMAGE', child: Text('图片')),
    DropdownMenuItem<String?>(value: 'TEXT', child: Text('文本')),
    DropdownMenuItem<String?>(value: 'AUDIO', child: Text('音频')),
    DropdownMenuItem<String?>(value: 'VIDEO', child: Text('视频')),
    DropdownMenuItem<String?>(value: 'FILE', child: Text('文件')),
  ];
}

List<DropdownMenuItem<String?>> _workStatusItems() {
  return const [
    DropdownMenuItem<String?>(value: null, child: Text('全部状态')),
    DropdownMenuItem<String?>(value: 'APPROVED', child: Text('已通过')),
    DropdownMenuItem<String?>(value: 'PENDING_REVIEW', child: Text('待审核')),
    DropdownMenuItem<String?>(value: 'REJECTED', child: Text('审核不通过')),
    DropdownMenuItem<String?>(value: 'HIDDEN', child: Text('已隐藏')),
    DropdownMenuItem<String?>(value: 'DELETED', child: Text('已删除')),
    DropdownMenuItem<String?>(value: 'FAILED', child: Text('异常')),
  ];
}

String workTypeLabel(String type) {
  return switch (type) {
    'IMAGE' => '图片',
    'TEXT' => '文本',
    'AUDIO' => '音频/歌曲',
    'VIDEO' => '视频',
    'FILE' => '文件',
    _ => type,
  };
}

String _formatDuration(int durationMs) {
  if (durationMs <= 0) {
    return '-';
  }
  final seconds = (durationMs / 1000).round();
  final minutes = seconds ~/ 60;
  final restSeconds = seconds % 60;
  return '$minutes:${restSeconds.toString().padLeft(2, '0')}';
}

IconData _typeIcon(String type) {
  return switch (type) {
    'IMAGE' => Icons.image_outlined,
    'TEXT' => Icons.description_outlined,
    'AUDIO' => Icons.music_note_outlined,
    'VIDEO' => Icons.videocam_outlined,
    'FILE' => Icons.insert_drive_file_outlined,
    _ => Icons.palette_outlined,
  };
}

Color _typeColor(String type) {
  return switch (type) {
    'TEXT' => const Color(0xFF16A34A),
    'AUDIO' => const Color(0xFFD97706),
    'VIDEO' => const Color(0xFF9333EA),
    'FILE' => const Color(0xFF64748B),
    _ => primaryBlue,
  };
}
