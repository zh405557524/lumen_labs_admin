import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../core/formatters.dart';
import '../../../data/admin_repository.dart';
import '../../../models/melodeer_models.dart';
import 'melodeer_audio_stub.dart'
    if (dart.library.js_interop) 'melodeer_audio_web.dart';

/// 小鹿写歌后台页面共用的展示和试听工具。

/// 任务状态中文名。
const melodeerTaskStatusLabels = <String, String>{
  'CREATED': '已创建',
  'POINTS_FROZEN': '已冻结积分',
  'GENERATING': '生成中',
  'SUCCEEDED': '成功',
  'FAILED': '失败',
};

/// 写法中文名。
const melodeerModeLabels = <String, String>{
  'simple': '一句话写歌',
  'custom': '自己写词',
  'cover': '改编',
  'scenario': '情景写歌',
};

/// 失败分类中文名。
const melodeerFailureLabels = <String, String>{
  'CONTENT': '内容',
  'TIMEOUT': '超时',
  'PROVIDER': '渠道',
  'SYSTEM': '系统',
};

/// 结算状态中文名。
const melodeerSettlementLabels = <String, String>{
  'NONE': '没冻结',
  'FROZEN': '冻结中',
  'SETTLED': '已结算',
  'REFUNDED': '已退回',
};

/// 审核状态中文名。
const melodeerReviewLabels = <String, String>{
  'PENDING_REVIEW': '待人工审核',
  'REVIEW_ERROR': '审核异常',
  'APPROVED': '通过',
  'REJECTED': '不通过',
};

/// 用户看到的作品状态中文名。
const melodeerDisplayLabels = <String, String>{
  'GENERATING': '生成中',
  'IN_REVIEW': '审核中',
  'READY': '可播放',
  'REJECTED': '不通过',
  'FAILED': '失败',
};

/// 作品类型中文名。
const melodeerSongTypeLabels = <String, String>{
  'SONG': '歌曲',
  'INSTRUMENTAL': '纯音乐',
  'COVER': '改编',
};

String melodeerLabel(Map<String, String> labels, String? code) {
  if (code == null || code.isEmpty) return '-';
  return labels[code] ?? code;
}

/// UTC 时间转本地显示。
String formatMelodeerTime(DateTime? value) =>
    value == null ? '-' : formatDate(value.toLocal());

/// 后端 UTC 时间字符串转本地显示。
String formatMelodeerRawTime(Object? value) =>
    formatMelodeerTime(parseMelodeerUtc(value));

/// 毫秒时长转 `m:ss`。
String formatDurationMs(int? ms) {
  if (ms == null || ms <= 0) return '-';
  final seconds = ms ~/ 1000;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// 把 JSON 值格式化成多行文字；空时返回 `-`。
String prettyJson(Object? value) {
  if (value == null) return '-';
  if (value is String) {
    try {
      return const JsonEncoder.withIndent('  ').convert(jsonDecode(value));
    } catch (_) {
      return value.isEmpty ? '-' : value;
    }
  }
  return const JsonEncoder.withIndent('  ').convert(value);
}

/// 一块可选中的等宽文字（JSON、歌词、报错）。
class MonoBlock extends StatelessWidget {
  const MonoBlock(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SelectableText(
        text,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }
}

/// 后台试听：同一时间只播一个版本；地址每次现取（10 分钟有效）。
class MelodeerAudioPlayer {
  MelodeerAudioPlayer._();

  static final MelodeerAudioPlayer instance = MelodeerAudioPlayer._();

  final BrowserAudio _audio = BrowserAudio();
  String? playingTrackId;

  /// 播放指定版本；正在播放同一版本时停止。返回现在是否在播放。
  Future<bool> toggle({
    required AdminRepository repository,
    required String workId,
    required String trackId,
  }) async {
    if (playingTrackId == trackId) {
      stop();
      return false;
    }
    stop();
    final url = await repository.api.melodeerPlayUrl(
      workId: workId,
      trackId: trackId,
    );
    if (url.isEmpty) throw const ApiException('试听地址为空');
    playingTrackId = trackId;
    await _audio.play(url);
    return true;
  }

  void stop() {
    _audio.stop();
    playingTrackId = null;
  }
}

/// 作品的版本列表：每个版本显示状态、时长、歌词，可试听；可选地带单个版本审核按钮。
class MelodeerTrackList extends StatefulWidget {
  const MelodeerTrackList({
    super.key,
    required this.repository,
    required this.workId,
    required this.tracks,
    this.onReviewTrack,
  });

  final AdminRepository repository;
  final String workId;
  final List<MelodeerTrack> tracks;

  /// 单个版本审核（REJECT / RESTORE）；为空时不显示审核按钮。
  final Future<void> Function(MelodeerTrack track, String action)?
  onReviewTrack;

  @override
  State<MelodeerTrackList> createState() => _MelodeerTrackListState();
}

class _MelodeerTrackListState extends State<MelodeerTrackList> {
  String? loadingTrackId;

  @override
  void dispose() {
    MelodeerAudioPlayer.instance.stop();
    super.dispose();
  }

  Future<void> _toggle(MelodeerTrack track) async {
    setState(() => loadingTrackId = track.id);
    try {
      await MelodeerAudioPlayer.instance.toggle(
        repository: widget.repository,
        workId: widget.workId,
        trackId: track.id,
      );
    } catch (error) {
      MelodeerAudioPlayer.instance.stop();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('试听失败：${readableError(error)}')));
      }
    } finally {
      if (mounted) setState(() => loadingTrackId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tracks.isEmpty) {
      return const EmptyState(label: '还没有产出版本');
    }
    final playing = MelodeerAudioPlayer.instance.playingTrackId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final track in widget.tracks)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE4E7EC)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '版本 ${track.order}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    StatusTag(
                      melodeerLabel(melodeerReviewLabels, track.reviewStatus),
                    ),
                    StatusTag('转存 ${track.storageStatus}'),
                    Text(formatDurationMs(track.durationMs)),
                    if (track.reviewReason != null)
                      Text(
                        '原因：${track.reviewReason}',
                        style: const TextStyle(color: mutedText),
                      ),
                    const SizedBox(width: 8),
                    if (track.audioAvailable)
                      OutlinedButton.icon(
                        onPressed: loadingTrackId == null
                            ? () => _toggle(track)
                            : null,
                        icon: Icon(
                          playing == track.id
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_outline,
                        ),
                        label: Text(
                          loadingTrackId == track.id
                              ? '取地址中…'
                              : playing == track.id
                              ? '停止'
                              : '试听',
                        ),
                      )
                    else
                      const Text(
                        '文件已清理或没存下',
                        style: TextStyle(color: mutedText),
                      ),
                    if (widget.onReviewTrack != null &&
                        track.storageStatus == 'STORED')
                      track.reviewStatus == 'REJECTED'
                          ? TextButton(
                              onPressed: () =>
                                  widget.onReviewTrack!(track, 'RESTORE'),
                              child: const Text('恢复这个版本'),
                            )
                          : TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFE11D48),
                              ),
                              onPressed: () =>
                                  widget.onReviewTrack!(track, 'REJECT'),
                              child: const Text('这个版本不通过'),
                            ),
                  ],
                ),
                if (track.failureReason != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '失败原因：${track.failureReason}',
                    style: const TextStyle(color: Color(0xFFB91C1C)),
                  ),
                ],
                const SizedBox(height: 8),
                MonoBlock(track.lyrics ?? '（没有歌词）'),
              ],
            ),
          ),
      ],
    );
  }
}

