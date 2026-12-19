import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.repository, this.onNavigate});

  final AdminRepository repository;
  final ValueChanged<AdminSection>? onNavigate;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  AdminDashboardOverview? overview;
  String? error;
  bool loading = true;
  int presetDays = 7;
  late DateTime from;
  late DateTime to;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    to = DateTime(now.year, now.month, now.day);
    from = to.subtract(const Duration(days: 6));
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.repository.api.dashboardOverview(
        from: from,
        to: to,
      );
      if (!mounted) return;
      setState(() => overview = result);
    } catch (value) {
      if (!mounted) return;
      setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 3)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(start: from, end: to),
      helpText: '选择工作台日期范围（最多 31 天）',
    );
    if (picked == null || !mounted) return;
    if (picked.duration.inDays + 1 > 31) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('自定义日期范围不能超过 31 天')));
      return;
    }
    setState(() {
      from = picked.start;
      to = picked.end;
      presetDays = 0;
    });
    await _load();
  }

  Future<void> _usePreset(int days) async {
    final now = DateTime.now();
    setState(() {
      presetDays = days;
      to = DateTime(now.year, now.month, now.day);
      from = to.subtract(Duration(days: days - 1));
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading && overview == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && overview == null) {
      return PageBody(
        children: [
          const AdminPageHeader(
            title: '工作台 / 数据概览',
            subtitle: '实时掌握当前 App 的用户、交易与系统健康状况。',
          ),
          ErrorBanner(message: error!),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('重新加载'),
            ),
          ),
        ],
      );
    }
    final data = overview!;
    final summary = data.summary;
    return RefreshIndicator(
      onRefresh: _load,
      child: PageBody(
        children: [
          AdminPageHeader(
            title: '工作台 / 数据概览',
            subtitle: '实时掌握当前 App 的运营数据；支付统计排除测试账号、Apple 沙盒与 Google Play 测试订单。',
            actions: [
              OutlinedButton.icon(
                onPressed: loading ? null : _pickRange,
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text('${_date(from)}  ~  ${_date(to)}'),
              ),
              _PresetButton(
                label: '近 7 天',
                selected: presetDays == 7,
                onPressed: loading ? null : () => _usePreset(7),
              ),
              _PresetButton(
                label: '近 30 天',
                selected: presetDays == 30,
                onPressed: loading ? null : () => _usePreset(30),
              ),
            ],
          ),
          if (error != null) ErrorBanner(message: error!),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 12.0;
              final columns = constraints.maxWidth >= 1180
                  ? 6
                  : constraints.maxWidth >= 760
                  ? 3
                  : constraints.maxWidth >= 480
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  _metric(
                    width,
                    '总用户',
                    _number(summary.totalUsers),
                    Icons.group_outlined,
                    data.comparisons['totalUsers'],
                  ),
                  _metric(
                    width,
                    '今日新增',
                    _number(summary.newUsersToday),
                    Icons.person_add_alt_1_outlined,
                    data.comparisons['newUsersToday'],
                  ),
                  SummaryMetricCard(
                    width: width,
                    label: '今日登录用户',
                    value: _number(summary.loginUsersToday),
                    icon: Icons.bolt_outlined,
                    accent: const Color(0xFF7F56D9),
                  ),
                  _metric(
                    width,
                    '今日支付订单',
                    _number(summary.ordersToday),
                    Icons.receipt_long_outlined,
                    data.comparisons['ordersToday'],
                  ),
                  _metric(
                    width,
                    '今日收入',
                    '¥${(summary.revenueTodayCents / 100).toStringAsFixed(2)}',
                    Icons.currency_yen,
                    data.comparisons['revenueTodayCents'],
                    accent: const Color(0xFF079455),
                  ),
                  _metric(
                    width,
                    '短信登录成功率',
                    '${(summary.smsLoginSuccessRate * 100).toStringAsFixed(1)}%',
                    Icons.shield_outlined,
                    data.comparisons['smsLoginSuccessRate'],
                    accent: const Color(0xFF079455),
                  ),
                ],
              );
            },
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final charts = <Widget>[
                TrendChart(
                  title: '新增用户',
                  labels: data.userTrend.map((item) => item.label).toList(),
                  values: data.userTrend
                      .map((item) => item.value.toDouble())
                      .toList(),
                  color: primaryBlue,
                ),
                TrendChart(
                  title: '支付订单',
                  labels: data.orderTrend.map((item) => item.label).toList(),
                  values: data.orderTrend
                      .map((item) => item.value.toDouble())
                      .toList(),
                  color: const Color(0xFF7F7CFF),
                  bar: true,
                ),
                _AppStatusCard(status: data.appStatus),
              ];
              if (constraints.maxWidth >= 1060) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: charts[0]),
                    const SizedBox(width: 12),
                    Expanded(flex: 4, child: charts[1]),
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: charts[2]),
                  ],
                );
              }
              return Column(
                children: [
                  charts[0],
                  const SizedBox(height: 12),
                  charts[1],
                  const SizedBox(height: 12),
                  charts[2],
                ],
              );
            },
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final alerts = _AlertsCard(
                data: data,
                loading: loading,
                onLoad: _load,
              );
              final quick = _QuickActions(onNavigate: widget.onNavigate);
              return constraints.maxWidth >= 900
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 2, child: alerts),
                        const SizedBox(width: 12),
                        Expanded(child: quick),
                      ],
                    )
                  : Column(
                      children: [alerts, const SizedBox(height: 12), quick],
                    );
            },
          ),
        ],
      ),
    );
  }

  SummaryMetricCard _metric(
    double width,
    String label,
    String value,
    IconData icon,
    AdminDashboardComparison? comparison, {
    Color accent = primaryBlue,
  }) {
    return SummaryMetricCard(
      width: width,
      label: label,
      value: value,
      icon: icon,
      delta: comparison?.deltaRate,
      deltaLabel: comparison?.comparisonLabel,
      accent: accent,
    );
  }
}

