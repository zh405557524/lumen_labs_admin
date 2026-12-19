import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../core/formatters.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../../models/solfeggio_import_models.dart';
import '../../common/users_page.dart';
import '../../page_helpers.dart';

/// 钢琴视奏导入任务页（AD-01）：状态条 → 筛选 → 任务列表，只看不操作。
///
/// 状态条和列表各自加载、各自报错；每 60 秒一起自动刷新，上一次还没回来的
/// 那一块本轮跳过；离开页面（组件销毁）即停止。
class SolfeggioImportTasksPage extends StatefulWidget {
  const SolfeggioImportTasksPage({super.key, required this.repository});

  final AdminRepository repository;

  /// 自动刷新间隔（产品 5.1：每 60 秒）。
  static const refreshInterval = Duration(seconds: 60);

  @override
  State<SolfeggioImportTasksPage> createState() =>
      _SolfeggioImportTasksPageState();
}

class _SolfeggioImportTasksPageState extends State<SolfeggioImportTasksPage> {
  static const _defaultPageSize = 20;

  final userIdController = TextEditingController();
  Timer? _timer;

  SolfeggioImportSummary? summary;
  String? summaryError;
  bool summaryLoading = false;

  PageResult<SolfeggioImportTaskItem>? result;
  String? tasksError;
  bool tasksLoading = false;

  SolfeggioImportFilter filter = SolfeggioImportFilter.all;

  /// 最近一次“查询”生效的用户号；输入框改了但没点查询时不影响翻页和自动刷新。
  String? appliedUserId;
  int page = 1;
  int pageSize = _defaultPageSize;