/// 数字分页条。
class MelodeerPager extends StatelessWidget {
  const MelodeerPager({
    super.key,
    required this.page,
    required this.hasMore,
    required this.loading,
    required this.onPage,
  });

  final int page;
  final bool hasMore;
  final bool loading;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: loading || page <= 1 ? null : () => onPage(page - 1),
            child: const Text('上一页'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text('第 $page 页'),
          ),
          OutlinedButton(
            onPressed: loading || !hasMore ? null : () => onPage(page + 1),
            child: const Text('下一页'),
          ),
        ],
      ),
    );
  }
}

/// 二次确认弹框；返回是否确认。
Future<bool> confirmMelodeerAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 480,
        child: Text(
          message,
          style: const TextStyle(color: mutedText, height: 1.5),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48))
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// MV 状态中文名（data-model 3.7“用户看到”）。
const melodeerMvStatusLabels = <String, String>{
  'STORYBOARDING': '分镜中',
  'AWAITING_CONFIRM': '等你确认',
  'GENERATING': '生成中',
  'READY_TO_COMPOSE': '待合成',
  'COMPLETED': '已完成',
  'ABANDONED': '已放弃',
  'FAILED': '失败（已退回）',
  'TERMINATED': '已终止',
};

/// MV 分镜图状态中文名。
const melodeerMvImageLabels = <String, String>{
  'PENDING': '等出图',
  'GENERATING': '出图中',
  'READY': '已出图',
  'FAILED': '出图失败',
};

/// MV 片段视频状态中文名。
const melodeerMvVideoLabels = <String, String>{
  'WAITING': '等生成',
  'GENERATING': '生成中',
  'READY': '已出视频',
  'FAILED': '失败',
  'REJECTED': '内容未通过审核',
  'USE_IMAGE': '用分镜图顶上',
};

/// MV 结算状态中文名。
const melodeerMvSettleLabels = <String, String>{
  'NONE': '冻结中（没结算）',
  'SETTLED': '已结算',
  'REFUNDED': '全额退回',
};

/// MV 出图出视频的触发方式中文名。
const melodeerMvTriggerLabels = <String, String>{
  'INITIAL': '第一次',
  'REDRAW': '免费换图',
  'REPLACE_FAILED': '没出来的图重出',
  'RETRY_FAILED': '失败片段免费重做',
  'PAID_REDO': '付费重做',
};

/// MV 出图出视频记录状态中文名。
const melodeerMvGenerationLabels = <String, String>{
  'SUBMITTED': '进行中',
  'SUCCEEDED': '成功',
  'FAILED': '失败',
};

/// 本地日期输入框里的 `yyyy-MM-ddTHH:mm:ss`（本地时间）解析成 DateTime；空返回 null。
DateTime? parseLocalFilterTime(String raw) {
  final value = raw.trim();
  return value.isEmpty ? null : DateTime.tryParse(value);
}
