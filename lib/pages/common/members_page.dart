import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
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
  int tab = 0;
  final phone = TextEditingController();
  final userId = TextEditingController();
  final expires = TextEditingController();
  MemberStatus? status;
  String? packageName;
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
    expires.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    await Future.wait([
      widget.repository.loadUsers(),
      widget.repository.loadMemberPackages(),
    ]);
    if (!mounted) {
      return;
    }
    setState(() => loading = false);
  }

  List<MemberUser> get filtered {
    return widget.repository.members.where((member) {
      final matchPhone =
          phone.text.trim().isEmpty || member.phone.contains(phone.text.trim());
      final matchId =
          userId.text.trim().isEmpty ||
          member.userId.contains(userId.text.trim());
      final matchStatus = status == null || member.status == status;
      final matchPackage =
          packageName == null ||
          packageName!.isEmpty ||
          member.packageName == packageName;
      return matchPhone && matchId && matchStatus && matchPackage;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        SegmentedTabs(
          tabs: const ['会员用户', '会员套餐'],
          selected: tab,
          onChanged: (value) => setState(() => tab = value),
        ),
        if (tab == 0) _memberUsers() else _packages(),
      ],
    );
  }

  Widget _memberUsers() {
    return Column(
      children: [
        FilterCard(
          title: '会员筛选',
          children: [
            FilterTextField(controller: phone, hint: '手机号'),
            FilterTextField(controller: userId, hint: '用户ID'),
            FilterSelect<MemberStatus>(
              value: status,
              hint: '会员状态',
              items: enumItems({
                null: '全部状态',
                MemberStatus.none: '未开通',
                MemberStatus.active: '生效中',
                MemberStatus.expiring: '即将到期',
                MemberStatus.expired: '已过期',
                MemberStatus.cancelled: '已取消',
                MemberStatus.paused: '已暂停',
              }),
              onChanged: (value) => setState(() => status = value),
            ),
            FilterSelect<String>(
              value: packageName,
              hint: '会员套餐',
              items: [
                const DropdownMenuItem(value: null, child: Text('全部套餐')),
                for (final item in widget.repository.memberPackages)
                  DropdownMenuItem(value: item.name, child: Text(item.name)),
              ],
              onChanged: (value) => setState(() => packageName = value),
            ),
            FilterTextField(controller: expires, hint: '到期时间'),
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
                expires.clear();
                setState(() {
                  status = null;
                  packageName = null;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '会员用户列表',
          child: _dataState(
            emptyLabel: '暂无真实会员用户数据',
            child: AdminDataTable(
              minWidth: 1180,
              columns: const [
                '用户ID',
                '手机号',
                '昵称',
                '会员套餐',
                '会员状态',
                '开通时间',
                '到期时间',
                '来源',
                '操作',
              ],
              rows: [
                for (final member in filtered)
                  DataRow(
                    cells: [
                      DataCell(Text(member.userId)),
                      DataCell(Text(maskPhone(member.phone))),
                      DataCell(Text(member.nickname)),
                      DataCell(Text(member.packageName)),
                      DataCell(StatusTag(memberStatusLabel(member.status))),
                      DataCell(Text(formatShortDate(member.openedAt))),
                      DataCell(Text(formatShortDate(member.expiresAt))),
                      DataCell(StatusTag(member.source)),
                      actionCell([
                        textAction('调整会员', () => _showAdjustDialog(member)),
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

  Widget _packages() {
    return ShellCard(
      title: '会员套餐',
      child: _dataState(
        emptyLabel: '暂无真实会员套餐数据',
        child: AdminDataTable(
          minWidth: 860,
          columns: const ['套餐名称', '时长', '价格', '状态', '操作'],
          rows: [
            for (final item in widget.repository.memberPackages)
              DataRow(
                cells: [
                  DataCell(Text(item.name)),
                  DataCell(Text(item.duration)),
                  DataCell(Text(moneyFromCents(item.priceCents))),
                  DataCell(StatusTag(item.status)),
                  actionCell([
                    textAction('编辑', () {}),
                    textAction('下架', () {}),
                  ]),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _dataState({required String emptyLabel, required Widget child}) {
    if (loading || widget.repository.userDataLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (tab == 0 && widget.repository.userDataError != null) {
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
    if ((tab == 0 && filtered.isEmpty) ||
        (tab == 1 && widget.repository.memberPackages.isEmpty)) {
      return EmptyState(label: emptyLabel);
    }
    return child;
  }

  Future<void> _showAdjustDialog(MemberUser member) async {
    final reason = TextEditingController();
    var type = '延长会员';
    var nextStatus = member.status;
    final packageOptions = {
      member.packageName,
      for (final item in widget.repository.memberPackages) item.name,
    }.where((value) => value.isNotEmpty && value != '-').toList();
    String? nextPackage = packageOptions.contains(member.packageName)
        ? member.packageName
        : packageOptions.firstOrNull;
    var expiresText = formatShortDate(member.expiresAt);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('调整会员状态'),
              content: SizedBox(
                width: 560,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '用户ID：${member.userId}\n手机号：${maskPhone(member.phone)}\n当前会员状态：${memberStatusLabel(member.status)}\n当前套餐：${member.packageName}\n当前到期时间：${formatShortDate(member.expiresAt)}',
                      style: const TextStyle(color: mutedText, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: '调整类型'),
                      items:
                          const [
                                '开通会员',
                                '延长会员',
                                '缩短会员',
                                '暂停会员',
                                '恢复会员',
                                '取消会员',
                                '修改到期时间',
                              ]
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          type = value ?? type;
                          if (type == '暂停会员') nextStatus = MemberStatus.paused;
                          if (type == '恢复会员' || type == '开通会员') {
                            nextStatus = MemberStatus.active;
                          }
                          if (type == '取消会员') {
                            nextStatus = MemberStatus.cancelled;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<MemberStatus>(
                      initialValue: nextStatus,
                      decoration: const InputDecoration(labelText: '调整后状态'),
                      items: MemberStatus.values
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(memberStatusLabel(value)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => nextStatus = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: nextPackage,
                      decoration: const InputDecoration(labelText: '会员套餐'),
                      items: packageOptions
                          .map(
                            (name) => DropdownMenuItem(
                              value: name,
                              child: Text(name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => nextPackage = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: expiresText,
                      decoration: const InputDecoration(labelText: '到期时间'),
                      onChanged: (value) => expiresText = value,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reason,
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
                    if (reason.text.trim().isEmpty) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('请填写调整原因')));
                      return;
                    }
                    Navigator.of(context).pop(true);
                  },
                  child: const Text('确认更新'),
                ),
              ],
            );
          },
        );
      },
    );
    if (result == true) {
      widget.repository.adjustMember(
        member: member,
        type: type,
        status: nextStatus,
        packageName: nextPackage ?? member.packageName,
        expiresAt: DateTime.tryParse(expiresText.replaceAll('/', '-')),
        reason: reason.text.trim(),
      );
      setState(() {});
    }
    reason.dispose();
  }
}
