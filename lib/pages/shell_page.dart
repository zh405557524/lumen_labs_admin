import 'package:flutter/material.dart';

import '../core/admin_ui.dart';
import '../core/api_client.dart';
import '../core/formatters.dart';
import '../data/admin_repository.dart';
import '../models/admin_models.dart';
import 'app/melodeer/moderation_page.dart';
import 'app/melodeer/mv_settings_page.dart';
import 'app/melodeer/prompts_page.dart';
import 'app/melodeer/mvs_page.dart';
import 'app/melodeer/options_page.dart';
import 'app/melodeer/scenarios_page.dart';
import 'app/melodeer/settings_page.dart';
import 'app/melodeer/tasks_page.dart';
import 'app/melodeer/works_page.dart';
import 'app/offer_hunter/offer_hunter_page.dart';
import 'app/solfeggio/catalog_page.dart';
import 'app/solfeggio/import_tasks_page.dart';
import 'app/solfeggio/overview_page.dart';
import 'common/ai_billing_page.dart';
import 'common/dashboard_page.dart';
import 'common/feedback_page.dart';
import 'common/invite_page.dart';
import 'common/members_page.dart';
import 'common/orders_page.dart';
import 'common/points_page.dart';
import 'common/products_page.dart';
import 'common/redeem_codes_page.dart';
import 'common/resources_page.dart';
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
    this.environmentOverride,
    required this.onLogout,
    required this.onChangePassword,
  });

  final ApiClient api;
  final AdminInfo admin;
  final EnvironmentType? environmentOverride;
  final Future<void> Function() onLogout;
  final VoidCallback onChangePassword;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final AdminRepository repository;
  AdminSection selected = AdminSection.dashboard;
  bool _repositoryRebuildScheduled = false;
  AdminDashboardOverview? _dashboardSnapshot;
  bool _refreshing = false;
  int _pageRevision = 0;

  @override
  void initState() {
    super.initState();
    repository = AdminRepository(
      api: widget.api,
      operator: widget.admin.username,
    )..loadAppOptions();
    repository.addListener(_scheduleRepositoryRebuild);
    _refreshShellData();
  }

  @override
  void dispose() {
    repository.removeListener(_scheduleRepositoryRebuild);
    repository.dispose();
    super.dispose();
  }

  void _scheduleRepositoryRebuild() {
    if (_repositoryRebuildScheduled) return;
    _repositoryRebuildScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _repositoryRebuildScheduled = false;
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final effective =
        isAdminSectionVisibleForAppCode(selected, repository.selectedAppCode)
        ? selected
        : AdminSection.dashboard;
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullSidebar = constraints.maxWidth >= 1280;
        final compactSidebar =
            constraints.maxWidth >= 980 && constraints.maxWidth < 1280;
        final content = Column(
          children: [
            _TopBar(
              title: adminSectionTitle(effective),
              admin: widget.admin,
              environment:
                  widget.environmentOverride ??
                  environmentFromBaseUrl(widget.api.baseUrl),
              apps: repository.appOptions,
              selectedAppCode: repository.selectedAppCode,
              loading: repository.appOptionsLoading,
              error: repository.appOptionsError,
              refreshing: _refreshing,
              alerts: _dashboardSnapshot?.alerts ?? const [],
              showMenuButton: !fullSidebar && !compactSidebar,
              onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
              onAppChanged: _switchApp,
              onRefresh: () => _refreshShellData(refreshPage: true),
              onCommand: () => _showCommandPalette(effective),
              onLogout: widget.onLogout,
              onChangePassword: widget.onChangePassword,
            ),
            Expanded(child: _pageFor(effective)),
          ],
        );
        return Scaffold(
          key: _scaffoldKey,
          drawer: fullSidebar || compactSidebar
              ? null
              : Drawer(
                  width: 246,
                  child: SafeArea(
                    child: _Sidebar(
                      appCode: repository.selectedAppCode,
                      selected: effective,
                      expanded: true,
                      onChanged: (value) {
                        Navigator.of(context).pop();
                        setState(() => selected = value);
                      },
                    ),
                  ),
                ),
          body: Row(
            children: [
              if (fullSidebar || compactSidebar)
                _Sidebar(
                  appCode: repository.selectedAppCode,
                  selected: effective,
                  expanded: fullSidebar,
                  onChanged: (value) => setState(() => selected = value),
                ),
              Expanded(child: content),
            ],
          ),
        );
      },
    );
  }

  Widget _pageFor(AdminSection section) {
    final child = switch (section) {
      AdminSection.dashboard => DashboardPage(
        repository: repository,
        onNavigate: (value) => setState(() => selected = value),
      ),
      AdminSection.users => UsersPage(repository: repository),
      AdminSection.members => MembersPage(repository: repository),
      AdminSection.points => PointsPage(repository: repository),
      AdminSection.products => ProductsPage(repository: repository),
      AdminSection.resources => ResourcesPage(repository: repository),
      AdminSection.offerHunter => OfferHunterPage(repository: repository),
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
      AdminSection.solfeggioCatalog => SolfeggioCatalogPage(
        repository: repository,
      ),
      AdminSection.melodeerTasks => MelodeerTasksPage(repository: repository),
      AdminSection.melodeerWorks => MelodeerWorksPage(repository: repository),
      AdminSection.melodeerModeration => MelodeerModerationPage(
        repository: repository,
      ),
      AdminSection.melodeerOptions => MelodeerOptionsPage(
        repository: repository,
      ),
      AdminSection.melodeerSettings => MelodeerSettingsPage(
        repository: repository,
      ),
      AdminSection.melodeerScenarios => MelodeerScenariosPage(
        repository: repository,
      ),
      AdminSection.melodeerPrompts => MelodeerPromptsPage(
        repository: repository,
      ),
      AdminSection.melodeerMvSettings => MelodeerMvSettingsPage(
        repository: repository,
      ),
      AdminSection.melodeerMvs => MelodeerMvsPage(repository: repository),
      AdminSection.solfeggioImportTasks => SolfeggioImportTasksPage(
        repository: repository,
      ),
      AdminSection.solfeggioOverview => SolfeggioOverviewPage(
        repository: repository,
      ),
      AdminSection.feedback => FeedbackPage(repository: repository),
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
      key: ValueKey(
        '${section.name}-${repository.selectedAppCode}-$_pageRevision',
      ),
      child: child,
    );
  }

  void _switchApp(String? appCode) {
    if (appCode == null || appCode.trim().isEmpty) return;
    repository.switchAppCode(appCode);
    setState(() {
      _dashboardSnapshot = null;
      _pageRevision += 1;
      if (!isAdminSectionVisibleForAppCode(
        selected,
        repository.selectedAppCode,
      )) {
        selected = AdminSection.dashboard;
      }
    });
    _refreshShellData();
  }

  Future<void> _refreshShellData({bool refreshPage = false}) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final result = await widget.api.dashboardOverview();
      if (!mounted) return;
      setState(() {
        _dashboardSnapshot = result;
        if (refreshPage) _pageRevision += 1;
      });
    } catch (_) {
      // 页面自身仍会展示详细加载错误，顶栏刷新不覆盖它。
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _showCommandPalette(AdminSection current) async {
    final controller = TextEditingController();
    AdminSection? selectedSection;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final query = controller.text.trim().toLowerCase();
          final items = [
            for (final group in adminNavigationGroups)
              for (final item in group.items)
                if (isAdminSectionVisibleForAppCode(
                      item.section,
                      repository.selectedAppCode,
                    ) &&
                    (query.isEmpty ||
                        item.label.toLowerCase().contains(query) ||
                        group.label.toLowerCase().contains(query)))
                  item,
          ];
          return AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            contentPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            title: TextField(
              controller: controller,
              autofocus: true,
              onChanged: (_) => setDialogState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: '搜索页面或操作…',
              ),
            ),
            content: SizedBox(
              width: 520,
              height: 360,
              child: ListView(
                children: [
                  for (final item in items)
                    ListTile(
                      selected: item.section == current,
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: () {
                        selectedSection = item.section;
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
    controller.dispose();
    if (selectedSection != null && mounted) {
      setState(() => selected = selectedSection!);
    }
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.appCode,
    required this.selected,
    required this.expanded,
    required this.onChanged,
  });

  final String appCode;
  final AdminSection selected;
  final bool expanded;
  final ValueChanged<AdminSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: expanded ? 236 : 76,
      decoration: const BoxDecoration(
        color: sidebarColor,
        border: Border(right: BorderSide(color: lineColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              expanded ? 20 : 15,
              18,
              expanded ? 16 : 15,
              14,
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: primaryBlue,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                if (expanded) ...[
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Lumen Labs Admin',
                      maxLines: 1,
                      style: TextStyle(
                        color: inkColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                expanded ? 8 : 10,
                10,
                expanded ? 8 : 10,
                20,
              ),
              children: [
                if (expanded) ...[
                  for (final group in adminNavigationGroups)
                    if (group.items.any(
                      (item) => isAdminSectionVisibleForAppCode(
                        item.section,
                        appCode,
                      ),
                    ))
                      _NavGroup(
                        group: group,
                        appCode: appCode,
                        selected: selected,
                        onChanged: onChanged,
                      ),
                ] else ...[
                  for (final group in adminNavigationGroups)
                    for (final item in group.items)
                      if (isAdminSectionVisibleForAppCode(
                        item.section,
                        appCode,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Tooltip(
                            message: item.label,
                            child: Material(
                              color: selected == item.section
                                  ? softBlue
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              child: IconButton(
                                tooltip: item.label,
                                onPressed: () => onChanged(item.section),
                                icon: Icon(
                                  item.icon,
                                  color: selected == item.section
                                      ? primaryBlue
                                      : mutedText,
                                ),
                              ),
                            ),
                          ),
                        ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavGroup extends StatelessWidget {
  const _NavGroup({
    required this.group,
    required this.appCode,
    required this.selected,
    required this.onChanged,
  });

  final AdminNavGroup group;
  final String appCode;
  final AdminSection selected;
  final ValueChanged<AdminSection> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = group.items
        .where((item) => isAdminSectionVisibleForAppCode(item.section, appCode))
        .toList();
    return Theme(
      data: Theme.of(
        context,
      ).copyWith(dividerColor: Colors.transparent, splashColor: softBlue),
      child: ExpansionTile(
        initiallyExpanded: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        iconColor: mutedText,
        collapsedIconColor: mutedText,
        title: Text(
          group.label,
          style: const TextStyle(
            color: inkColor,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: selected == item.section ? softBlue : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    item.icon,
                    color: selected == item.section ? primaryBlue : mutedText,
                    size: 19,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      color: selected == item.section ? primaryBlue : inkColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => onChanged(item.section),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.admin,
    required this.environment,
    required this.apps,
    required this.selectedAppCode,
    required this.loading,
    required this.error,
    required this.refreshing,
    required this.alerts,
    required this.showMenuButton,
    required this.onOpenMenu,
    required this.onAppChanged,
    required this.onRefresh,
    required this.onCommand,
    required this.onLogout,
    required this.onChangePassword,
  });

  final String title;
  final AdminInfo admin;
  final EnvironmentType environment;
  final List<AdminAppOption> apps;
  final String selectedAppCode;
  final bool loading;
  final String? error;
  final bool refreshing;
  final List<AdminDashboardAlert> alerts;
  final bool showMenuButton;
  final VoidCallback onOpenMenu;
  final ValueChanged<String?> onAppChanged;
  final VoidCallback onRefresh;
  final VoidCallback onCommand;
  final Future<void> Function() onLogout;
  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: lineColor)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final roomy = constraints.maxWidth >= 1080;
          final medium = constraints.maxWidth >= 760;
          return Row(
            children: [
              if (showMenuButton) ...[
                IconButton(
                  tooltip: '打开导航',
                  onPressed: onOpenMenu,
                  icon: const Icon(Icons.menu),
                ),
                const SizedBox(width: 4),
              ],
              if (roomy)
                Text(
                  title,
                  style: const TextStyle(
                    color: inkColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              if (roomy) const SizedBox(width: 18),
              if (loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (apps.isNotEmpty)
                SizedBox(
                  width: medium ? 168 : 130,
                  height: 40,
                  child: DropdownButtonFormField<String>(
                    initialValue:
                        apps.any((item) => item.appCode == selectedAppCode)
                        ? selectedAppCode
                        : null,
                    decoration: const InputDecoration(
                      prefixText: '当前：',
                      contentPadding: EdgeInsets.symmetric(horizontal: 10),
                    ),
                    isExpanded: true,
                    items: [
                      for (final app in apps)
                        DropdownMenuItem(
                          value: app.appCode,
                          child: Text(
                            app.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                    onChanged: onAppChanged,
                  ),
                ),
              if (error != null)
                Tooltip(
                  message: error!,
                  child: const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(Icons.error_outline, color: Colors.red),
                  ),
                ),
              const Spacer(),
              if (medium) StatusTag(environmentLabel(environment)),
              if (medium) const SizedBox(width: 10),
              if (roomy)
                SizedBox(
                  width: 250,
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: onCommand,
                    icon: const Icon(Icons.search, size: 18),
                    label: const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '搜索页面 / 操作…   ⌘ K',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: mutedText),
                      ),
                    ),
                  ),
                )
              else
                IconButton(
                  tooltip: '搜索页面与操作',
                  onPressed: onCommand,
                  icon: const Icon(Icons.search),
                ),
              IconButton(
                tooltip: '刷新当前 App 数据',
                onPressed: refreshing ? null : onRefresh,
                icon: refreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
              PopupMenuButton<int>(
                tooltip: '异常提醒',
                itemBuilder: (_) => alerts.isEmpty
                    ? const [
                        PopupMenuItem<int>(
                          enabled: false,
                          child: Text('当前没有异常提醒'),
                        ),
                      ]
                    : [
                        for (var index = 0; index < alerts.length; index++)
                          PopupMenuItem<int>(
                            value: index,
                            child: SizedBox(
                              width: 300,
                              child: Text(
                                alerts[index].message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                      ],
                icon: Badge(
                  isLabelVisible: alerts.isNotEmpty,
                  label: Text('${alerts.length}'),
                  child: const Icon(Icons.notifications_none),
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'password') onChangePassword();
                  if (value == 'logout') onLogout();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'password', child: Text('修改密码')),
                  PopupMenuItem(value: 'logout', child: Text('退出登录')),
                ],
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 17,
                      backgroundColor: primaryBlue,
                      child: Icon(
                        Icons.person_outline,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    if (medium) ...[
                      const SizedBox(width: 8),
                      Text(
                        admin.username,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AdminNavItem {
  const AdminNavItem(this.section, this.label, this.icon);

  final AdminSection section;
  final String label;
  final IconData icon;
}

class AdminNavGroup {
  const AdminNavGroup(this.label, this.items);

  final String label;
  final List<AdminNavItem> items;
}

const adminNavigationGroups = <AdminNavGroup>[
  AdminNavGroup('工作台', [
    AdminNavItem(AdminSection.dashboard, '工作台', Icons.home_outlined),
  ]),
  AdminNavGroup('用户运营', [
    AdminNavItem(AdminSection.users, '用户与审核账号', Icons.group_outlined),
    AdminNavItem(AdminSection.members, '会员管理', Icons.workspace_premium),
    AdminNavItem(AdminSection.points, '积分管理', Icons.toll_outlined),
    AdminNavItem(AdminSection.feedback, '用户反馈', Icons.feedback_outlined),
  ]),
  AdminNavGroup('商业化与增长', [
    AdminNavItem(AdminSection.products, '商品管理', Icons.sell_outlined),
    AdminNavItem(AdminSection.orders, '支付订单', Icons.receipt_long),
    AdminNavItem(AdminSection.redeemCodes, '兑换码', Icons.confirmation_number),
    AdminNavItem(AdminSection.invite, '邀请码与代理', Icons.handshake_outlined),
  ]),
  AdminNavGroup('AI 与计费', [
    AdminNavItem(AdminSection.modelProviders, '模型供应商', Icons.storefront),
    AdminNavItem(AdminSection.aiModels, '模型配置', Icons.memory),
    AdminNavItem(AdminSection.pointBilling, '积分计费', Icons.price_change),
  ]),
  AdminNavGroup('内容与资源', [
    AdminNavItem(AdminSection.resources, '资源总库', Icons.folder_outlined),
    AdminNavItem(
      AdminSection.offerHunter,
      'Offer Hunter',
      Icons.school_outlined,
    ),
    AdminNavItem(AdminSection.solfeggioCatalog, '钢琴视奏曲库', Icons.piano),
    AdminNavItem(
      AdminSection.solfeggioImportTasks,
      '钢琴视奏导入任务',
      Icons.cloud_sync_outlined,
    ),
    AdminNavItem(
      AdminSection.solfeggioOverview,
      '钢琴视奏数据概览',
      Icons.insights_outlined,
    ),
  ]),
  AdminNavGroup('小鹿写歌', [
    AdminNavItem(AdminSection.melodeerTasks, '任务', Icons.queue_music),
    AdminNavItem(
      AdminSection.melodeerWorks,
      '作品与审核',
      Icons.library_music_outlined,
    ),
    AdminNavItem(AdminSection.melodeerMvs, 'MV 任务', Icons.movie_outlined),
    AdminNavItem(
      AdminSection.melodeerModeration,
      '审核开关',
      Icons.verified_user_outlined,
    ),
    AdminNavItem(AdminSection.melodeerOptions, '创作选项', Icons.tune),
    AdminNavItem(
      AdminSection.melodeerScenarios,
      '情景写歌',
      Icons.auto_awesome_outlined,
    ),
    AdminNavItem(
      AdminSection.melodeerMvSettings,
      'MV 配置',
      Icons.video_settings_outlined,
    ),
    AdminNavItem(
      AdminSection.melodeerPrompts,
      'AI 提示词',
      Icons.text_snippet_outlined,
    ),
    AdminNavItem(
      AdminSection.melodeerSettings,
      '参数设置',
      Icons.settings_suggest_outlined,
    ),
  ]),
  AdminNavGroup('运营配置', [
    AdminNavItem(AdminSection.taskCenter, '任务中心', Icons.task_alt),
    AdminNavItem(AdminSection.smsDebug, '验证码调试', Icons.sms_outlined),
    AdminNavItem(AdminSection.versionUpdate, '版本策略', Icons.system_update),
  ]),
  AdminNavGroup('系统治理', [
    AdminNavItem(AdminSection.system, '配置、权限与审计', Icons.settings),
  ]),
];

bool isAdminSectionVisibleForAppCode(AdminSection section, String appCode) {
  if (section == AdminSection.offerHunter) {
    return appCode == 'android_interview';
  }
  if (section == AdminSection.solfeggioCatalog ||
      section == AdminSection.solfeggioImportTasks ||
      section == AdminSection.solfeggioOverview) {
    return appCode == 'solfeggio';
  }
  if (melodeerSections.contains(section)) {
    return appCode == 'melodeer';
  }
  return true;
}

/// 小鹿写歌专属页面，只在当前 App 是小鹿写歌时出现在菜单里。
const melodeerSections = <AdminSection>{
  AdminSection.melodeerTasks,
  AdminSection.melodeerWorks,
  AdminSection.melodeerModeration,
  AdminSection.melodeerOptions,
  AdminSection.melodeerSettings,
  AdminSection.melodeerScenarios,
  AdminSection.melodeerMvSettings,
  AdminSection.melodeerPrompts,
  AdminSection.melodeerMvs,
};

List<AdminSection> visibleAdminSectionsForAppCode(String appCode) => [
  for (final group in adminNavigationGroups)
    for (final item in group.items)
      if (isAdminSectionVisibleForAppCode(item.section, appCode)) item.section,
];

String adminSectionTitle(AdminSection section) => switch (section) {
  AdminSection.dashboard => '工作台',
  AdminSection.users => '用户与审核账号',
  AdminSection.members => '会员管理',
  AdminSection.points => '积分管理',
  AdminSection.products => '商品管理',
  AdminSection.resources => '资源管理',
  AdminSection.offerHunter => 'Offer Hunter 内容管理',
  AdminSection.modelProviders => '模型供应商',
  AdminSection.aiModels => 'AI 模型配置',
  AdminSection.pointBilling => '积分计费',
  AdminSection.taskCenter => '任务中心',
  AdminSection.orders => '订单管理',
  AdminSection.redeemCodes => '兑换码管理',
  AdminSection.invite => '邀请收益管理',
  AdminSection.solfeggioCatalog => '钢琴视奏曲库',
  AdminSection.melodeerTasks => '小鹿写歌 · 任务',
  AdminSection.melodeerWorks => '小鹿写歌 · 作品与审核',
  AdminSection.melodeerModeration => '小鹿写歌 · 审核开关',
  AdminSection.melodeerOptions => '小鹿写歌 · 创作选项',
  AdminSection.melodeerSettings => '小鹿写歌 · 参数设置',
  AdminSection.melodeerScenarios => '小鹿写歌 · 情景写歌',
  AdminSection.melodeerMvSettings => '小鹿写歌 · MV 配置',
  AdminSection.melodeerPrompts => '小鹿写歌 · AI 提示词',
  AdminSection.melodeerMvs => '小鹿写歌 · MV 任务',
  AdminSection.solfeggioImportTasks => '钢琴视奏导入任务',
  AdminSection.solfeggioOverview => '钢琴视奏数据概览',
  AdminSection.feedback => '用户反馈',
  AdminSection.smsDebug => '验证码调试',
  AdminSection.versionUpdate => '版本策略',
  AdminSection.system => '运营与系统',
};
