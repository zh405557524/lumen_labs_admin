import 'package:flutter/material.dart';

import '../core/admin_ui.dart';
import '../core/api_client.dart';
import '../core/formatters.dart';
import '../data/admin_repository.dart';
import '../models/admin_models.dart';
import 'app/catsinger/song_config_page.dart';
import 'app/narrate/hot_cases_page.dart';
import 'app/narrate/works_page.dart';
import 'app/solfeggio/catalog_page.dart';
import 'common/dashboard_page.dart';
import 'common/ai_billing_page.dart';
import 'common/feedback_page.dart';
import 'common/invite_page.dart';
import 'common/members_page.dart';
import 'common/orders_page.dart';
import 'common/points_page.dart';
import 'common/redeem_codes_page.dart';
import 'common/sms_debug_page.dart';
import 'common/system_page.dart';
import 'common/task_center_page.dart';
import 'common/users_page.dart';
import 'common/version_update_page.dart';

class ShellPage extends StatefulWidget {
  const ShellPage({
    super.key,
    required this.api,
    required this.admin,
    required this.demoMode,
    this.environmentOverride,
    required this.onLogout,
    required this.onChangePassword,
  });

  final ApiClient api;
  final AdminInfo admin;
  final bool demoMode;
  final EnvironmentType? environmentOverride;
  final Future<void> Function() onLogout;
  final VoidCallback onChangePassword;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  late final AdminRepository repository;
  AdminSection selected = AdminSection.dashboard;
  bool _repositoryRebuildScheduled = false;

  @override
  void initState() {
    super.initState();
    repository = AdminRepository(
      api: widget.api,
      operator: widget.admin.username,
      demoMode: widget.demoMode,
    );
    if (widget.demoMode) {
      repository.ensureSeeded();
      repository.loadAppOptions().catchError((_) => <AdminAppOption>[]);
    } else {
      repository.loadAppOptions().catchError((_) => <AdminAppOption>[]);
      repository.ensureReferenceData();
      repository.loadUsers();
      repository.loadMemberPackages();
    }
    repository.addListener(_scheduleRepositoryRebuild);
  }

  @override
  void dispose() {
    repository.removeListener(_scheduleRepositoryRebuild);
    super.dispose();
  }

