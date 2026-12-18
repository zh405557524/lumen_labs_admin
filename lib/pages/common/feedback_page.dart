import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final keyword = TextEditingController();
  final phone = TextEditingController();
  FeedbackType? type;
  FeedbackStatus? status;
  DateTime? createdFrom;
  DateTime? createdTo;
  bool loading = true;
  List<UserFeedback> feedbacks = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
    });
  }

  @override
  void dispose() {
    keyword.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final result = await widget.repository.loadFeedbacks(
      phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
      createdFrom: createdFrom,
      createdTo: createdTo,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      feedbacks = result;
      loading = false;
    });
  }

  List<UserFeedback> get filtered {
    return feedbacks.where((feedback) {
      final matchKeyword =
          keyword.text.trim().isEmpty ||
          feedback.content.contains(keyword.text.trim()) ||
          '${feedback.id}'.contains(keyword.text.trim()) ||
          '${feedback.userId}'.contains(keyword.text.trim());
      final matchType = type == null || feedback.type == type;
      final matchStatus = status == null || feedback.status == status;
      return matchKeyword && matchType && matchStatus;
    }).toList();
  }

  void _reset() {
    keyword.clear();
    phone.clear();
    setState(() {
      type = null;
      status = null;
      createdFrom = null;
      createdTo = null;
    });
  }

  void _showDetail(UserFeedback feedback) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => _FeedbackDetailDialog(
        feedback: feedback,
        repository: widget.repository,
      ),
    );
    if (result == true) {
      _load();
      if (mounted) {
        _showSuccessToast('更新成功');
      }
    }
  }

  void _showDeleteConfirm(UserFeedback feedback) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('删除之后不可恢复，确定要删除这条反馈吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('确定删除'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      final success = await widget.repository.deleteFeedback(feedback.id);
      if (success) {
        _showSuccessToast('删除成功');
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.repository.feedbackDataError ?? '删除失败'),
            ),
          );
        }
      }
    }
  }

  void _showSuccessToast(String message) {
    final overlay = Overlay.of(context);
    final overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);
    Future.delayed(const Duration(seconds: 3), () {
      overlayEntry.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        FilterCard(
          title: '反馈筛选',
          children: [
            FilterTextField(controller: keyword, hint: '关键词搜索'),
            FilterSelect<FeedbackType>(
              value: type,
              hint: '反馈类型',
              items: enumItems({
                null: '全部类型',
                FeedbackType.suggestion: '功能建议',
                FeedbackType.bug: '问题反馈',
                FeedbackType.complaint: '投诉',
                FeedbackType.other: '其他',
                FeedbackType.songReport: '举报',
              }),
              onChanged: (value) => setState(() => type = value),
            ),
            FilterSelect<FeedbackStatus>(
              value: status,
              hint: '处理状态',
              items: enumItems({
                null: '全部状态',
                FeedbackStatus.pending: '待处理',
                FeedbackStatus.processing: '处理中',
                FeedbackStatus.resolved: '已解决',
                FeedbackStatus.closed: '已关闭',
              }),
              onChanged: (value) => setState(() => status = value),
            ),
            FilterTextField(controller: phone, hint: '联系方式'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(
                    createdFrom == null
                        ? '开始时间'
                        : '${createdFrom!.year}-${createdFrom!.month.toString().padLeft(2, '0')}-${createdFrom!.day.toString().padLeft(2, '0')}',
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: createdFrom ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() => createdFrom = picked);
                    }
                  },
                ),
                const SizedBox(width: 8),
                Text('至'),
                const SizedBox(width: 8),
                TextButton.icon(
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(
                    createdTo == null
                        ? '结束时间'
                        : '${createdTo!.year}-${createdTo!.month.toString().padLeft(2, '0')}-${createdTo!.day.toString().padLeft(2, '0')}',
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: createdTo ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() => createdTo = picked);
                    }
                  },
                ),
              ],
            ),
            PrimaryActionButton(
              label: '搜索',
              icon: Icons.search,
              onPressed: _load,
            ),
            SecondaryActionButton(label: '重置', onPressed: _reset),
          ],
        ),
        ShellCard(
          title: '反馈列表',
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : widget.repository.feedbackDataError != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ErrorBanner(message: widget.repository.feedbackDataError!),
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
              ? const EmptyState(label: '暂无用户反馈数据')
              : AdminDataTable(
                  minWidth: 1200,
                  columns: const [
                    'ID',
                    '用户ID',
                    '应用编码',
                    '反馈类型',
                    '反馈内容',
                    '联系方式',
                    '处理状态',
                    '创建时间',
                    '更新时间',
                    '操作',
                  ],
                  rows: [
                    for (final feedback in filtered)
                      DataRow(
                        cells: [
                          DataCell(SelectableText('${feedback.id}')),
                          DataCell(SelectableText('${feedback.userId}')),
                          DataCell(SelectableText(feedback.appCode)),
                          DataCell(_TypeTag(type: feedback.type)),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 200),
                              child: SelectableText(feedback.content),
                            ),
                          ),
                          DataCell(SelectableText(feedback.contact ?? '-')),
                          DataCell(_StatusTag(status: feedback.status)),
                          DataCell(
                            SelectableText(formatDate(feedback.createdAt)),
                          ),
                          DataCell(
                            SelectableText(formatDate(feedback.updatedAt)),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () => _showDetail(feedback),
                                  child: const Text('详情'),
                                ),
                                TextButton(
                                  onPressed: () => _showDeleteConfirm(feedback),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.red,
                                  ),
                                  child: const Text('删除'),
                                ),
                              ],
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

class _TypeTag extends StatelessWidget {
  const _TypeTag({required this.type});

