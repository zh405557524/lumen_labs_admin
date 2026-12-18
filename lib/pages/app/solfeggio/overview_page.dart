import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../core/formatters.dart';
import '../../../data/admin_repository.dart';
import '../../../models/solfeggio_overview_models.dart';
import '../../page_helpers.dart';

/// 钢琴视奏数据概览页（AD-02）：今天 / 近 7 天 / 近 30 天的用户、会员、导入、练习四组数字，
/// 不含金额，只看不操作。
///
/// 进页和切换区间时请求，只认最后一次请求的结果；切换中保留旧数字并转圈。
class SolfeggioOverviewPage extends StatefulWidget {
  const SolfeggioOverviewPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<SolfeggioOverviewPage> createState() => _SolfeggioOverviewPageState();
}

class _SolfeggioOverviewPageState extends State<SolfeggioOverviewPage> {
  SolfeggioOverviewRange range = SolfeggioOverviewRange.today;
  SolfeggioOverview? overview;
  String? error;
  bool loading = false;

  /// 每次请求加一；回来的结果序号不是最新的就丢掉。
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final seq = ++_requestSeq;
    final requested = range;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await widget.repository.loadSolfeggioOverview(requested);
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        overview = value;
        loading = false;
      });
    } catch (failure) {
      if (!mounted || seq != _requestSeq) return;
      if (failure is ApiException && failure.code == '-400') {
        // 区间无效：提示后回到“今天”重查（计划 F-02 第 4 条）。
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('区间无效')));
        setState(() {
          range = SolfeggioOverviewRange.today;
          loading = false;
        });
        if (requested != SolfeggioOverviewRange.today) await _load();
        return;
      }
      setState(() {
        error = _errorText(failure);
        loading = false;
      });
    }
  }

  void _select(int index) {
    final next = SolfeggioOverviewRange.values[index];
    if (next == range && !loading && error == null) return;
    setState(() => range = next);
    _load();
  }

  String _errorText(Object failure) {
    if (failure is ApiException &&
        (failure.code == '-403' || failure.statusCode == 403)) {
      return '没有权限';
    }
    return '加载失败';
  }

  String _subtitle() {
    final value = overview;
    if (value == null) {
      return '按洛杉矶时间的自然日统计，只数服务端有的数据，不含金额、测试用户。';
    }
    final period = value.fromDate == value.toDate
        ? (value.fromDate ?? '-')
        : '${value.fromDate ?? '-'} ～ ${value.toDate ?? '-'}';
    return '$period（洛杉矶日期）· 计算于 '
        '${formatLosAngelesDateTime(value.generatedAt)}（洛杉矶时间）· 不含金额、测试用户';
  }

  @override
  Widget build(BuildContext context) {
    final value = overview;
    return PageBody(
      children: [
        AdminPageHeader(
          title: '内容与资源 / 钢琴视奏数据概览',
          subtitle: _subtitle(),
          actions: [
            if (loading)
              const SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            SegmentedTabs(
              tabs: [
                for (final item in SolfeggioOverviewRange.values) item.label,
              ],
              selected: range.index,
              onChanged: _select,
            ),
          ],
        ),
        if (error != null) _errorRow(error!),
        if (value != null)
          ..._groups(value)
        else if (loading)
          const SizedBox(
            height: 240,
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _errorRow(String message) {
    // 没有权限时重试无意义，不给“重试”按钮。
    if (message == '没有权限') return ErrorBanner(message: message);
    return Row(
      children: [
        Expanded(child: ErrorBanner(message: message)),
        const SizedBox(width: 10),
        SecondaryActionButton(label: '重试', onPressed: loading ? null : _load),
      ],
    );
  }

  List<Widget> _groups(SolfeggioOverview value) {
    final users = value.users;
    final members = value.members;
    final imports = value.imports;
    final practice = value.practice;
    return [
      _group('用户', [
        _Metric('累计用户', users.total, Icons.people_alt_outlined),
        _Metric('游客', users.guests, Icons.person_outline),
        _Metric('正式账号', users.registered, Icons.verified_user_outlined),
        _Metric('新增账号', users.newUsers, Icons.person_add_alt_1_outlined),
        _Metric('活跃账号', users.activeUsers, Icons.bolt_outlined),
        _Metric(
          'iOS',
          users.osIos,
          Icons.phone_iphone,
          ratio: share(users.osIos, users.total),
        ),
        _Metric(
          'Android',
          users.osAndroid,
          Icons.android,
          ratio: share(users.osAndroid, users.total),
        ),
        _Metric(
          '系统未知',
          users.osUnknown,
          Icons.help_outline,
          ratio: share(users.osUnknown, users.total),
        ),
      ]),
      _group('会员', [
        _Metric('有效会员', members.active, Icons.workspace_premium_outlined),
        _Metric('成功订单合计', members.paidTotal, Icons.receipt_long_outlined),
        _Metric('月卡', members.monthly, Icons.calendar_view_month_outlined),
        _Metric('季卡', members.quarterly, Icons.date_range_outlined),
        _Metric('年卡', members.yearly, Icons.event_available_outlined),
        _Metric('退款', members.refunds, Icons.undo_outlined),
      ]),
      _group('导入', [
        _Metric('新建任务', imports.created, Icons.upload_file_outlined),
        _Metric('识别成功', imports.succeeded, Icons.task_alt),
        _Metric('失败', imports.failed, Icons.error_outline),
        _Metric('现在待用户检查', imports.waitingConfirm, Icons.fact_check_outlined),
      ]),
      _group('练习', [
        _Metric('练习合计', practice.total, Icons.piano),
        _Metric('识音', practice.note, Icons.music_note_outlined),
        _Metric('视奏', practice.sightReading, Icons.menu_book_outlined),
        _Metric('和弦', practice.chord, Icons.queue_music_outlined),
        _Metric('歌曲', practice.song, Icons.library_music_outlined),
      ]),
    ];
  }

  Widget _group(String title, List<_Metric> metrics) {
    return ShellCard(
      title: title,
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 12.0;
          final columns = constraints.maxWidth >= 1100
              ? 4
              : constraints.maxWidth >= 640
              ? 3
              : 2;
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final metric in metrics)
                SummaryMetricCard(
                  width: width,
                  label: metric.ratio == null
                      ? metric.label
                      : '${metric.label}（${(metric.ratio! * 100).toStringAsFixed(1)}%）',
                  value: '${metric.value}',
                  icon: metric.icon,
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 一张数字卡：标签、数值、图标，可选占比（0～1）。
class _Metric {
  const _Metric(this.label, this.value, this.icon, {this.ratio});

  final String label;
  final int value;
  final IconData icon;
  final double? ratio;
}
