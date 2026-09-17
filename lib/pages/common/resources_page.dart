import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  final resourceTypeController = TextEditingController();
  final sourceTypeController = TextEditingController();
  PageResult<AdminResourceRecord>? result;
  String? status;
  String? storageMode;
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
    resourceTypeController.dispose();
    sourceTypeController.dispose();
    super.dispose();
  }

  Future<void> _load({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final loaded = await widget.repository.api.adminResources(
        page: page,
        pageSize: 20,
        status: status,
        resourceType: resourceTypeController.text.trim(),
        storageMode: storageMode,
        sourceType: sourceTypeController.text.trim(),
      );
      if (mounted) setState(() => result = loaded);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _detail(AdminResourceRecord item) async {
    try {
      final detail = await widget.repository.api.adminResourceDetail(
        item.resourceId,
      );
      if (!mounted) return;
      await showRightDrawer<void>(
        context,
        width: 680,
        child: DrawerScaffold(
          title: '资源详情',
          subtitle: detail.resourceId,
          children: [
            DetailSection(
              title: '基础信息',
              children: [
                DetailRow('类型:', detail.resourceType),
                DetailRow('来源:', detail.sourceType),
                DetailRow('存储模式:', detail.storageMode),
                DetailRow('状态:', detail.status),
                DetailRow('文件名:', detail.originalFilename),
                DetailRow('Content-Type:', detail.contentType),
                DetailRow('大小:', '${detail.sizeBytes} bytes'),
              ],
            ),
            DetailSection(
              title: '本地存储',
              children: [
                DetailRow('对象键:', detail.localObjectKey),
                DetailRow('本地路径:', detail.localPath),
                DetailRow('公开地址:', detail.localPublicUrl),
                DetailRow('删除时间:', formatDate(detail.localDeletedAt)),
              ],
            ),
            DetailSection(
              title: 'OSS 存储',
              children: [
                DetailRow('供应商:', detail.ossProvider),
                DetailRow('Bucket:', detail.ossBucket),
                DetailRow('Region:', detail.ossRegion),
                DetailRow('对象键:', detail.ossObjectKey),
                DetailRow('公开地址:', detail.ossPublicUrl),
                DetailRow('失败原因:', detail.failureReason),
                DetailRow('重试次数:', '${detail.retryCount}'),
              ],
            ),
            DetailSection(
              title: '业务引用（${detail.businessReferences.length}）',
              children: [
                for (final reference in detail.businessReferences)
                  DetailRow(
                    '${reference['type'] ?? '引用'}:',
                    '${reference['id'] ?? reference}',
                  ),
              ],
            ),
          ],
        ),
      );
    } catch (value) {
      _showError(value);
    }
  }

  Future<void> _retry(AdminResourceRecord item) async {
    await _submit(() async {
      await widget.repository.api.retryResource(item.resourceId);
      await _load();
    }, '已提交 OSS 重试');
  }

  Future<void> _physicalDelete(AdminResourceRecord item) async {
    if (!widget.repository.isSuperAdmin) return;
    final request = await showDialog<_DeleteResourceRequest>(
      context: context,
      builder: (_) => _DeleteResourceDialog(resource: item),
    );
    if (request == null || submitting) return;
    final signature =
        'resource-physical-delete:${item.resourceId}:'
        '${request.reason}:${request.password.hashCode}';
    final idempotencyKey = widget.repository.idempotencyKeyFor(signature);
    await _submit(() async {
      await widget.repository.api.deleteResourcePhysical(
        resourceId: item.resourceId,
        password: request.password,
        reason: request.reason,
        idempotencyKey: idempotencyKey,
      );
      await _load();
      widget.repository.completeIdempotency(signature);
    }, '资源物理文件已删除');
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
      _showError(value);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  void _showError(Object value) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(readableError(value))));
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        FilterCard(
          title: '筛选资源',
          children: [
            _select(
              value: status,
              hint: '全部状态',
              options: const [
                'READY',
                'LOCAL_RETAINED',
                'OSS_UPLOAD_FAILED',
                'OVERDUE',
                'FAILED',
                'DELETED',
              ],
              onChanged: (value) => setState(() => status = value),
            ),
            FilterTextField(
              controller: resourceTypeController,
              hint: '资源类型',
              width: 190,
            ),
            _select(
              value: storageMode,
              hint: '全部存储模式',
              options: const [
                'LOCAL_ONLY',
                'LOCAL_RETENTION',
                'OSS_WITH_TEMP_LOCAL',
              ],
              onChanged: (value) => setState(() => storageMode = value),
            ),
            FilterTextField(
              controller: sourceTypeController,
              hint: '来源类型',
              width: 190,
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
          title: '资源台账（${result?.total ?? 0}）',
          trailing: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          child: (result?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '暂无资源')
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1280,
                      columns: const [
                        '资源 ID',
                        '文件名',
                        '类型',
                        '来源',
                        '存储',
                        '状态',
                        '大小',
                        '重试次数',
                        '更新时间',
                        '操作',
                      ],
                      rows: [
                        for (final resource
                            in result?.items ?? const <AdminResourceRecord>[])
                          DataRow(
                            cells: [
                              DataCell(SelectableText(resource.resourceId)),
                              DataCell(Text(resource.originalFilename)),
                              DataCell(Text(resource.resourceType)),
                              DataCell(Text(resource.sourceType)),
                              DataCell(Text(resource.storageMode)),
                              DataCell(StatusTag(resource.status)),
                              DataCell(Text('${resource.sizeBytes}')),
                              DataCell(Text('${resource.retryCount}')),
                              DataCell(Text(formatDate(resource.updatedAt))),
                              actionCell([
                                textAction('详情', () => _detail(resource)),
                                if (resource.canRetry)
                                  textAction(
                                    '重试',
                                    submitting ? () {} : () => _retry(resource),
                                  ),
                                if (resource.canDelete &&
                                    widget.repository.isSuperAdmin)
                                  textAction(
                                    '物理删除',
                                    submitting
                                        ? () {}
                                        : () => _physicalDelete(resource),
                                    danger: true,
                                  ),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    _ResourcePager(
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

  Widget _select({
    required String? value,
    required String hint,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return SizedBox(
      width: 190,
      child: DropdownButtonFormField<String?>(
        initialValue: value,
        decoration: InputDecoration(hintText: hint),
        items: [
          DropdownMenuItem(value: null, child: Text(hint)),
          for (final option in options)
            DropdownMenuItem(value: option, child: Text(option)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _DeleteResourceRequest {
  const _DeleteResourceRequest(this.password, this.reason);

  final String password;
  final String reason;
}

class _DeleteResourceDialog extends StatefulWidget {
  const _DeleteResourceDialog({required this.resource});

  final AdminResourceRecord resource;

  @override
  State<_DeleteResourceDialog> createState() => _DeleteResourceDialogState();
}

class _DeleteResourceDialogState extends State<_DeleteResourceDialog> {
  final password = TextEditingController();
  final reason = TextEditingController();

  @override
  void dispose() {
    password.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('物理删除资源'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '目标：${widget.resource.originalFilename}\n将删除本地/OSS 物理文件，此操作不可恢复；业务记录仍保留。',
              style: const TextStyle(color: mutedText),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reason,
              maxLines: 3,
              decoration: const InputDecoration(labelText: '删除原因（必填）'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: '超级管理员密码'),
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
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFE11D48),
          ),
          onPressed: () {
            if (password.text.isEmpty || reason.text.trim().isEmpty) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('请填写原因并验证管理员密码')));
              return;
            }
            Navigator.of(
              context,
            ).pop(_DeleteResourceRequest(password.text, reason.text.trim()));
          },
          child: const Text('确认物理删除'),
        ),
      ],
    );
  }
}

class _ResourcePager extends StatelessWidget {
  const _ResourcePager({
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
