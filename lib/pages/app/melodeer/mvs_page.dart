import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';
import 'melodeer_media_stub.dart'
    if (dart.library.js_interop) 'melodeer_media_web.dart';
import 'melodeer_ui.dart';

/// 小鹿写歌 MV 任务页：列表、筛选、分页；详情抽屉看清晰度、想法、剧本、积分、渠道、每段镜头和状态、每次出图出视频
/// （含请求要点），可试看、人工终止、判某段不通过。
class MelodeerMvsPage extends StatefulWidget {
  const MelodeerMvsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerMvsPage> createState() => _MelodeerMvsPageState();
}

class _MelodeerMvsPageState extends State<MelodeerMvsPage> {
  final mvIdController = TextEditingController();
  final userController = TextEditingController();
  final workController = TextEditingController();
  PageResult<MelodeerMvItem>? result;
  String? status;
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
    mvIdController.dispose();
    userController.dispose();
    workController.dispose();
    super.dispose();
  }

  Future<void> _load({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final loaded = await widget.repository.api.melodeerMvs(
        page: page,
        pageSize: 20,
        mvId: mvIdController.text.trim(),
        userId: userController.text.trim(),
        workId: workController.text.trim(),
        status: status,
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

  Future<void> _openDetail(MelodeerMvItem item) async {
    await showRightDrawer<void>(
      context,
      width: 960,
      child: _MvDetailDrawer(repository: widget.repository, mvId: item.id),
    );
    // 抽屉里可能终止过或判过不通过，关掉后刷新当前页。
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = result?.items ?? const <MelodeerMvItem>[];
    return PageBody(
      children: [
        FilterCard(
          title: '筛选 MV',
          children: [
            LabeledFilterTextField(
              controller: mvIdController,
              label: 'MV 编号',
              width: 180,
            ),
            LabeledFilterTextField(
              controller: userController,
              label: '用户编号',
              width: 180,
            ),
            LabeledFilterTextField(
              controller: workController,
              label: '作品编号',
              width: 180,
            ),
            LabeledFilterSelect<String>(
              value: status,
              label: '状态',
              hint: '全部',
              width: 190,
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('全部')),
                for (final entry in melodeerMvStatusLabels.entries)
                  DropdownMenuItem<String?>(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
              ],
              onChanged: (value) => setState(() => status = value),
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
          title: 'MV 列表（${result?.total ?? 0}）',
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
                      : '没有符合条件的 MV',
                )
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1300,
                      columns: const [
                        'MV 编号',
                        '用户',
                        '歌名 · 版本',
                        '状态',
                        '风格',
                        '冻结 / 结算 / 退回',
                        '已删除',
                        '创建时间',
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
                                  '${item.songTitle ?? '-'} · 版本 ${item.trackOrder ?? '-'}',
                                ),
                              ),
                              DataCell(
                                StatusTag(
                                  melodeerLabel(
                                    melodeerMvStatusLabels,
                                    item.status,
                                  ),
                                ),
                              ),
                              DataCell(Text(item.styleCode ?? '-')),
                              DataCell(
                                Text(
                                  '${item.pricePoints ?? '-'} / ${item.settledPoints} / ${item.refundedPoints}\n${melodeerLabel(melodeerMvSettleLabels, item.settleStatus)}',
                                ),
                              ),
                              DataCell(Text(item.deleted ? '是' : '否')),
                              DataCell(
                                Text(formatMelodeerTime(item.createdAt)),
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
}

/// MV 详情抽屉：基本信息、积分、渠道和模型、每段、出图出视频记录（可试看）；可人工终止、判某段不通过。
class _MvDetailDrawer extends StatefulWidget {
  const _MvDetailDrawer({required this.repository, required this.mvId});

  final AdminRepository repository;
  final String mvId;

  @override
  State<_MvDetailDrawer> createState() => _MvDetailDrawerState();
}

class _MvDetailDrawerState extends State<_MvDetailDrawer> {
  MelodeerMvDetail? detail;
  String? error;
  bool loading = true;

  /// 正在操作的段号或记录编号（取试看地址、判不通过、终止），按钮变灰。
  String? busy;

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
      final loaded = await widget.repository.api.melodeerMvDetail(widget.mvId);
      if (mounted) setState(() => detail = loaded);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// 看某段当前采用的整张多宫格图（照试看取地址）。
  Future<void> _previewSegmentImage(
    MelodeerMvDetail detail,
    MelodeerMvSegment segment,
  ) async {
    MelodeerMvGeneration? image;
    for (final generation in detail.generations) {
      if (generation.id == segment.imageGenerationId) image = generation;
    }
    if (image == null || !image.hasMedia) {
      _toast('第 ${segment.segmentNo} 段还没有存下的多宫格图');
      return;
    }
    await _preview(image);
  }

  Future<void> _preview(MelodeerMvGeneration generation) async {
    setState(() => busy = 'g${generation.id}');
    try {
      final url = await widget.repository.api.melodeerMvMediaUrl(
        id: widget.mvId,
        generationId: generation.id,
      );
      if (url.isEmpty) throw const ApiException('试看地址为空');
      if (!mounted) return;
      if (generation.isImage) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              '第 ${generation.segmentNo ?? '-'} 段多宫格图'
              '${generation.requestSummary == null ? '' : '（${generation.requestSummary}）'}',
            ),
            content: SizedBox(
              width: 720,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    const Text('图片打不开', style: TextStyle(color: mutedText)),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('关闭'),
              ),
            ],
          ),
        );
      } else {
        openMelodeerMediaTab(url);
      }
    } catch (value) {
      _toast('试看失败：${readableError(value)}');
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> _reject(MelodeerMvSegment segment) async {
    final reason = await askReason(
      context,
      title: '判第 ${segment.segmentNo} 段不通过',
      message: '请填写不通过的原因（写进操作日志）。',
      confirmLabel: '下一步',
      danger: true,
    );
    if (reason == null || !mounted) return;
    final confirmed = await confirmMelodeerAction(
      context,
      title: '确认判不通过',
      message: '整条 MV 会下架，这条 MV 收过的积分全部退回给用户（含付费重做）。\n原因：$reason',
      confirmLabel: '确认不通过',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => busy = 's${segment.segmentNo}');
    try {
      final updated = await widget.repository.api.rejectMelodeerMvSegment(
        id: widget.mvId,
        segmentNo: segment.segmentNo,
        reason: reason,
      );
      if (!mounted) return;
      setState(() => detail = updated);
      _toast('第 ${segment.segmentNo} 段${melodeerMvRejectMessage(updated)}');
    } catch (value) {
      _toast('判不通过失败：${readableError(value)}');
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> _terminate() async {
    final reason = await askReason(
      context,
      title: '人工终止 MV ${widget.mvId}',
      message: '请填写终止原因（写进操作日志）。',
      confirmLabel: '下一步',
      danger: true,
    );
    if (reason == null || !mounted) return;
    final confirmed = await confirmMelodeerAction(
      context,
      title: '确认终止',
      message:
          '确认终止 MV ${widget.mvId}？终止后不能恢复。\n积分全部退回（已结算过又在重做的只取消正在进行的重做、退回这次，MV 仍是已完成）。\n原因：$reason',
      confirmLabel: '确认终止',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => busy = 'terminate');
    try {
      final updated = await widget.repository.api.terminateMelodeerMv(
        id: widget.mvId,
        reason: reason,
      );
      if (!mounted) return;
      setState(() => detail = updated);
      _toast(melodeerMvTerminateMessage(updated));
    } catch (value) {
      _toast('终止失败：${readableError(value)}');
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = detail;
    return DrawerScaffold(
      title: 'MV 详情',
      subtitle: 'MV 编号 ${widget.mvId}',
      footer: current == null || !canTerminateMelodeerMv(current.mv.status)
          ? null
          : Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PrimaryActionButton(
                  label: busy == 'terminate' ? '终止中…' : '人工终止',
                  icon: Icons.stop_circle_outlined,
                  danger: true,
                  onPressed: busy == null ? _terminate : null,
                ),
              ],
            ),
      children: [
        if (loading && current == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (error != null) ...[
          ErrorBanner(message: error!),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryActionButton(
              label: '重新加载',
              icon: Icons.refresh,
              onPressed: loading ? null : _load,
            ),
          ),
        ],
        if (current != null) ..._content(current),
      ],
    );
  }

  List<Widget> _content(MelodeerMvDetail detail) {
    final mv = detail.mv;
    final redos = detail.generations
        .where((item) => item.triggerType == 'PAID_REDO')
        .toList();
    return [
      DetailSection(
        title: '基本信息',
        children: [
          DetailRow(
            '状态:',
            '',
            valueWidget: StatusTag(
              melodeerLabel(melodeerMvStatusLabels, mv.status),
            ),
          ),
          DetailRow('用户:', mv.userId),
          DetailRow('作品 / 版本:', '${mv.workId} / 版本 ${mv.trackOrder ?? '-'}'),
          DetailRow('歌名:', mv.songTitle ?? '-'),
          DetailRow('风格:', mv.styleCode ?? '-'),
          DetailRow('清晰度:', _qualityLabel(detail.field('qualityTier'))),
          DetailRow('用户写的想法:', detail.field('userIdea') ?? '-'),
          DetailRow('语言:', detail.field('language') ?? '-'),
          DetailRow(
            '取歌:',
            '从 ${formatDurationMs(_int(detail.raw['startMs']))} 起 ${formatDurationMs(_int(detail.raw['durationMs']))}，${mv.segmentCount ?? '-'} 段（模型一次最长 ${detail.raw['segmentSeconds'] ?? '-'} 秒）',
          ),
          DetailRow('画面版本:', '${detail.raw['mediaVersion'] ?? '-'}'),
          DetailRow('失败原因:', detail.field('failureReason') ?? '-'),
          DetailRow('终止的管理员:', detail.field('terminatedByAdminId') ?? '-'),
          DetailRow('用户已删除:', mv.deleted ? '是' : '否'),
          DetailRow('创建时间:', formatMelodeerTime(mv.createdAt)),
          DetailRow('完成时间:', formatMelodeerRawTime(detail.raw['completedAt'])),
        ],
      ),
      DetailSection(
        title: '积分',
        children: [
          DetailRow('冻结:', '${mv.pricePoints ?? '-'} 积分'),
          DetailRow(
            '结算状态:',
            '',
            valueWidget: StatusTag(
              melodeerLabel(melodeerMvSettleLabels, mv.settleStatus),
            ),
          ),
          DetailRow('结算:', '${mv.settledPoints} 积分'),
          DetailRow('退回:', '${mv.refundedPoints} 积分'),
          DetailRow('结算原因:', detail.field('settleReason') ?? '-'),
          DetailRow('扣费单号:', detail.field('chargeOrderNo') ?? '-'),
          DetailRow('分镜费:', '${detail.raw['storyboardFeePoints'] ?? '-'} 积分'),
          DetailRow(
            '免费换图:',
            '${detail.raw['freeRedrawsUsed'] ?? 0} / ${detail.raw['freeRedrawsTotal'] ?? 0}',
          ),
          DetailRow(
            '付费重做:',
            redos.isEmpty
                ? '-'
                : redos
                      .map(
                        (item) =>
                            '第 ${item.segmentNo ?? '-'} 段 ${item.pricePoints ?? '-'} 积分（${melodeerLabel(melodeerMvGenerationLabels, item.status)}，${item.chargeOrderNo ?? '-'}）',
                      )
                      .join('\n'),
          ),
        ],
      ),
      DetailSection(
        title: '渠道和模型',
        children: [
          DetailRow(
            '拆镜头:',
            '${detail.field('textProvider') ?? '-'} / ${detail.field('textModel') ?? '-'}',
          ),
          DetailRow(
            '出分镜图:',
            '${detail.field('imageProvider') ?? '-'} / ${detail.field('imageModel') ?? '-'}',
          ),
          DetailRow(
            '出视频:',
            '${detail.field('videoProvider') ?? '-'} / ${detail.field('videoModel') ?? '-'}',
          ),
        ],
      ),
      _scriptSection(detail.script),
      DetailSection(
        title: '每一段（${detail.segments.length}）',
        children: [
          if (detail.segments.isEmpty)
            const EmptyState(label: '还没有拆好段')
          else
            AdminDataTable(
              minWidth: 1200,
              columns: const [
                '段号',
                '时间',
                '歌词',
                '镜头（格号　画面说明）',
                '图',
                '视频',
                '失败原因',
                '判不通过的人',
                '操作',
              ],
              rows: [
                for (final segment in detail.segments)
                  DataRow(
                    cells: [
                      DataCell(Text('${segment.segmentNo}')),
                      DataCell(
                        Text(
                          '${formatDurationMs(segment.startMs)}–${formatDurationMs(segment.endMs)}',
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 200,
                          child: Text(
                            segment.lyricText ?? '-',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 240,
                          child: Text(
                            segment.shots.isEmpty
                                ? '-'
                                : [
                                    '${segment.cellCount ?? segment.shots.length} 格',
                                    for (
                                      var i = 0;
                                      i < segment.shots.length;
                                      i++
                                    )
                                      if (segment.shots[i].caption != null)
                                        '${i + 1}　${segment.shots[i].caption}',
                                  ].join('\n'),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          melodeerLabel(
                            melodeerMvImageLabels,
                            segment.imageStatus,
                          ),
                        ),
                      ),
                      DataCell(
                        StatusTag(
                          melodeerLabel(
                            melodeerMvVideoLabels,
                            segment.videoStatus,
                          ),
                        ),
                      ),
                      DataCell(Text(segment.failureReason ?? '-')),
                      DataCell(Text(segment.rejectedByAdminId ?? '-')),
                      actionCell([
                        if (segment.imageGenerationId != null)
                          TextButton(
                            onPressed: busy == null
                                ? () => _previewSegmentImage(detail, segment)
                                : null,
                            child: Text(
                              busy == 'g${segment.imageGenerationId}'
                                  ? '取地址中…'
                                  : '看多宫格图',
                            ),
                          ),
                        if (canRejectMelodeerMvSegment(mv.status))
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFE11D48),
                            ),
                            onPressed: busy == null
                                ? () => _reject(segment)
                                : null,
                            child: Text(
                              busy == 's${segment.segmentNo}' ? '处理中…' : '判不通过',
                            ),
                          ),
                      ]),
                    ],
                  ),
              ],
            ),
        ],
      ),
      DetailSection(
        title: '出图出视频记录（${detail.generations.length}）',
        children: [
          if (detail.generations.isEmpty)
            const EmptyState(label: '还没有记录')
          else
            AdminDataTable(
              minWidth: 1300,
              columns: const [
                '段号',
                '类型',
                '触发',
                '状态',
                '渠道 / 模型',
                '请求要点',
                '耗时',
                '失败原因',
                '试看',
              ],
              rows: [
                for (final generation in detail.generations)
                  DataRow(
                    cells: [
                      DataCell(Text('${generation.segmentNo ?? '-'}')),
                      DataCell(Text(generation.isImage ? '图' : '视频')),
                      DataCell(
                        Text(
                          melodeerLabel(
                            melodeerMvTriggerLabels,
                            generation.triggerType,
                          ),
                        ),
                      ),
                      DataCell(
                        StatusTag(
                          melodeerLabel(
                            melodeerMvGenerationLabels,
                            generation.status,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${generation.provider ?? '-'}\n${generation.model ?? '-'}',
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 200,
                          child: Text(generation.requestSummary ?? '-'),
                        ),
                      ),
                      DataCell(
                        Text(
                          generation.elapsedMs == null
                              ? '-'
                              : '${(generation.elapsedMs! / 1000).toStringAsFixed(1)} 秒',
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 200,
                          child: Text(
                            generation.failureReason ?? '-',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      actionCell([
                        if (generation.hasMedia)
                          TextButton(
                            onPressed: busy == null
                                ? () => _preview(generation)
                                : null,
                            child: Text(
                              busy == 'g${generation.id}' ? '取地址中…' : '试看',
                            ),
                          )
                        else
                          const Text('没存下', style: TextStyle(color: mutedText)),
                      ]),
                    ],
                  ),
              ],
            ),
        ],
      ),
    ];
  }

  /// 剧本：故事线一段文字，镜头表（序号、时间、歌词、画面说明、英文画面描述、是否副歌）。
  Widget _scriptSection(MelodeerMvScript? script) {
    return DetailSection(
      title: '剧本（${script?.shots.length ?? 0} 个镜头）',
      children: [
        if (script == null)
          const EmptyState(label: '还没有剧本')
        else ...[
          DetailRow('故事线:', script.storyline ?? '-'),
          if (script.shots.isEmpty)
            const EmptyState(label: '剧本里没有镜头')
          else
            AdminDataTable(
              minWidth: 1100,
              columns: const ['序号', '时间', '歌词', '画面说明', '英文画面描述', '副歌'],
              rows: [
                for (final shot in script.shots)
                  DataRow(
                    cells: [
                      DataCell(Text('${shot.shotNo ?? '-'}')),
                      DataCell(
                        Text(
                          '${formatDurationMs(shot.startMs)}–${formatDurationMs(shot.endMs)}',
                        ),
                      ),
                      DataCell(
                        SizedBox(width: 180, child: Text(shot.lyric ?? '-')),
                      ),
                      DataCell(
                        SizedBox(width: 160, child: Text(shot.caption ?? '-')),
                      ),
                      DataCell(
                        SizedBox(
                          width: 320,
                          child: Text(shot.visualPrompt ?? '-'),
                        ),
                      ),
                      DataCell(Text(shot.chorus ? '是' : '否')),
                    ],
                  ),
              ],
            ),
        ],
      ],
    );
  }

  String _qualityLabel(String? tier) {
    if (tier == null) return '-';
    final label = melodeerMvQualityTiers[tier];
    return label == null ? tier : '$label（$tier）';
  }

  int? _int(Object? value) => (value as num?)?.toInt();
}
