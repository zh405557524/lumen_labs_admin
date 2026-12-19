import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌任务页：列表、筛选、分页；详情抽屉看输入、产出（可试听）、步骤 / 补偿 / 事件，可人工终止。
///
/// 页面状态只在本页里；切换 App 时外壳按 App 重建页面，筛选、详情和列表一起清掉。
class MelodeerTasksPage extends StatefulWidget {
  const MelodeerTasksPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerTasksPage> createState() => _MelodeerTasksPageState();
}

class _MelodeerTasksPageState extends State<MelodeerTasksPage> {
  final taskIdController = TextEditingController();
  final userController = TextEditingController();
  final fromController = TextEditingController();
  final toController = TextEditingController();
  PageResult<MelodeerTaskItem>? result;
  String? status;
  String? mode;
  String? failureCategory;
  String? error;
  int page = 1;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    taskIdController.dispose();
    userController.dispose();
    fromController.dispose();
    toController.dispose();
    super.dispose();
  }

  Future<void> _load({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final loaded = await widget.repository.api.melodeerTasks(
        page: page,
        pageSize: 20,
        taskId: taskIdController.text.trim(),
        userId: userController.text.trim(),
        status: status,
        mode: mode,
        failureCategory: failureCategory,
        createdFrom: parseLocalFilterTime(fromController.text),
        createdTo: parseLocalFilterTime(toController.text),
      );
      if (mounted) setState(() => result = loaded);
    } catch (value) {
      // 失败时清掉旧列表，不显示上一次（或别的 App）的数据。
      if (mounted) {
        setState(() {
          result = null;
          error = readableError(value);
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _openDetail(MelodeerTaskItem item) async {
    await showRightDrawer<void>(
      context,
      width: 860,
      child: _TaskDetailDrawer(repository: widget.repository, taskId: item.id),
    );
    MelodeerAudioPlayer.instance.stop();
    // 抽屉里可能终止过任务，关掉后刷新当前页。
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = result?.items ?? const <MelodeerTaskItem>[];
    return PageBody(
      children: [
        FilterCard(
          title: '筛选任务',
          children: [
            LabeledFilterTextField(
              controller: taskIdController,
              label: '任务号',
              width: 180,
            ),
            LabeledFilterTextField(
              controller: userController,
              label: '用户编号',
              width: 180,
            ),
            LabeledFilterSelect<String>(
              value: status,
              label: '状态',
              hint: '全部',
              width: 170,
              items: _items(melodeerTaskStatusLabels),
              onChanged: (value) => setState(() => status = value),
            ),
            LabeledFilterSelect<String>(
              value: mode,
              label: '写法',
              hint: '全部',
              width: 170,
              items: _items(melodeerModeLabels),
              onChanged: (value) => setState(() => mode = value),
            ),
            LabeledFilterSelect<String>(
              value: failureCategory,
              label: '失败分类',
              hint: '全部',
              width: 170,
              items: _items(melodeerFailureLabels),
              onChanged: (value) => setState(() => failureCategory = value),
            ),
            DatePickerField(
              controller: fromController,
              label: '创建时间起',
              hint: '本地日期',
              width: 220,
            ),
            DatePickerField(
              controller: toController,
              label: '创建时间止',
              hint: '本地日期',
              width: 220,
              endOfDay: true,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 27),
              child: PrimaryActionButton(
                label: '查询',
                icon: Icons.search,
                onPressed: loading ? null : () => _load(targetPage: 1),
              ),
            ),
          ],
        ),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '任务列表（${result?.total ?? 0}）',
          trailing: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          child: items.isEmpty
              ? EmptyState(
                  label: loading
                      ? '加载中…'
                      : error != null
                      ? '加载失败'
                      : '没有符合条件的任务',
                )
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1500,
                      columns: const [
                        '任务号',
                        '用户',
                        '写法',
                        '歌名',
                        '状态',
                        '当前步骤',
                        '渠道 / 模型',
                        '价格',
                        '结算',
                        '失败分类',
                        '创建 / 结束',
                        '操作',
                      ],
                      rows: [
                        for (final item in items)
                          DataRow(
                            cells: [
                              DataCell(SelectableText(item.id)),
                              DataCell(SelectableText(item.userId)),
                              DataCell(
                                Text(
                                  melodeerLabel(melodeerModeLabels, item.mode),
                                ),
                              ),
                              DataCell(Text(item.title ?? '-')),
                              DataCell(
                                StatusTag(
                                  melodeerLabel(
                                    melodeerTaskStatusLabels,
                                    item.status,
                                  ),
                                ),
                              ),
                              DataCell(Text(item.currentStep ?? '-')),
                              DataCell(
                                Text(
                                  '${item.provider ?? '-'}\n${item.model ?? '-'}',
                                ),
                              ),
                              DataCell(Text('${item.pricePoints ?? '-'}')),
                              DataCell(
                                StatusTag(
                                  melodeerLabel(
                                    melodeerSettlementLabels,
                                    item.settlementStatus,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  melodeerLabel(
                                    melodeerFailureLabels,
                                    item.failureCategory,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${formatMelodeerTime(item.createdAt)}\n${formatMelodeerTime(item.finishedAt)}',
                                ),
                              ),
                              actionCell([
                                textAction('详情', () => _openDetail(item)),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    MelodeerPager(
                      page: page,
                      hasMore: result?.hasMore == true,
                      loading: loading,
                      onPage: (value) => _load(targetPage: value),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  List<DropdownMenuItem<String?>> _items(Map<String, String> labels) => [
    const DropdownMenuItem<String?>(value: null, child: Text('全部')),
    for (final entry in labels.entries)
      DropdownMenuItem<String?>(value: entry.key, child: Text(entry.value)),
  ];
}

/// 任务详情抽屉：基本信息、输入、产出、步骤、补偿、事件；没结束的任务可人工终止。
class _TaskDetailDrawer extends StatefulWidget {
  const _TaskDetailDrawer({required this.repository, required this.taskId});

  final AdminRepository repository;
  final String taskId;

  @override
  State<_TaskDetailDrawer> createState() => _TaskDetailDrawerState();
}

class _TaskDetailDrawerState extends State<_TaskDetailDrawer> {
  MelodeerTaskDetail? detail;
  MelodeerWorkflow? workflow;
  String? error;
  String? workflowError;
  bool loading = true;
  bool terminating = false;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
      workflowError = null;
    });
    try {
      final loaded = await widget.repository.api.melodeerTaskDetail(
        widget.taskId,
      );
      if (mounted) setState(() => detail = loaded);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    }
    try {
      final loaded = await widget.repository.api.melodeerTaskWorkflow(
        widget.taskId,
      );
      if (mounted) setState(() => workflow = loaded);
    } catch (value) {
      if (mounted) setState(() => workflowError = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _terminate() async {
    final reason = await askReason(
      context,
      title: '人工终止任务 ${widget.taskId}',
      message: '任务会标为失败（系统），冻结的积分退回用户。请填写终止原因。',
      confirmLabel: '下一步',
      danger: true,
    );
    if (reason == null || !mounted) return;
    final confirmed = await confirmMelodeerAction(
      context,
      title: '确认终止',
      message: '确认终止任务 ${widget.taskId}？终止后不能恢复。\n原因：$reason',
      confirmLabel: '确认终止',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => terminating = true);
    try {
      final updated = await widget.repository.api.terminateMelodeerTask(
        id: widget.taskId,
        reason: reason,
      );
      if (!mounted) return;
      setState(() => detail = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '已终止：任务失败，结算状态 ${melodeerLabel(melodeerSettlementLabels, updated.item.settlementStatus)}',
          ),
        ),
      );
      _load();
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('终止失败：${readableError(value)}')));
      }
    } finally {
      if (mounted) setState(() => terminating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = detail;
    return DrawerScaffold(
      title: '任务详情',
      subtitle: '任务号 ${widget.taskId}',
      footer: current == null
          ? null
          : Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (!current.item.running)
                  const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Text(
                      '任务已结束，不能终止',
                      style: TextStyle(color: mutedText),
                    ),
                  ),
                PrimaryActionButton(
                  label: terminating ? '终止中…' : '人工终止',
                  icon: Icons.stop_circle_outlined,
                  danger: true,
                  onPressed: current.item.running && !terminating
                      ? _terminate
                      : null,
                ),
              ],
            ),
      children: [
        if (loading && current == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (error != null) ErrorBanner(message: error!),
        if (current != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedTabs(
              tabs: const ['基本信息', '输入', '产出', '步骤', '补偿', '事件'],
              selected: tab,
              onChanged: (value) => setState(() => tab = value),
            ),
          ),
          const SizedBox(height: 20),
          ...switch (tab) {
            0 => _basic(current),
            1 => _input(current),
            2 => _output(current),
            _ => _workflowTab(tab),
          },
        ],
      ],
    );
  }

  List<Widget> _basic(MelodeerTaskDetail detail) {
    final item = detail.item;
    return [
      DetailSection(
        title: '状态',
        children: [
          DetailRow(
            '状态:',
            '',
            valueWidget: StatusTag(
              melodeerLabel(melodeerTaskStatusLabels, item.status),
            ),
          ),
          DetailRow('当前步骤:', item.currentStep ?? '-'),
          DetailRow('进度:', '${detail.raw['progressPercent'] ?? '-'}%'),
          DetailRow(
            '失败分类:',
            melodeerLabel(melodeerFailureLabels, item.failureCategory),
          ),
          DetailRow('失败原因:', detail.field('failureReason') ?? '-'),
          DetailRow('迟到结果:', detail.raw['lateResult'] == true ? '还在查' : '否'),
          DetailRow('人工终止人:', item.terminatedByAdminId ?? '-'),
          DetailRow('创建时间:', formatMelodeerTime(item.createdAt)),
          DetailRow('开始时间:', formatMelodeerRawTime(detail.raw['startedAt'])),
          DetailRow('最长等到:', formatMelodeerRawTime(detail.raw['deadlineAt'])),
          DetailRow('结束时间:', formatMelodeerTime(item.finishedAt)),
        ],
      ),
      DetailSection(
        title: '渠道和模型',
        children: [
          DetailRow('渠道:', item.provider ?? '-'),
          DetailRow('模型:', item.model ?? '-'),
          DetailRow('渠道任务号:', detail.field('providerTaskId') ?? '-'),
          DetailRow(
            '渠道受理:',
            formatMelodeerRawTime(detail.raw['providerAcceptedAt']),
          ),
        ],
      ),
      if (detail.field('providerError') != null)
        DetailSection(
          title: '渠道原始报错',
          children: [MonoBlock(detail.field('providerError')!)],
        ),
      DetailSection(
        title: '计费',
        children: [
          DetailRow('计费项:', detail.field('chargeItemCode') ?? '-'),
          DetailRow('价格:', '${item.pricePoints ?? '-'} 积分'),
          DetailRow('扣费单号:', detail.field('chargeOrderNo') ?? '-'),
          DetailRow(
            '结算:',
            '',
            valueWidget: StatusTag(
              melodeerLabel(melodeerSettlementLabels, item.settlementStatus),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _input(MelodeerTaskDetail detail) {
    final scenario = detail.scenario;
    return [
      if (scenario != null)
        DetailSection(
          title: '情景写歌',
          children: [
            DetailRow(
              '场景:',
              '${scenario.scenarioName ?? '-'}（${scenario.scenarioCode ?? '-'}）',
            ),
            for (final answer in scenario.answers)
              DetailRow(
                '${answer.questionTitle ?? answer.questionCode ?? '-'}:',
                answer.optionLabels.isEmpty
                    ? '-'
                    : answer.optionLabels.join('、'),
              ),
            DetailRow('补充的话:', scenario.supplement ?? '-'),
            DetailRow('拼出的话:', scenario.sentence ?? '-'),
          ],
        ),
      DetailSection(
        title: '用户输入',
        children: [
          DetailRow('用户编号:', detail.item.userId),
          DetailRow('写法:', melodeerLabel(melodeerModeLabels, detail.item.mode)),
          DetailRow('类型:', detail.field('songType') ?? '-'),
          DetailRow('歌名:', detail.item.title ?? '-'),
          DetailRow('灵感:', detail.field('prompt') ?? '-'),
          DetailRow('风格:', prettyJson(detail.raw['styleTags'])),
          DetailRow('纯音乐:', detail.raw['instrumental'] == true ? '是' : '否'),
          DetailRow('人声:', detail.field('vocalGender') ?? '-'),
          if (detail.item.mode == 'cover') ...[
            DetailRow('原歌作品:', detail.field('sourceWorkId') ?? '-'),
            DetailRow('原歌版本:', detail.field('sourceTrackId') ?? '-'),
            DetailRow('上传原歌:', detail.field('sourceAudioFilename') ?? '-'),
            DetailRow(
              '沿用原歌词:',
              detail.raw['preserveOriginalLyrics'] == true ? '是' : '否',
            ),
          ],
        ],
      ),
      DetailSection(
        title: '歌词',
        children: [MonoBlock(detail.field('lyrics') ?? '（没有填写）')],
      ),
      DetailSection(
        title: '规范化后的请求快照',
        children: [MonoBlock(prettyJson(detail.raw['normalizedRequest']))],
      ),
    ];
  }

  List<Widget> _output(MelodeerTaskDetail detail) {
    final work = detail.work;
    return [
      if (work == null)
        const EmptyState(label: '这个任务还没有作品')
      else ...[
        DetailSection(
          title: '作品 ${work.id}',
          children: [
            DetailRow(
              '用户看到:',
              '',
              valueWidget: StatusTag(
                melodeerLabel(melodeerDisplayLabels, work.displayStatus),
              ),
            ),
            DetailRow(
              '审核:',
              melodeerLabel(melodeerReviewLabels, work.reviewStatus),
            ),
            DetailRow('用户已删除:', work.disabled ? '是' : '否'),
            DetailRow('文件已清理:', work.purged ? '是' : '否'),
          ],
        ),
        DetailSection(
          title: '各版本',
          children: [
            MelodeerTrackList(
              repository: widget.repository,
              workId: work.id,
              tracks: work.tracks,
            ),
          ],
        ),
      ],
      DetailSection(
        title: '渠道结果摘要',
        children: [MonoBlock(prettyJson(detail.raw['result']))],
      ),
    ];
  }

  List<Widget> _workflowTab(int tab) {
    if (workflowError != null) return [ErrorBanner(message: workflowError!)];
    final flow = workflow;
    if (flow == null) {
      return const [Center(child: CircularProgressIndicator())];
    }
    final rows = switch (tab) {
      3 => flow.steps,
      4 => flow.compensations,
      _ => flow.events,
    };
    if (rows.isEmpty) return const [EmptyState(label: '没有记录')];
    return [
      for (final row in rows)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE4E7EC)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${row['stepCode'] ?? row['eventType'] ?? '-'}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  if (tab == 4) Text('${row['compensationType'] ?? ''}'),
                  if (tab == 5 && row['stepCode'] != null)
                    Text(
                      '${row['eventType']}',
                      style: const TextStyle(color: mutedText),
                    ),
                  if (row['status'] != null) StatusTag('${row['status']}'),
                  if ((row['retryCount'] ?? 0) != 0)
                    Text('重试 ${row['retryCount']} 次'),
                  Text(
                    formatMelodeerRawTime(row['startedAt'] ?? row['createdAt']),
                    style: const TextStyle(color: mutedText),
                  ),
                  if (row['finishedAt'] != null)
                    Text(
                      '→ ${formatMelodeerRawTime(row['finishedAt'])}',
                      style: const TextStyle(color: mutedText),
                    ),
                ],
              ),
              if ('${row['message'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('${row['message']}'),
              ],
              if ('${row['errorMessage'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '${row['errorMessage']}',
                  style: const TextStyle(color: Color(0xFFB91C1C)),
                ),
              ],
              if (_hasJson(row['dataJson'])) ...[
                const SizedBox(height: 6),
                MonoBlock(prettyJson(row['dataJson'])),
              ],
              if (_hasJson(row['responseJson'])) ...[
                const SizedBox(height: 6),
                MonoBlock(prettyJson(row['responseJson'])),
              ],
            ],
          ),
        ),
    ];
  }

  bool _hasJson(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isNotEmpty && text != '{}' && text != 'null';
  }
}
