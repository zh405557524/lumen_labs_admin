import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../page_helpers.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  Widget build(BuildContext context) {
    final stats = repository.dashboardStats();
    const labels = [
      '05-14',
      '05-15',
      '05-16',
      '05-17',
      '05-18',
      '05-19',
      '05-20',
    ];
    return PageBody(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = (constraints.maxWidth - 48) / 3;
            return Wrap(
              spacing: 24,
              runSpacing: 24,
              children: [
                _StatCard(
                  width: itemWidth,
                  label: '今日新增用户',
                  value: '${stats.newUsersToday}',
                  icon: Icons.group_add_outlined,
                  color: primaryBlue,
                ),
                _StatCard(
                  width: itemWidth,
                  label: '今日登录用户',
                  value: stats.loginUsersToday.toString(),
                  icon: Icons.verified_user_outlined,
                  color: const Color(0xFF16A34A),
                ),
                _StatCard(
                  width: itemWidth,
                  label: '今日订单数',
                  value: '${stats.ordersToday}',
                  icon: Icons.shopping_cart_outlined,
                  color: const Color(0xFF9333EA),
                ),
                _StatCard(
                  width: itemWidth,
                  label: '今日收入',
                  value: moneyFromCents(stats.revenueTodayCents),
                  icon: Icons.attach_money,
                  color: const Color(0xFFEA580C),
                ),
                _StatCard(
                  width: itemWidth,
                  label: '验证码发送次数',
                  value: '${stats.smsSentToday}',
                  icon: Icons.chat_bubble_outline,
                  color: const Color(0xFF0891B2),
                ),
                _StatCard(
                  width: itemWidth,
                  label: '验证码登录成功率',
                  value: percent(stats.smsLoginSuccessRate),
                  icon: Icons.verified_outlined,
                  color: const Color(0xFF059669),
                ),
              ],
            );
          },
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Wrap(
              spacing: 24,
              runSpacing: 24,
              children: [
                SizedBox(
                  width: width > 900 ? (width - 24) / 2 : width,
                  child: const TrendChart(
                    title: '用户增长趋势',
                    labels: labels,
                    values: [820, 940, 900, 1030, 1120, 1210, 1260],
                    color: Color(0xFF3B82F6),
                  ),
                ),
                SizedBox(
                  width: width > 900 ? (width - 24) / 2 : width,
                  child: const TrendChart(
                    title: '订单趋势',
                    labels: labels,
                    values: [64, 78, 83, 71, 96, 89, 90],
                    color: Color(0xFF8B5CF6),
                    bar: true,
                  ),
                ),
              ],
            );
          },
        ),
        ShellCard(
          title: '异常提醒',
          child: Column(
            children: const [
              _AlertRow(
                label: '验证码发送失败：手机号 138****5678，错误原因：短信通道异常',
                time: '10分钟前',
                danger: true,
              ),
              _AlertRow(
                label: '支付失败订单：订单号 #202605200001，金额 ¥199，需人工处理',
                time: '25分钟前',
              ),
              _AlertRow(
                label: '异常登录：IP 120.79.23.45 在1分钟内尝试登录5次',
                time: '1小时前',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width.clamp(280, 520),
      height: 150,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: mutedText,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      value,
                      style: const TextStyle(
                        color: inkColor,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.label,
    required this.time,
    this.danger = false,
  });

  final String label;
  final String time;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? const Color(0xFFE11D48) : const Color(0xFF374151);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        border: Border.all(color: lineColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(time, style: const TextStyle(color: mutedText)),
        ],
      ),
    );
  }
}
