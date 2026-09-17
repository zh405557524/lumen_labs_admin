import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class SystemPage extends StatefulWidget {
  const SystemPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<SystemPage> createState() => _SystemPageState();
}

class _SystemPageState extends State<SystemPage>
    with SingleTickerProviderStateMixin {
  late final TabController tabController;
  List<AdminConfigItem> configs = [];
  List<AdminRoleRecord> roles = [];
  PageResult<AdminAuditLogRecord>? audits;
  final auditKeyword = TextEditingController();
  final auditAdmin = TextEditingController();
  String? error;
  bool loading = true;
  bool submitting = false;
  int auditPage = 1;

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    tabController.dispose();
    auditKeyword.dispose();
    auditAdmin.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final values = await Future.wait<dynamic>([
        widget.repository.api.configs(),
        widget.repository.api.auditLogs(
          page: auditPage,
          pageSize: 20,
          module: auditKeyword.text.trim(),
          adminUsername: auditAdmin.text.trim(),
        ),
      ]);
      if (!mounted) return;
      setState(() {
        configs = values[0] as List<AdminConfigItem>;
        audits = values[1] as PageResult<AdminAuditLogRecord>;
      });
      if (widget.repository.isSuperAdmin) {
        final loadedRoles = await widget.repository.api.roles();
        if (mounted) setState(() => roles = loadedRoles);
      } else if (mounted) {
        setState(() => roles = []);
      }
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _editConfig(AdminConfigItem config) async {
    final controller = TextEditingController(
      text: _formatJson(config.configValueJson),
    );
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('编辑配置 · ${config.configKey}'),
        content: SizedBox(
          width: 700,
          child: TextField(
            controller: controller,
            minLines: 14,
            maxLines: 24,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'JSON 配置值',
              alignLabelWithHint: true,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              try {
                controller.text = const JsonEncoder.withIndent(
                  '  ',
                ).convert(jsonDecode(controller.text));
              } catch (_) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('JSON 格式无效')));
              }
            },
            child: const Text('格式化'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              try {
                final normalized = jsonEncode(jsonDecode(controller.text));
                Navigator.of(context).pop(normalized);
              } catch (_) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('JSON 格式无效，无法保存')));
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || submitting) return;
    await _submit(() async {
      await widget.repository.api.upsertConfig(
        configKey: config.configKey,
        configValueJson: value,
      );
      await _load();
    }, '配置已保存');
  }

  Future<void> _editRole(AdminRoleRecord role) async {
    if (!widget.repository.isSuperAdmin || role.superAdmin) return;
    final controller = TextEditingController(text: role.permissions.join('\n'));
    final permissions = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('角色权限 · ${role.roleName}'),
        content: SizedBox(
          width: 580,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '每行一个权限编码。修改后将影响该角色全部管理员；最终权限仍由服务端校验。',
                style: TextStyle(color: mutedText),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                minLines: 10,
                maxLines: 16,
                style: const TextStyle(fontFamily: 'monospace'),
                decoration: const InputDecoration(labelText: '权限编码'),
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
            onPressed: () => Navigator.of(context).pop(
              controller.text
                  .split(RegExp(r'[\n,，]'))
                  .map((item) => item.trim())
                  .where((item) => item.isNotEmpty)
                  .toSet()
                  .toList(),
            ),
            child: const Text('确认修改'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (permissions == null || submitting) return;
    await _submit(() async {
      await widget.repository.api.updateRolePermissions(
        roleId: role.id,
        permissions: permissions,
      );
      await _load();
    }, '角色权限已更新');
  }

  Future<void> _submit(Future<void> Function() action, String success) async {
    if (submitting) return;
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

  String _formatJson(String value) {
    try {
      return const JsonEncoder.withIndent('  ').convert(jsonDecode(value));
    } catch (_) {
      return value;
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
              Tab(text: '通用 JSON 配置'),
              Tab(text: '角色权限'),
              Tab(text: '审计日志'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [_configs(), _roles(), _audits()],
          ),
        ),
      ],
    );
  }

  Widget _configs() {
    return PageBody(
      children: [
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '当前 App 配置',
          trailing: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          child: configs.isEmpty && !loading
              ? const EmptyState(label: '暂无配置项')
              : AdminDataTable(
                  columns: const ['配置键', '状态', '配置摘要', '更新时间', '操作'],
                  rows: [
                    for (final config in configs)
                      DataRow(
                        cells: [
                          DataCell(SelectableText(config.configKey)),
                          DataCell(StatusTag(config.status)),
                          DataCell(
                            SizedBox(
                              width: 380,
                              child: Text(
                                _formatJson(config.configValueJson),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(Text(config.updatedAt ?? '-')),
                          actionCell([
                            textAction('编辑 JSON', () => _editConfig(config)),
                          ]),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _roles() {
    return PageBody(
      children: [
        if (!widget.repository.isSuperAdmin)
          const ErrorBanner(message: '角色权限仅超级管理员 admin 可查看和修改。'),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '角色权限',
          child: roles.isEmpty && !loading
              ? const EmptyState(label: '暂无角色')
              : AdminDataTable(
                  columns: const ['角色', '编码', '类型', '状态', '权限', '操作'],
                  rows: [
                    for (final role in roles)
                      DataRow(
                        cells: [
                          DataCell(Text(role.roleName)),
                          DataCell(SelectableText(role.roleCode)),
                          DataCell(Text(role.superAdmin ? '超级管理员' : '普通管理员')),
                          DataCell(StatusTag(role.enabled ? '启用' : '停用')),
                          DataCell(
                            SizedBox(
                              width: 420,
                              child: Text(
                                role.permissions.join('、'),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          actionCell([
                            if (widget.repository.isSuperAdmin &&
                                !role.superAdmin)
                              textAction('修改权限', () => _editRole(role))
                            else
                              const Text('仅超级管理员可修改'),
                          ]),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _audits() {
    return PageBody(
      children: [
        FilterCard(
          title: '筛选审计日志',
          children: [
            FilterTextField(controller: auditKeyword, hint: '模块'),
            FilterTextField(controller: auditAdmin, hint: '管理员账号'),
            FilledButton.icon(
              onPressed: loading
                  ? null
                  : () {
                      auditPage = 1;
                      _load();
                    },
              icon: const Icon(Icons.search),
              label: const Text('查询'),
            ),
          ],
        ),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '审计日志（${audits?.total ?? 0}）',
          child: (audits?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '暂无审计日志')
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1350,
                      columns: const [
                        '时间',
                        '管理员',
                        '模块',
                        '动作',
                        '目标',
                        '原因',
                        '前值',
                        '后值',
                        'Trace ID',
                      ],
                      rows: [
                        for (final log
                            in audits?.items ?? const <AdminAuditLogRecord>[])
                          DataRow(
                            cells: [
                              DataCell(
                                Text(log.createdAt?.toIso8601String() ?? '-'),
                              ),
                              DataCell(Text(log.adminUsername)),
                              DataCell(Text(log.module)),
                              DataCell(Text(log.action)),
                              DataCell(
                                Text('${log.targetType}\n${log.targetId}'),
                              ),
                              DataCell(Text(log.reason)),
                              DataCell(
                                SizedBox(
                                  width: 210,
                                  child: Text(log.beforeJson, maxLines: 3),
                                ),
                              ),
                              DataCell(
                                SizedBox(
                                  width: 210,
                                  child: Text(log.afterJson, maxLines: 3),
                                ),
                              ),
                              DataCell(SelectableText(log.traceId)),
                            ],
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: loading || auditPage <= 1
                                ? null
                                : () {
                                    auditPage -= 1;
                                    _load();
                                  },
                            child: const Text('上一页'),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text('第 $auditPage 页'),
                          ),
                          OutlinedButton(
                            onPressed: loading || audits?.hasMore != true
                                ? null
                                : () {
                                    auditPage += 1;
                                    _load();
                                  },
                            child: const Text('下一页'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