class _PresetButton extends StatelessWidget {
  const _PresetButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return selected
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton(onPressed: onPressed, child: Text(label));
  }
}

class _AppStatusCard extends StatelessWidget {
  const _AppStatusCard({required this.status});

  final AdminDashboardAppStatus status;

  @override
  Widget build(BuildContext context) {
    return ShellCard(
      title: '当前 App 运营状态',
      trailing: StatusTag(
        status.apiStatus == 'AVAILABLE' ? '运行正常' : status.apiStatus,
        color: const Color(0xFF079455),
      ),
      child: SizedBox(
        height: 250,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7797FF), primaryBlue],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.piano, color: Colors.white, size: 31),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status.displayName.isEmpty
                            ? status.appCode
                            : status.displayName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        status.appCode,
                        style: const TextStyle(color: mutedText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            DetailRow(
              '当前版本',
              status.latestVersion.isEmpty ? '未配置' : status.latestVersion,
            ),
            DetailRow('版本策略', status.versionPolicyEnabled ? '已启用' : '未启用'),
            DetailRow('API 状态', status.apiStatus),
          ],
        ),
      ),
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({
    required this.data,
    required this.loading,
    required this.onLoad,
  });

  final AdminDashboardOverview data;
  final bool loading;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    return ShellCard(
      title: '异常提醒',
      trailing: TextButton.icon(
        onPressed: loading ? null : onLoad,
        icon: const Icon(Icons.refresh, size: 17),
        label: const Text('刷新'),
      ),
      child: data.alerts.isEmpty
          ? const EmptyState(label: '当前没有异常提醒')
          : Column(
              children: [
                for (final alert in data.alerts)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      alert.severity.toUpperCase() == 'DANGER'
                          ? Icons.error_outline
                          : Icons.warning_amber_rounded,
                      color: semanticColor(alert.severity),
                    ),
                    title: Text(alert.message),
                    subtitle: Text(
                      '${alert.type}${alert.targetId == null ? '' : ' · ${alert.targetId}'}',
                    ),
                  ),
              ],
            ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onNavigate});

  final ValueChanged<AdminSection>? onNavigate;

  @override
  Widget build(BuildContext context) {
    const actions = <(String, IconData, AdminSection)>[
      ('用户查询', Icons.person_search_outlined, AdminSection.users),
      ('订单查询', Icons.receipt_long_outlined, AdminSection.orders),
      ('资源管理', Icons.folder_outlined, AdminSection.resources),
      ('曲库管理', Icons.library_music_outlined, AdminSection.solfeggioCatalog),
    ];
    return ShellCard(
      title: '快捷入口',
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.55,
        children: [
          for (final action in actions)
            InkWell(
              onTap: onNavigate == null ? null : () => onNavigate!(action.$3),
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: lineColor),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(action.$2, color: primaryBlue),
                    const SizedBox(height: 7),
                    Text(
                      action.$1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _date(DateTime value) {
  String two(int number) => number.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)}';
}

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);