  final FeedbackType type;

  @override
  Widget build(BuildContext context) {
    final config = switch (type) {
      FeedbackType.suggestion => (
        label: '功能建议',
        color: const Color(0xFF3B82F6),
        bgColor: const Color(0xFFEFF6FF),
      ),
      FeedbackType.bug => (
        label: '问题反馈',
        color: const Color(0xFFF59E0B),
        bgColor: const Color(0xFFFEF3C7),
      ),
      FeedbackType.complaint => (
        label: '投诉',
        color: const Color(0xFFEF4444),
        bgColor: const Color(0xFFFEE2E2),
      ),
      FeedbackType.other => (
        label: '其他',
        color: const Color(0xFF6B7280),
        bgColor: const Color(0xFFF3F4F6),
      ),
      FeedbackType.songReport => (
        label: '举报',
        color: const Color(0xFFB91C1C),
        bgColor: const Color(0xFFFEE2E2),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: config.bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        config.label,
        style: TextStyle(
          color: config.color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.status});

  final FeedbackStatus status;

  @override
  Widget build(BuildContext context) {
    final config = switch (status) {
      FeedbackStatus.pending => (
        label: '待处理',
        color: const Color(0xFF6B7280),
        bgColor: const Color(0xFFF3F4F6),
      ),
      FeedbackStatus.processing => (
        label: '处理中',
        color: const Color(0xFF3B82F6),
        bgColor: const Color(0xFFEFF6FF),
      ),
      FeedbackStatus.resolved => (
        label: '已解决',
        color: const Color(0xFF10B981),
        bgColor: const Color(0xFFD1FAE5),
      ),
      FeedbackStatus.closed => (
        label: '已关闭',
        color: const Color(0xFF9CA3AF),
        bgColor: const Color(0xFFF3F4F6),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: config.bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        config.label,
        style: TextStyle(
          color: config.color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _FeedbackDetailDialog extends StatefulWidget {
  const _FeedbackDetailDialog({
    required this.feedback,
    required this.repository,
  });

  final UserFeedback feedback;
  final AdminRepository repository;

  @override
  State<_FeedbackDetailDialog> createState() => _FeedbackDetailDialogState();
}

class _FeedbackDetailDialogState extends State<_FeedbackDetailDialog> {
  late FeedbackStatus _selectedStatus;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.feedback.status;
  }

  Future<void> _handleUpdate() async {
    if (_selectedStatus == widget.feedback.status) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('状态未改变')));
      return;
    }

    setState(() => _updating = true);

    final updatedFeedback = UserFeedback(
      id: widget.feedback.id,
      userId: widget.feedback.userId,
      appCode: widget.feedback.appCode,
      type: widget.feedback.type,
      content: widget.feedback.content,
      contact: widget.feedback.contact,
      status: _selectedStatus,
      createdAt: widget.feedback.createdAt,
      updatedAt: DateTime.now().toIso8601String(),
    );

    final success = await widget.repository.updateFeedback(updatedFeedback);

    if (!mounted) return;

    setState(() => _updating = false);

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.repository.feedbackDataError ?? '更新失败'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 600,
        height: 500,
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 500),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            // 标题栏
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                children: [
                  const Text(
                    '反馈详情',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // 内容区域（可滚动）
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DetailRow(
                      label: 'ID',
                      value: '${widget.feedback.id}',
                      selectable: true,
                    ),
                    _DetailRow(
                      label: '用户ID',
                      value: '${widget.feedback.userId}',
                      selectable: true,
                    ),
                    _DetailRow(
                      label: '应用编码',
                      value: widget.feedback.appCode,
                      selectable: true,
                    ),
                    _DetailRow(
                      label: '反馈类型',
                      value: switch (widget.feedback.type) {
                        FeedbackType.suggestion => '功能建议',
                        FeedbackType.bug => '问题反馈',
                        FeedbackType.complaint => '投诉',
                        FeedbackType.other => '其他',
                        FeedbackType.songReport => '举报',
                      },
                    ),
                    _DetailRow(
                      label: '联系方式',
                      value: widget.feedback.contact ?? '-',
                      selectable: true,
                    ),
                    // 处理状态（可编辑）
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(
                            width: 100,
                            child: Text(
                              '处理状态',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF374151),
                              ),
                            ),
                          ),
                          Expanded(
                            child: DropdownButtonFormField<FeedbackStatus>(
                              initialValue: _selectedStatus,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: FeedbackStatus.pending,
                                  child: Text('待处理'),
                                ),
                                DropdownMenuItem(
                                  value: FeedbackStatus.processing,
                                  child: Text('处理中'),
                                ),
                                DropdownMenuItem(
                                  value: FeedbackStatus.resolved,
                                  child: Text('已解决'),
                                ),
                                DropdownMenuItem(
                                  value: FeedbackStatus.closed,
                                  child: Text('已关闭'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedStatus = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    _DetailRow(
                      label: '创建时间',
                      value: formatDate(widget.feedback.createdAt),
                      selectable: true,
                    ),
                    _DetailRow(
                      label: '更新时间',
                      value: formatDate(widget.feedback.updatedAt),
                      selectable: true,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '反馈内容',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SelectableText(
                        widget.feedback.content,
                        style: const TextStyle(fontSize: 14, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 底部按钮栏
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _updating
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _updating ? null : _handleUpdate,
                    child: _updating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('更新'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.selectable = false,
  });

  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
          ),
          Expanded(
            child: selectable
                ? SelectableText(
                    value,
                    style: const TextStyle(color: Color(0xFF6B7280)),
                  )
                : Text(value, style: const TextStyle(color: Color(0xFF6B7280))),
          ),
        ],
      ),
    );
  }
}