  void _scheduleRepositoryRebuild() {
    if (_repositoryRebuildScheduled) {
      return;
    }
    _repositoryRebuildScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _repositoryRebuildScheduled = false;
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final environment =
        widget.environmentOverride ??
        environmentFromBaseUrl(widget.api.baseUrl);
    final visibleItems = _visibleNavItemsForAppCode(repository.selectedAppCode);
    final effectiveSelected =
        isAdminSectionVisibleForAppCode(selected, repository.selectedAppCode)
        ? selected
        : AdminSection.dashboard;
    return Scaffold(
      body: Row(
        children: [
          _Sidebar(
            items: visibleItems,
            selected: effectiveSelected,
            onChanged: (value) => setState(() => selected = value),
          ),
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  section: effectiveSelected,
                  admin: widget.admin,
                  demoMode: widget.demoMode,
                  environment: environment,
                  apps: repository.appOptions,
                  selectedAppCode: repository.selectedAppCode,
                  appLoading: repository.appOptionsLoading,
                  appError: repository.appOptionsError,
                  onAppChanged: _switchApp,
                  onLogout: widget.onLogout,
                  onChangePassword: widget.onChangePassword,
                ),
                Expanded(child: _pageFor(effectiveSelected)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageFor(AdminSection section) {
    final effectiveSection =
        isAdminSectionVisibleForAppCode(section, repository.selectedAppCode)
        ? section
        : AdminSection.dashboard;
    final child = switch (effectiveSection) {
      AdminSection.dashboard => DashboardPage(repository: repository),
      AdminSection.users => UsersPage(repository: repository),
      AdminSection.members => MembersPage(repository: repository),
      AdminSection.points => PointsPage(repository: repository),
      AdminSection.modelProviders => AiBillingPage(
        repository: repository,
        initialTab: 0,
      ),
      AdminSection.aiModels => AiBillingPage(
        repository: repository,
        initialTab: 1,
      ),
      AdminSection.pointBilling => AiBillingPage(
        repository: repository,
        initialTab: 2,
      ),
      AdminSection.taskCenter => TaskCenterPage(repository: repository),
      AdminSection.orders => OrdersPage(repository: repository),
      AdminSection.redeemCodes => RedeemCodesPage(repository: repository),
      AdminSection.invite => InvitePage(repository: repository),
      AdminSection.works => WorksPage(
        repository: repository,
        onNavigate: (value) => setState(() => selected = value),
      ),
      AdminSection.songConfig => SongConfigPage(repository: repository),
      AdminSection.hotCases => HotCasesPage(repository: repository),
      AdminSection.solfeggioCatalog => SolfeggioCatalogPage(
        repository: repository,
      ),
      AdminSection.feedback => FeedbackPage(repository: repository), //用户反馈列表页面
      AdminSection.smsDebug => SmsDebugPage(
        repository: repository,
        environment:
            widget.environmentOverride ??
            environmentFromBaseUrl(widget.api.baseUrl),
      ),
      AdminSection.versionUpdate => VersionUpdatePage(repository: repository),
      AdminSection.system => SystemPage(repository: repository),
    };
    return KeyedSubtree(
      key: ValueKey('${effectiveSection.name}-${repository.selectedAppCode}'),
      child: child,
    );
  }

  void _switchApp(String? appCode) {
    if (appCode == null || appCode.trim().isEmpty) {
      return;
    }
    setState(() {
      repository.switchAppCode(appCode);
      if (!isAdminSectionVisibleForAppCode(
        selected,
        repository.selectedAppCode,
      )) {
        selected = AdminSection.dashboard;
      }
    });
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<_NavItem> items;
  final AdminSection selected;
  final ValueChanged<AdminSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      color: sidebarColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 88,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
              ),
            ),
            child: const Text(
              'Lumen Labs Admin',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 22),
              children: [
                for (final item in items)
                  _NavTile(
                    item: item,
                    selected: selected == item.section,
                    onTap: () => onChanged(item.section),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: selected ? primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                item.icon,
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.74),
                size: 26,
              ),
              const SizedBox(width: 16),
              Text(
                item.label,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.74),
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.section,
    required this.admin,
    required this.demoMode,
    required this.environment,
    required this.apps,
    required this.selectedAppCode,
    required this.appLoading,
    required this.appError,
    required this.onAppChanged,
    required this.onLogout,
    required this.onChangePassword,
  });

  final AdminSection section;
  final AdminInfo admin;
  final bool demoMode;
  final EnvironmentType environment;
  final List<AdminAppOption> apps;
  final String selectedAppCode;
  final bool appLoading;
  final String? appError;
  final ValueChanged<String?> onAppChanged;
  final Future<void> Function() onLogout;
  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 88,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        children: [
          Text(
            _titleFor(section),
            style: const TextStyle(
              color: inkColor,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 14),
          _EnvironmentBadge(environment: environment),
          if (demoMode) ...[
            const SizedBox(width: 10),
            const StatusTag('DEMO', color: Color(0xFF7C3AED)),
          ],
          const Spacer(),
          if (appError != null) ...[
            StatusTag('App 列表失败', color: const Color(0xFFE11D48)),
            const SizedBox(width: 12),
          ] else if (appLoading) ...[
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
          ],
          if (apps.isNotEmpty) ...[
            SizedBox(
              width: 190,
              height: 46,
              child: DropdownButtonFormField<String>(
                key: ValueKey(selectedAppCode),
                initialValue:
                    apps.any((item) => item.appCode == selectedAppCode)
                    ? selectedAppCode
                    : apps.first.appCode,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.apps_outlined, size: 20),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: [
                  for (final item in apps)
                    DropdownMenuItem<String>(
                      value: item.appCode,
                      child: Text(item.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: onAppChanged,
              ),
            ),
            const SizedBox(width: 14),
          ],
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFE0ECFF),
            child: Text(
              admin.username.isEmpty ? 'A' : admin.username.substring(0, 1),
              style: const TextStyle(
                color: primaryBlue,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                admin.username,
                style: const TextStyle(
                  color: inkColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                admin.role,
                style: const TextStyle(
                  color: mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          IconButton(
            tooltip: '修改密码',
            onPressed: onChangePassword,
            icon: const Icon(Icons.password),
          ),
          IconButton(
            tooltip: '退出登录',
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
    );
  }
}

class _EnvironmentBadge extends StatelessWidget {
  const _EnvironmentBadge({required this.environment});

  final EnvironmentType environment;

  @override
  Widget build(BuildContext context) {
    final color = switch (environment) {
      EnvironmentType.dev => const Color(0xFF3B82F6),
      EnvironmentType.test => const Color(0xFFF97316),
      EnvironmentType.prod => const Color(0xFFEF4444),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        environmentLabel(environment),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

String _titleFor(AdminSection section) {
  return switch (section) {
    AdminSection.dashboard => '管理后台',
    AdminSection.users => '用户管理',
    AdminSection.members => '会员管理',
    AdminSection.points => '积分管理',
    AdminSection.modelProviders => '模型商家',
    AdminSection.aiModels => 'AI 模型配置',
    AdminSection.pointBilling => '积分计费',
    AdminSection.taskCenter => '任务中心',
    AdminSection.orders => '订单管理',
    AdminSection.redeemCodes => '兑换码管理',
    AdminSection.invite => '邀请收益管理',
    AdminSection.works => '作品管理',
    AdminSection.songConfig => '歌曲配置',
    AdminSection.hotCases => '热门案例管理',
    AdminSection.solfeggioCatalog => '钢琴视奏曲库',
    AdminSection.feedback => '用户反馈管理', // 用户反馈管理
    AdminSection.smsDebug => '验证码调试',
    AdminSection.versionUpdate => '版本更新',
    AdminSection.system => '系统管理',
  };
}

const _navItems = [
  _NavItem(AdminSection.dashboard, '首页仪表盘', Icons.dashboard_outlined),
  _NavItem(AdminSection.users, '用户管理', Icons.group_outlined),
  _NavItem(AdminSection.members, '会员管理', Icons.workspace_premium_outlined),
  _NavItem(AdminSection.points, '积分管理', Icons.control_point_duplicate),
  _NavItem(AdminSection.modelProviders, '模型商家', Icons.storefront_outlined),
  _NavItem(AdminSection.aiModels, 'AI 模型配置', Icons.memory_outlined),
  _NavItem(AdminSection.pointBilling, '积分计费', Icons.toll_outlined),
  _NavItem(AdminSection.taskCenter, '任务中心', Icons.task_alt_outlined),
  _NavItem(AdminSection.orders, '订单管理', Icons.shopping_cart_outlined),
  _NavItem(
    AdminSection.redeemCodes,
    '兑换码管理',
    Icons.confirmation_number_outlined,
  ),
  _NavItem(AdminSection.invite, '邀请收益管理', Icons.handshake_outlined),
  _NavItem(AdminSection.works, '作品管理', Icons.palette_outlined),
  _NavItem(AdminSection.songConfig, '歌曲配置', Icons.library_music_outlined),
  _NavItem(AdminSection.hotCases, '热门案例管理', Icons.local_fire_department),
  _NavItem(AdminSection.solfeggioCatalog, '钢琴视奏曲库', Icons.piano_outlined),
  _NavItem(AdminSection.feedback, '用户反馈管理', Icons.feedback_outlined), // 用户反馈管理
  _NavItem(AdminSection.smsDebug, '验证码调试', Icons.chat_bubble_outline),
  _NavItem(AdminSection.versionUpdate, '版本更新', Icons.system_update_alt),
  _NavItem(AdminSection.system, '系统管理', Icons.settings_outlined),
];

const Set<AdminSection> commonAdminSections = {
  AdminSection.dashboard,
  AdminSection.users,
  AdminSection.members,
  AdminSection.points,
  AdminSection.modelProviders,
  AdminSection.aiModels,
  AdminSection.pointBilling,
  AdminSection.taskCenter,
  AdminSection.orders,
  AdminSection.redeemCodes,
  AdminSection.invite,
  AdminSection.feedback,
  AdminSection.smsDebug,
  AdminSection.versionUpdate,
  AdminSection.system,
};

const Map<String, Set<AdminSection>> appSpecificAdminSections = {
  'solfeggio': {AdminSection.solfeggioCatalog},
  'narrate': {AdminSection.works, AdminSection.hotCases},
  'catsinger': {AdminSection.works, AdminSection.songConfig},
  'catcomic': {},
};

const Map<String, Set<AdminSection>> appHiddenAdminSections = {
  'solfeggio': {
    AdminSection.modelProviders,
    AdminSection.aiModels,
    AdminSection.pointBilling,
  },
};

bool isAdminSectionVisibleForAppCode(AdminSection section, String appCode) {
  final normalized = appCode.trim().toLowerCase();
  if (appHiddenAdminSections[normalized]?.contains(section) == true) {
    return false;
  }
  if (commonAdminSections.contains(section)) {
    return true;
  }
  return appSpecificAdminSections[normalized]?.contains(section) ?? false;
}

List<AdminSection> visibleAdminSectionsForAppCode(String appCode) {
  return [
    for (final item in _navItems)
      if (isAdminSectionVisibleForAppCode(item.section, appCode)) item.section,
  ];
}

List<_NavItem> _visibleNavItemsForAppCode(String appCode) {
  return [
    for (final item in _navItems)
      if (isAdminSectionVisibleForAppCode(item.section, appCode)) item,
  ];
}

class _NavItem {
  const _NavItem(this.section, this.label, this.icon);

  final AdminSection section;
  final String label;
  final IconData icon;
}
