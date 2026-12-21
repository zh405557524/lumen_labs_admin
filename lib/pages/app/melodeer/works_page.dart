import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌作品与审核页：列表默认筛“待人工审核”；详情抽屉看创作输入、各版本试听和歌词，
/// 整首通过 / 不通过 / 恢复，单个版本不通过 / 恢复。
class MelodeerWorksPage extends StatefulWidget {
  const MelodeerWorksPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerWorksPage> createState() => _MelodeerWorksPageState();
}

class _MelodeerWorksPageState extends State<MelodeerWorksPage> {
  final workIdController = TextEditingController();
  final userController = TextEditingController();
  final fromController = TextEditingController();
  final toController = TextEditingController();
  PageResult<MelodeerWorkItem>? result;
  String? songType;
  String? reviewStatus = 'PENDING_REVIEW';

  /// 是否已被用户删除：null 全部、'true' 已删除、'false' 未删除。
  String? disabled;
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
    workIdController.dispose();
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
      final loaded = await widget.repository.api.melodeerWorks(
        page: page,
        pageSize: 20,
        workId: workIdController.text.trim(),
        userId: userController.text.trim(),
        songType: songType,
        reviewStatus: reviewStatus,
        disabled: disabled == null ? null : disabled == 'true',
        createdFrom: parseLocalFilterTime(fromController.text),
        createdTo: parseLocalFilterTime(toController.text),
      );
      if (mounted) setState(() => result = loaded);
    } catch (value) {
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

  Future<void> _openDetail(MelodeerWorkItem item) async {
    await showRightDrawer<void>(
      context,
      width: 860,
      child: _WorkDetailDrawer(repository: widget.repository, workId: item.id),
    );
    MelodeerAudioPlayer.instance.stop();
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = result?.items ?? const <MelodeerWorkItem>[];
    return PageBody(
      children: [
        FilterCard(
          title: '筛选作品',
          children: [
            LabeledFilterTextField(
              controller: workIdController,
              label: '作品编号',
              width: 160,
            ),
            LabeledFilterTextField(
              controller: userController,
              label: '用户编号',
              width: 160,
            ),
            LabeledFilterSelect<String>(
              value: songType,
              label: '类型',
              hint: '全部',
              width: 150,
              items: _items(melodeerSongTypeLabels),
              onChanged: (value) => setState(() => songType = value),
            ),
            LabeledFilterSelect<String>(
              value: reviewStatus,
              label: '审核状态',
              hint: '全部',
              width: 170,
              items: _items(melodeerReviewLabels),
              onChanged: (value) => setState(() => reviewStatus = value),
            ),
            LabeledFilterSelect<String>(
              value: disabled,
              label: '用户已删除',
              hint: '全部',
              width: 150,
              items: _items(const {'true': '已删除', 'false': '未删除'}),
              onChanged: (value) => setState(() => disabled = value),
            ),
            DatePickerField(
              controller: fromController,
              label: '创建时间起',
              hint: '本地日期',
              width: 200,
            ),
            DatePickerField(
              controller: toController,
              label: '创建时间止',
              hint: '本地日期',
              width: 200,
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
          title: '作品列表（${result?.total ?? 0}）',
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
                      : '没有符合条件的作品',
                )
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1400,
                      columns: const [
                        '作品编号',
                        '用户',
                        '歌名',
                        '类型',
                        '用户看到',
                        '审核',
                        '版本数',
                        '积分 / 退回',
                        '标记',
                        '创建时间',
                        '操作',
                      ],
                      rows: [
                        for (final item in items)
                          DataRow(
                            cells: [
                              DataCell(SelectableText(item.id)),
                              DataCell(SelectableText(item.userId)),
                              DataCell(Text(item.title ?? '-')),
                              DataCell(
                                Text(
                                  melodeerLabel(
                                    melodeerSongTypeLabels,
                                    item.songType,
                                  ),
                                ),
                              ),
                              DataCell(
                                StatusTag(
                                  melodeerLabel(
                                    melodeerDisplayLabels,
                                    item.displayStatus,
                                  ),
                                ),
                              ),
                              DataCell(
                                StatusTag(
                                  melodeerLabel(
                                    melodeerReviewLabels,
                                    item.reviewStatus,
                                  ),
                                ),
                              ),
                              DataCell(Text('${item.trackCount}')),
                              DataCell(
                                Text(
                                  '${item.pricePoints} / ${item.refundedPoints}',
                                ),
                              ),
                              DataCell(
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    if (item.disabled) const StatusTag('用户已删除'),
                                    if (item.expired) const StatusTag('已过保留期'),
                                    if (item.purged) const StatusTag('文件已清理'),
                                    if (item.isCompensation)
                                      const StatusTag('补发'),
                                  ],
                                ),
                              ),
                              DataCell(
                                Text(formatMelodeerTime(item.createdAt)),
                              ),
                              actionCell([
                                textAction('详情 / 审核', () => _openDetail(item)),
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

/// 作品详情和审核抽屉。
class _WorkDetailDrawer extends StatefulWidget {
  const _WorkDetailDrawer({required this.repository, required this.workId});

  final AdminRepository repository;
  final String workId;

  @override
  State<_WorkDetailDrawer> createState() => _WorkDetailDrawerState();
}

class _WorkDetailDrawerState extends State<_WorkDetailDrawer> {
  MelodeerWorkDetail? detail;
  String? error;
  bool loading = true;
  bool submitting = false;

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
      final loaded = await widget.repository.api.melodeerWorkDetail(
        widget.workId,
      );
      if (mounted) setState(() => detail = loaded);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _reviewWork(String action) async {
    String? reason;
    if (action == 'REJECT') {
      reason = await askReason(
        context,
        title: '整首不通过',
        message: '作品和全部版本不能播放、下载，会退回这次扣的积分（只退一次）。请填写原因。',
        confirmLabel: '下一步',
        danger: true,
      );
      if (reason == null || !mounted) return;
    }
    final (title, message) = switch (action) {
      'APPROVE' => ('整首通过', '通过后用户可以播放下载（等人工审核的任务会继续完成）。'),
      'REJECT' => ('确认不通过', '会退回这次的积分。\n原因：$reason'),
      _ => ('恢复作品', '恢复为通过、可播放。已退回的积分不会扣回。'),
    };
    final confirmed = await confirmMelodeerAction(
      context,
      title: title,
      message: message,
      confirmLabel: '确认',
      danger: action == 'REJECT',
    );
    if (!confirmed || !mounted) return;
    await _submit(
      () => widget.repository.api.reviewMelodeerWork(
        workId: widget.workId,
        action: action,
        reason: reason,
      ),
    );
  }

  Future<void> _reviewTrack(MelodeerTrack track, String action) async {
    String? reason;
    if (action == 'REJECT') {
      reason = await askReason(
        context,
        title: '版本 ${track.order} 不通过',
        message: '只这个版本不能播放，不退积分。如果这是最后一个可播放的版本，请改用整首不通过。',
        confirmLabel: '确认不通过',
        danger: true,
      );
      if (reason == null || !mounted) return;
    } else {
      final confirmed = await confirmMelodeerAction(
        context,
        title: '恢复版本 ${track.order}',
        message: '恢复后这个版本跟作品的审核状态一致。',
        confirmLabel: '确认恢复',
      );
      if (!confirmed || !mounted) return;
    }
    await _submit(
      () => widget.repository.api.reviewMelodeerTrack(
        workId: widget.workId,
        trackId: track.id,
        action: action,
        reason: reason,
      ),
    );
  }

  Future<void> _submit(Future<MelodeerReviewResult> Function() call) async {
    MelodeerAudioPlayer.instance.stop();
    setState(() => submitting = true);
    try {
      final result = await call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${result.message}（用户看到：${melodeerLabel(melodeerDisplayLabels, result.displayStatus)}，'
            '累计退回 ${result.refundedPoints} 积分）',
          ),
        ),
      );
      await _load();
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('操作失败：${readableError(value)}')));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = detail;
    final review = current?.item.reviewStatus;
    return DrawerScaffold(
      title: '作品详情与审核',
      subtitle: '作品编号 ${widget.workId}',
      footer: current == null
          ? null
          : Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (review == 'REJECTED')
                  PrimaryActionButton(
                    label: '恢复',
                    icon: Icons.restore,
                    onPressed: submitting ? null : () => _reviewWork('RESTORE'),
                  )
                else ...[
                  SecondaryActionButton(
                    label: '整首不通过',
                    icon: Icons.block,
                    onPressed: submitting ? null : () => _reviewWork('REJECT'),
                  ),
                  PrimaryActionButton(
                    label: '整首通过',
                    icon: Icons.check_circle_outline,
                    onPressed: submitting || review == 'APPROVED'
                        ? null
                        : () => _reviewWork('APPROVE'),
                  ),
                ],
              ],
            ),
      children: [
        if (loading && current == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (error != null) ErrorBanner(message: error!),
        if (submitting) const LinearProgressIndicator(minHeight: 3),
        if (current != null) ...[
          DetailSection(
            title: current.item.title ?? '（没有歌名）',
            children: [
              DetailRow(
                '用户看到:',
                '',
                valueWidget: StatusTag(
                  melodeerLabel(
                    melodeerDisplayLabels,
                    current.item.displayStatus,
                  ),
                ),
              ),
              DetailRow(
                '审核:',
                '',
                valueWidget: StatusTag(
                  melodeerLabel(melodeerReviewLabels, review),
                ),
              ),
              DetailRow('审核原因:', current.field('reviewRemark') ?? '-'),
              DetailRow('审核人:', current.field('reviewedBy') ?? '-'),
              DetailRow(
                '审核时间:',
                formatMelodeerRawTime(current.raw['reviewedAt']),
              ),
              DetailRow('用户编号:', current.item.userId),
              DetailRow('任务号:', current.item.generationTaskId),
              DetailRow('任务状态:', current.field('taskStatus') ?? '-'),
              DetailRow(
                '类型:',
                melodeerLabel(melodeerSongTypeLabels, current.item.songType),
              ),
              if (current.item.songType == 'IMPORT')
                DetailRow('原文件名:', current.sourceFilename ?? '-'),
              DetailRow(
                '积分:',
                '消耗 ${current.item.pricePoints}，退回 ${current.item.refundedPoints}',
              ),
              DetailRow('用户已删除:', current.item.disabled ? '是' : '否'),
              DetailRow('保留到:', formatMelodeerRawTime(current.raw['expireAt'])),
              DetailRow('文件已清理:', current.item.purged ? '是' : '否'),
              DetailRow('创建时间:', formatMelodeerTime(current.item.createdAt)),
            ],
          ),
          DetailSection(
            title: '创作输入',
            children: [MonoBlock(prettyJson(current.raw['creationParams']))],
          ),
          DetailSection(
            title: '各版本',
            children: [
              MelodeerTrackList(
                repository: widget.repository,
                workId: current.item.id,
                tracks: current.tracks,
                onReviewTrack: review == 'REJECTED' || submitting
                    ? null
                    : _reviewTrack,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