  @override
  void initState() {
    super.initState();
    _refreshAll();
    _timer = Timer.periodic(
      SolfeggioImportTasksPage.refreshInterval,
      (_) => _refreshAll(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    userIdController.dispose();
    super.dispose();
  }

  /// 状态条和列表一起刷新；正在加载的那一块跳过，避免请求堆积。
  void _refreshAll() {
    if (!summaryLoading) _loadSummary();
    if (!tasksLoading) _loadTasks();
  }

  Future<void> _loadSummary() async {
    setState(() {
      summaryLoading = true;
      summaryError = null;
    });
    try {
      final value = await widget.repository.loadSolfeggioImportSummary();
      if (mounted) setState(() => summary = value);
    } catch (error) {
      if (mounted) setState(() => summaryError = _errorText(error));
    } finally {
      if (mounted) setState(() => summaryLoading = false);
    }
  }

  Future<void> _loadTasks({int? targetPage}) async {
    setState(() {
      tasksLoading = true;
      tasksError = null;
      page = targetPage ?? page;
    });
    try {
      final value = await widget.repository.loadSolfeggioImportTasks(
        filter: filter,
        userId: appliedUserId,
        page: page,
        pageSize: pageSize,
      );
      if (mounted) setState(() => result = value);
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.code == '-400') {
        // 筛选无效：提示后恢复默认筛选再查一次（计划 F-03 第 5 条）。
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('筛选条件无效')));
        userIdController.clear();
        setState(() {
          filter = SolfeggioImportFilter.all;
          appliedUserId = null;
          pageSize = _defaultPageSize;
          tasksLoading = false;
        });
        await _loadTasks(targetPage: 1);
        return;
      }
      setState(() => tasksError = _errorText(error));
    } finally {
      if (mounted) setState(() => tasksLoading = false);
    }
  }

  void _query() {
    final text = userIdController.text.trim();
    appliedUserId = text.isEmpty ? null : text;
    _loadTasks(targetPage: 1);
  }

  String _errorText(Object error) {
    if (error is ApiException &&
        (error.code == '-403' || error.statusCode == 403)) {
      return '没有权限';
    }
    return '加载失败';
  }

  Future<void> _openUser(SolfeggioImportTaskItem item) {
    return showUserDetailDrawer(
      context,
      repository: widget.repository,
      userId: item.userId,
      nickname: item.nickname,
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = summaryLoading || tasksLoading;
    return PageBody(
      children: [
        AdminPageHeader(
          title: '内容与资源 / 钢琴视奏导入任务',
          subtitle: '看导入有没有卡住、谁的任务出了问题；只看不操作，每 60 秒自动刷新。',
          actions: [
            SecondaryActionButton(
              label: '刷新',
              icon: Icons.refresh,
              onPressed: busy ? null : _refreshAll,
            ),
          ],
        ),
        if (summaryError != null)
          _errorRow(summaryError!, summaryLoading ? null : _loadSummary),
        if (summary != null)
          _summary(summary!)
        else if (summaryLoading)
          const _LoadingPlaceholder(height: 120),
        SegmentedTabs(
          tabs: [for (final item in SolfeggioImportFilter.values) item.label],
          selected: filter.index,
          onChanged: (value) {
            setState(() => filter = SolfeggioImportFilter.values[value]);
            _loadTasks(targetPage: 1);
          },
        ),
        ShellCard(
          title: '筛选条件',
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              LabeledFilterTextField(
                controller: userIdController,
                label: '用户号',
                hint: '输入用户号',
                width: 220,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              PrimaryActionButton(
                label: '查询',
                icon: Icons.search,
                onPressed: tasksLoading ? null : _query,
              ),
            ],
          ),
        ),
        if (tasksError != null)
          _errorRow(
            tasksError!,
            tasksLoading || tasksError == '没有权限' ? null : () => _loadTasks(),
          ),
        ShellCard(
          title: '导入任务（共 ${result?.total ?? 0} 条）',
          trailing: tasksLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: _taskBody(),
        ),
      ],
    );
  }

  Widget _errorRow(String message, VoidCallback? onRetry) {
    // 没有权限时重试无意义，不给“重试”按钮。
    if (message == '没有权限') return ErrorBanner(message: message);
    return Row(
      children: [
        Expanded(child: ErrorBanner(message: message)),
        const SizedBox(width: 10),
        SecondaryActionButton(label: '重试', onPressed: onRetry),
      ],
    );
  }

  Widget _summary(SolfeggioImportSummary value) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columns = constraints.maxWidth >= 900 ? 4 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final lastSeen = value.workerLastSeenAt == null
            ? '从未联系'
            : formatLosAngelesDateTime(value.workerLastSeenAt);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SummaryMetricCard(
                  width: width,
                  label: '识别服务',
                  value: value.workerOnline ? '在线' : '离线',
                  icon: Icons.dns_outlined,
                  accent: value.workerOnline
                      ? const Color(0xFF079455)
                      : const Color(0xFFD92D20),
                ),
                SummaryMetricCard(
                  width: width,
                  label: '排队中',
                  value: '${value.queuedCount}（卡住 ${value.delayedCount}）',
                  icon: Icons.schedule,
                  accent: value.delayedCount > 0
                      ? const Color(0xFFD92D20)
                      : primaryBlue,
                ),
                SummaryMetricCard(
                  width: width,
                  label: '等得最久',
                  value: formatWaitDuration(value.longestWaitSeconds),
                  icon: Icons.hourglass_bottom,
                  accent: const Color(0xFFF79009),
                ),
                SummaryMetricCard(
                  width: width,
                  label: '24 小时失败',
                  value: '${value.failedLast24h}',
                  icon: Icons.error_outline,
                  accent: const Color(0xFF7F56D9),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '最后联系 $lastSeen · 更新于 '
              '${formatLosAngelesDateTime(value.checkedAt)}（洛杉矶时间）',
              style: const TextStyle(color: mutedText),
            ),
          ],
        );
      },
    );
  }

  Widget _taskBody() {
    final items = result?.items ?? const <SolfeggioImportTaskItem>[];
    if (result == null && tasksLoading) {
      return const _LoadingPlaceholder(height: 240);
    }
    if (items.isEmpty) {
      if (result == null) return const SizedBox.shrink();
      final unfiltered =
          filter == SolfeggioImportFilter.all && appliedUserId == null;
      return EmptyState(label: unfiltered ? '还没有导入任务' : '没有符合条件的任务');
    }
    return Column(
      children: [
        AdminDataTable(
          minWidth: 1280,
          columns: const [
            '任务号',
            '用户',
            '系统',
            'App 版本',
            '来源',
            '状态',
            '创建时间',
            '已等待',
            '重试次数',
            '失败原因',
          ],
          rows: [
            for (final item in items)
              DataRow(
                cells: [
                  DataCell(Text(item.id)),
                  DataCell(_userCell(item)),
                  DataCell(Text(item.osLabel)),
                  DataCell(Text(item.appVersionLabel)),
                  DataCell(Text(item.sourceLabel)),
                  DataCell(
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StatusTag(item.statusLabel),
                        if (item.queueDelayed)
                          const StatusTag('卡住', color: Color(0xFFD92D20)),
                      ],
                    ),
                  ),
                  DataCell(Text(formatLosAngelesDateTime(item.createdAt))),
                  DataCell(Text(formatWaitDuration(item.waitingSeconds))),
                  DataCell(Text('${item.retryCount}')),
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: Text(
                        item.failureLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        _ImportPager(
          page: page,
          pageSize: pageSize,
          total: result?.total ?? 0,
          busy: tasksLoading,
          onPage: (value) => _loadTasks(targetPage: value),
          onPageSize: (value) {
            setState(() => pageSize = value);
            _loadTasks(targetPage: 1);
          },
        ),
      ],
    );
  }

  Widget _userCell(SolfeggioImportTaskItem item) {
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(item.nickname ?? '—'),
        InkWell(
          onTap: () => _openUser(item),
          child: Text(
            item.userId,
            style: const TextStyle(
              color: primaryBlue,
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}

/// 首次加载、接口慢时的占位转圈，页面其他部分仍可滚动。
class _LoadingPlaceholder extends StatelessWidget {
  const _LoadingPlaceholder({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

/// 分页条，样式照钢琴视奏曲库页的分页。
class _ImportPager extends StatelessWidget {
  const _ImportPager({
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
          Text(
            '每页 $pageSize 条，共 $total 条',
            style: const TextStyle(color: mutedText),
          ),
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
