import 'dart:convert';

enum AdminSection {
  dashboard,
  users,
  members,
  points,
  products,
  resources,
  offerHunter,
  modelProviders,
  aiModels,
  pointBilling,

  /// 后台任务中心配置页，管理签到奖励和邀请任务展示规则。
  taskCenter,
  orders,
  redeemCodes,
  invite,

  /// 钢琴视奏曲库和谱面管理。
  solfeggioCatalog,

  /// 小鹿写歌：生成任务查询、诊断和人工终止。
  melodeerTasks,

  /// 小鹿写歌：作品查询和审核。
  melodeerWorks,

  /// 小鹿写歌：审核开关。
  melodeerModeration,

  /// 小鹿写歌：创作选项和灵感示例。
  melodeerOptions,

  /// 小鹿写歌：参数设置（等待时间、并发、帮写次数、保留天数、预警）。
  melodeerSettings,

  /// 小鹿写歌：情景写歌配置（场景、题、卡片）。
  melodeerScenarios,

  /// 小鹿写歌：MV 配置（开关、参数、画面风格、提示词）。
  melodeerMvSettings,
  melodeerPrompts,

  /// 小鹿写歌：MV 任务（列表、详情、试看、判某段不通过）。
  melodeerMvs,

  /// 钢琴视奏导入任务监控（AD-01），只读。
  solfeggioImportTasks,

  /// 钢琴视奏数据概览（AD-02），只读。
  solfeggioOverview,
  feedback,
  smsDebug,
  versionUpdate,
  system,
}

enum EnvironmentType { dev, test, prod }

enum UserAccountStatus { normal, disabled, deleted }

enum MemberStatus { none, active, expiring, expired, cancelled, paused }

enum PointAccountStatus { normal, frozen, cleared }

class LoginResult {
  const LoginResult({required this.accessToken, required this.admin});

  final String accessToken;
  final AdminInfo admin;

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return LoginResult(
      accessToken: '${json['accessToken'] ?? ''}',
      admin: AdminInfo.fromJson(asMap(json['admin'])),
    );
  }
}

class AdminInfo {
  const AdminInfo({
    required this.id,
    required this.username,
    required this.status,
    required this.forcePasswordChange,
    this.lastLoginAt,
    this.role = '超级管理员',
  });

  final String id;
  final String username;
  final String status;
  final bool forcePasswordChange;
  final String? lastLoginAt;
  final String role;

  factory AdminInfo.fromJson(Map<String, dynamic> json) {
    return AdminInfo(
      id: '${json['id'] ?? ''}',
      username: '${json['username'] ?? ''}',
      status: '${json['status'] ?? ''}',
      forcePasswordChange: json['forcePasswordChange'] == true,
      lastLoginAt: json['lastLoginAt']?.toString(),
      role:
          json['role']?.toString() ??
          ('${json['username'] ?? ''}' == 'admin' ? '超级管理员' : '管理员'),
    );
  }
}

class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.hasMore,
  });

  final List<T> items;
  final int page;
  final int pageSize;
  final int total;
  final bool hasMore;

  factory PageResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    return PageResult(
      items: asList(
        json['items'],
      ).map((item) => fromJson(asMap(item))).toList(),
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
      hasMore: json['hasMore'] == true,
    );
  }
}

class AdminUserSummary {
  const AdminUserSummary({
    required this.totalUsers,
    required this.frozenUsers,
    required this.deletedUsers,
    required this.registeredToday,
  });

  final int totalUsers;
  final int frozenUsers;
  final int deletedUsers;
  final int registeredToday;

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) {
    return AdminUserSummary(
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      frozenUsers: (json['frozenUsers'] as num?)?.toInt() ?? 0,
      deletedUsers: (json['deletedUsers'] as num?)?.toInt() ?? 0,
      registeredToday: (json['registeredToday'] as num?)?.toInt() ?? 0,
    );
  }
}

class BackendUserListItem {
  const BackendUserListItem({
    required this.id,
    required this.availablePoints,
    required this.frozenPoints,
    required this.vipStatus,
    required this.orderCount,
    this.phone,
    this.nickname,
    this.status,
    this.createdAt,
    this.client,
  });

  final String id;
  final String? phone;
  final String? nickname;
  final String? status;
  final int availablePoints;
  final int frozenPoints;
  final String vipStatus;
  final int orderCount;
  final String? createdAt;

  /// 钢琴视奏的客户端信息（系统、App 版本、最近活跃，接口 2.11.4）；其他 App 为空。
  final AdminUserClient? client;

  factory BackendUserListItem.fromJson(Map<String, dynamic> json) {
    return BackendUserListItem(
      id: '${json['id'] ?? ''}',
      phone: json['phone']?.toString(),
      nickname: json['nickname']?.toString(),
      status: json['status']?.toString(),
      availablePoints: (json['availablePoints'] as num?)?.toInt() ?? 0,
      frozenPoints: (json['frozenPoints'] as num?)?.toInt() ?? 0,
      vipStatus: '${json['vipStatus'] ?? 'NONE'}',
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt']?.toString(),
      client: AdminUserClient.fromJsonOrNull(json['client']),
    );
  }
}

/// 后台用户的客户端信息（接口 2.11.4、2.11.5 的 `client`），只有钢琴视奏有。
class AdminUserClient {
  const AdminUserClient({
    required this.osType,
    this.appVersion,
    this.lastActiveAt,
  });

  /// `IOS` / `ANDROID` / `UNKNOWN`；没用过新版服务端的为 `UNKNOWN`。
  final String osType;

  /// 最近一次使用的 App 版本，可空。
  final String? appVersion;

  /// 最近活跃时间（UTC 字符串），页面按洛杉矶时间显示，可空。
  final String? lastActiveAt;

  /// 后端 `client` 为空（非钢琴视奏）或不是对象时返回空。
  static AdminUserClient? fromJsonOrNull(Object? json) {
    if (json is! Map) return null;
    final map = asMap(json);
    final osType = map['osType']?.toString();
    final version = map['appVersion']?.toString();
    final lastActive = map['lastActiveAt']?.toString();
    return AdminUserClient(
      osType: osType == null || osType.isEmpty ? 'UNKNOWN' : osType,
      appVersion: version == null || version.isEmpty ? null : version,
      lastActiveAt: lastActive == null || lastActive.isEmpty
          ? null
          : lastActive,
    );
  }
}

class BackendSmsCodeItem {
  const BackendSmsCodeItem({
    required this.id,
    required this.phone,
    required this.scene,
    required this.provider,
    required this.status,
    this.debugCode,
    this.expiresAt,
    this.verifiedAt,
    this.requestIp,
    this.deviceId,
    this.createdAt,
  });

  final String id;
  final String phone;
  final String? debugCode;
  final String scene;
  final String provider;
  final String status;
  final String? expiresAt;
  final String? verifiedAt;
  final String? requestIp;
  final String? deviceId;
  final String? createdAt;

  factory BackendSmsCodeItem.fromJson(Map<String, dynamic> json) {
    return BackendSmsCodeItem(
      id: '${json['id'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      debugCode: json['debugCode']?.toString(),
      scene: '${json['scene'] ?? 'LOGIN'}',
      provider: '${json['provider'] ?? ''}',
      status: '${json['status'] ?? ''}',
      expiresAt: json['expiresAt']?.toString(),
      verifiedAt: json['verifiedAt']?.toString(),
      requestIp: json['requestIp']?.toString(),
      deviceId: json['deviceId']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class BackendInviteUserSummary {
  const BackendInviteUserSummary({
    required this.userId,
    this.phone,
    this.nickname,
    this.inviteCode,
    this.status,
    this.agentLevel,
    this.secondLevelEnabled = false,
    this.bindSource,
    this.boundAt,
  });

  final String userId;
  final String? phone;
  final String? nickname;
  final String? inviteCode;
  final String? status;
  final int? agentLevel;
  final bool secondLevelEnabled;
  final String? bindSource;
  final String? boundAt;

  factory BackendInviteUserSummary.fromJson(Map<String, dynamic> json) {
    return BackendInviteUserSummary(
      userId: '${json['userId'] ?? ''}',
      phone: json['phone']?.toString(),
      nickname: json['nickname']?.toString(),
      inviteCode: json['inviteCode']?.toString(),
      status: json['status']?.toString(),
      agentLevel: (json['agentLevel'] as num?)?.toInt(),
      secondLevelEnabled: json['secondLevelEnabled'] == true,
      bindSource: json['bindSource']?.toString(),
      boundAt: json['boundAt']?.toString(),
    );
  }
}

class BackendInviteRelationInfo {
  const BackendInviteRelationInfo({
    this.directInviter,
    this.indirectInviter,
    this.secondLevelEnabled = false,
  });

  final BackendInviteUserSummary? directInviter;
  final BackendInviteUserSummary? indirectInviter;
  final bool secondLevelEnabled;

  factory BackendInviteRelationInfo.fromJson(Map<String, dynamic> json) {
    final direct = json['directInviter'];
    final indirect = json['indirectInviter'];
    return BackendInviteRelationInfo(
      directInviter: direct == null
          ? null
          : BackendInviteUserSummary.fromJson(asMap(direct)),
      indirectInviter: indirect == null
          ? null
          : BackendInviteUserSummary.fromJson(asMap(indirect)),
      secondLevelEnabled: json['secondLevelEnabled'] == true,
    );
  }
}

class BackendTestUserItem {
  const BackendTestUserItem({
    required this.id,
    required this.phone,
    required this.nickname,
    required this.status,
    required this.availablePoints,
    required this.vipStatus,
    this.inviteCode,
    this.createdAt,
    this.updatedAt,
    this.latestSms,
    this.inviteRelation,
  });

  final String id;
  final String phone;
  final String nickname;
  final String status;
  final String? inviteCode;
  final int availablePoints;
  final String vipStatus;
  final String? createdAt;
  final String? updatedAt;
  final BackendSmsCodeItem? latestSms;
  final BackendInviteRelationInfo? inviteRelation;

  factory BackendTestUserItem.fromJson(Map<String, dynamic> json) {
    final latestSmsJson = json['latestSms'];
    final inviteRelationJson = json['inviteRelation'];
    return BackendTestUserItem(
      id: '${json['id'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      nickname: '${json['nickname'] ?? ''}',
      status: '${json['status'] ?? ''}',
      inviteCode: json['inviteCode']?.toString(),
      availablePoints: (json['availablePoints'] as num?)?.toInt() ?? 0,
      vipStatus: '${json['vipStatus'] ?? 'NONE'}',
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      latestSms: latestSmsJson == null
          ? null
          : BackendSmsCodeItem.fromJson(asMap(latestSmsJson)),
      inviteRelation: inviteRelationJson == null
          ? null
          : BackendInviteRelationInfo.fromJson(asMap(inviteRelationJson)),
    );
  }

  BackendTestUserItem copyWith({
    String? status,
    BackendSmsCodeItem? latestSms,
    BackendInviteRelationInfo? inviteRelation,
  }) {
    return BackendTestUserItem(
      id: id,
      phone: phone,
      nickname: nickname,
      status: status ?? this.status,
      inviteCode: inviteCode,
      availablePoints: availablePoints,
      vipStatus: vipStatus,
      createdAt: createdAt,
      updatedAt: updatedAt,
      latestSms: latestSms ?? this.latestSms,
      inviteRelation: inviteRelation ?? this.inviteRelation,
    );
  }
}

class BackendTestUserBatchDeleteResult {
  const BackendTestUserBatchDeleteResult({
    required this.requestedCount,
    required this.deletedCount,
    required this.deletedUserIds,
  });

  final int requestedCount;
  final int deletedCount;
  final List<String> deletedUserIds;

  factory BackendTestUserBatchDeleteResult.fromJson(Map<String, dynamic> json) {
    return BackendTestUserBatchDeleteResult(
      requestedCount: (json['requestedCount'] as num?)?.toInt() ?? 0,
      deletedCount: (json['deletedCount'] as num?)?.toInt() ?? 0,
      deletedUserIds: asList(
        json['deletedUserIds'],
      ).map((item) => '$item').toList(),
    );
  }
}

class BackendUserDetail {
  const BackendUserDetail({
    required this.account,
    required this.profile,
    required this.points,
    required this.membership,
    required this.stats,
    required this.recentOrders,
    required this.recentFeedbacks,
    this.inviteRelation,
    this.accountDeletion,
    this.client,
  });

  final BackendAccount account;
  final BackendUserProfile profile;
  final BackendPoints points;
  final BackendMembership membership;
  final BackendStats stats;
  final List<BackendOrder> recentOrders;
  final List<BackendUserFeedback> recentFeedbacks;
  final BackendInviteRelationInfo? inviteRelation;
  final BackendAccountDeletion? accountDeletion;

  /// 钢琴视奏的客户端信息（接口 2.11.5）；其他 App 为空。
  final AdminUserClient? client;

  factory BackendUserDetail.fromJson(Map<String, dynamic> json) {
    final inviteRelationJson = json['inviteRelation'];
    final accountDeletionJson = json['accountDeletion'];
    return BackendUserDetail(
      account: BackendAccount.fromJson(asMap(json['account'])),
      profile: BackendUserProfile.fromJson(asMap(json['profile'])),
      points: BackendPoints.fromJson(asMap(json['points'])),
      membership: BackendMembership.fromJson(asMap(json['membership'])),
      stats: BackendStats.fromJson(asMap(json['stats'])),
      recentOrders: asList(
        json['recentOrders'],
      ).map((item) => BackendOrder.fromJson(asMap(item))).toList(),
      recentFeedbacks: asList(
        json['recentFeedbacks'],
      ).map((item) => BackendUserFeedback.fromJson(asMap(item))).toList(),
      inviteRelation: inviteRelationJson == null
          ? null
          : BackendInviteRelationInfo.fromJson(asMap(inviteRelationJson)),
      accountDeletion: accountDeletionJson == null
          ? null
          : BackendAccountDeletion.fromJson(asMap(accountDeletionJson)),
      client: AdminUserClient.fromJsonOrNull(json['client']),
    );
  }
}

class BackendAccountDeletion {
  const BackendAccountDeletion({
    required this.status,
    this.requestedAt,
    this.eraseAfter,
  });

  final String status;
  final String? requestedAt;
  final String? eraseAfter;

  factory BackendAccountDeletion.fromJson(Map<String, dynamic> json) {
    return BackendAccountDeletion(
      status: '${json['status'] ?? ''}',
      requestedAt: json['requestedAt']?.toString(),
      eraseAfter: json['eraseAfter']?.toString(),
    );
  }
}

class BackendAccount {
  const BackendAccount({
    required this.id,
    this.appCode,
    this.phone,
    this.email,
    this.nickname,
    this.avatar,
    this.status,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? appCode;
  final String? phone;
  final String? email;
  final String? nickname;
  final String? avatar;
  final String? status;
  final String? createdAt;
  final String? updatedAt;

  factory BackendAccount.fromJson(Map<String, dynamic> json) {
    return BackendAccount(
      id: '${json['id'] ?? ''}',
      appCode: json['appCode']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      nickname: json['nickname']?.toString(),
      avatar: json['avatar']?.toString(),
      status: json['status']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class BackendUserProfile {
  const BackendUserProfile({
    this.id,
    this.nickname,
    this.avatar,
    this.inviteCode,
    this.status,
    this.createdAt,
    this.updatedAt,
  });

  final String? id;
  final String? nickname;
  final String? avatar;
  final String? inviteCode;
  final String? status;
  final String? createdAt;
  final String? updatedAt;

  factory BackendUserProfile.fromJson(Map<String, dynamic> json) {
    return BackendUserProfile(
      id: json['id']?.toString(),
      nickname: json['nickname']?.toString(),
      avatar: json['avatar']?.toString(),
      inviteCode: json['inviteCode']?.toString(),
      status: json['status']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class BackendUserFeedback {
  const BackendUserFeedback({
    required this.id,
    required this.type,
    required this.content,
    required this.status,
    this.contact,
    this.createdAt,
  });

  final String id;
  final String type;
  final String content;
  final String? contact;
  final String status;
  final String? createdAt;

  factory BackendUserFeedback.fromJson(Map<String, dynamic> json) {
    return BackendUserFeedback(
      id: '${json['id'] ?? ''}',
      type: '${json['type'] ?? ''}',
      content: '${json['content'] ?? ''}',
      contact: json['contact']?.toString(),
      status: '${json['status'] ?? ''}',
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class BackendPoints {
  const BackendPoints({
    required this.availablePoints,
    required this.frozenPoints,
    this.userId,
    this.updatedAt,
  });

  final String? userId;
  final int availablePoints;
  final int frozenPoints;
  final String? updatedAt;

  factory BackendPoints.fromJson(Map<String, dynamic> json) {
    return BackendPoints(
      userId: json['userId']?.toString(),
      availablePoints: (json['availablePoints'] as num?)?.toInt() ?? 0,
      frozenPoints: (json['frozenPoints'] as num?)?.toInt() ?? 0,
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class BackendPointLedgerItem {
  const BackendPointLedgerItem({
    required this.id,
    required this.userId,
    required this.operation,
    required this.direction,
    required this.amount,
    required this.balanceAfter,
    required this.frozenAfter,
    this.phone,
    this.reason,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String? phone;
  final String operation;
  final String direction;
  final int amount;
  final String? reason;
  final int balanceAfter;
  final int frozenAfter;
  final String? createdAt;

  factory BackendPointLedgerItem.fromJson(Map<String, dynamic> json) {
    return BackendPointLedgerItem(
      id: '${json['id'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      phone: json['phone']?.toString(),
      operation: '${json['operation'] ?? ''}',
      direction: '${json['direction'] ?? ''}',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      reason: json['reason']?.toString(),
      balanceAfter: (json['balanceAfter'] as num?)?.toInt() ?? 0,
      frozenAfter: (json['frozenAfter'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class BackendMembership {
  const BackendMembership({
    required this.status,
    this.entitlementCode,
    this.sourceOrderNo,
    this.startAt,
    this.endAt,
    this.updatedAt,
  });

  final String status;
  final String? entitlementCode;
  final String? sourceOrderNo;
  final String? startAt;
  final String? endAt;
  final String? updatedAt;

  factory BackendMembership.fromJson(Map<String, dynamic> json) {
    return BackendMembership(
      status: '${json['status'] ?? 'NONE'}',
      entitlementCode: json['entitlementCode']?.toString(),
      sourceOrderNo: json['sourceOrderNo']?.toString(),
      startAt: json['startAt']?.toString(),
      endAt: json['endAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class BackendStats {
  const BackendStats({
    required this.orderCount,
    required this.generationCount,
    required this.workCount,
    required this.feedbackCount,
  });

  final int orderCount;
  final int generationCount;
  final int workCount;
  final int feedbackCount;

  factory BackendStats.fromJson(Map<String, dynamic> json) {
    return BackendStats(
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
      generationCount: (json['generationCount'] as num?)?.toInt() ?? 0,
      workCount: (json['workCount'] as num?)?.toInt() ?? 0,
      feedbackCount: (json['feedbackCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 小鹿订单原币价格。历史参考价必须明确标记，不能推断为本单实付。
class OrderStorePrice {
  const OrderStorePrice(this.amountCents, this.currency, this.historical);

  final int amountCents;
  final String currency;
  final bool historical;

  static OrderStorePrice? parse(Object? raw) {
    if (raw is! Map) return null;
    final cents = raw['amountCents'];
    final currency = raw['currency'];
    final historical = raw['historical'];
    if (cents is! int ||
        cents < 0 ||
        currency is! String ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(currency) ||
        historical is! bool) {
      return null;
    }
    return OrderStorePrice(cents, currency, historical);
  }
}

class BackendOrder {
  const BackendOrder({
    required this.orderNo,
    required this.productType,
    required this.productCode,
    required this.amountCents,
    this.storePrice,
    required this.status,
    this.channel,
    this.createdAt,
    this.paidAt,
  });

  final String orderNo;
  final String productType;
  final String productCode;
  final int amountCents;
  final OrderStorePrice? storePrice;
  final String status;
  final String? channel;
  final String? createdAt;
  final String? paidAt;

  factory BackendOrder.fromJson(Map<String, dynamic> json) {
    return BackendOrder(
      orderNo: '${json['orderNo'] ?? ''}',
      productType: '${json['productType'] ?? ''}',
      productCode: '${json['productCode'] ?? ''}',
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      storePrice: OrderStorePrice.parse(json['storePrice']),
      status: '${json['status'] ?? ''}',
      channel: json['channel']?.toString(),
      createdAt: json['createdAt']?.toString(),
      paidAt: json['paidAt']?.toString(),
    );
  }
}

class BackendMembershipPlan {
  const BackendMembershipPlan({
    required this.id,
    required this.name,
    required this.periodType,
    required this.priceCents,
  });

  final String id;
  final String name;
  final String periodType;
  final int priceCents;

  factory BackendMembershipPlan.fromJson(Map<String, dynamic> json) {
    return BackendMembershipPlan(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? json['id'] ?? ''}',
      periodType: '${json['periodType'] ?? ''}',
      priceCents: (json['priceCents'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminUser {
  AdminUser({
    required this.id,
    required this.phone,
    required this.nickname,
    required this.memberStatus,
    required this.points,
    required this.registeredAt,
    required this.lastLoginAt,
    required this.status,
    required this.avatarText,
    required this.memberPackage,
    required this.memberStartAt,
    required this.memberEndAt,
    required this.orderCount,
    required this.orderAmountCents,
    required this.loginIp,
    this.inviteRelation,
  });

  final String id;
  final String phone;
  String nickname;
  MemberStatus memberStatus;
  int points;
  final DateTime registeredAt;
  DateTime? lastLoginAt;
  UserAccountStatus status;
  final String avatarText;
  String memberPackage;
  DateTime? memberStartAt;
  DateTime? memberEndAt;
  int orderCount;
  int orderAmountCents;
  String loginIp;
  BackendInviteRelationInfo? inviteRelation;
}

class MemberUser {
  MemberUser({
    required this.userId,
    required this.phone,
    required this.nickname,
    required this.packageName,
    required this.status,
    required this.openedAt,
    required this.expiresAt,
    required this.source,
  });

  final String userId;
  final String phone;
  String nickname;
  String packageName;
  MemberStatus status;
  DateTime? openedAt;
  DateTime? expiresAt;
  String source;
}

class MemberPackage {
  const MemberPackage({
    required this.name,
    required this.duration,
    required this.priceCents,
    required this.status,
  });

  final String name;
  final String duration;
  final int priceCents;
  final String status;
}

class PointAccount {
  PointAccount({
    required this.userId,
    required this.phone,
    required this.nickname,
    required this.points,
    required this.status,
    required this.lastChangedAt,
  });

  final String userId;
  final String phone;
  String nickname;
  int points;
  PointAccountStatus status;
  DateTime lastChangedAt;
}

class PointLedger {
  PointLedger({
    required this.id,
    required this.userId,
    required this.phone,
    required this.type,
    required this.amount,
    required this.reason,
    required this.balanceAfter,
    required this.changedAt,
  });

  final String id;
  final String userId;
  final String phone;
  final String type;
  final int amount;
  final String reason;
  final int balanceAfter;
  final DateTime changedAt;
}

class AdminOrder {
  AdminOrder({
    required this.orderNo,
    required this.userId,
    required this.phone,
    required this.productName,
    required this.productType,
    required this.amountCents,
    required this.status,
    required this.channel,
    required this.createdAt,
    required this.paidAt,
    required this.providerOrderNo,
  });

  final String orderNo;
  final String userId;
  final String phone;
  final String productName;
  final String productType;
  final int amountCents;
  String status;
  final String channel;
  final DateTime createdAt;
  DateTime? paidAt;
  final String providerOrderNo;
}

class SmsRecord {
  SmsRecord({
    required this.id,
    required this.phone,
    required this.code,
    required this.scene,
    required this.channel,
    required this.status,
    required this.expiresAt,
    required this.requestIp,
    required this.deviceId,
    required this.createdAt,
    this.codeVisible = true,
    this.verifiedAt,
    this.failureReason,
  });

  final String id;
  final String phone;
  final String code;
  final String scene;
  final String channel;
  String status;
  final DateTime? expiresAt;
  DateTime? verifiedAt;
  final String requestIp;
  final String deviceId;
  final DateTime createdAt;
  final bool codeVisible;
  final String? failureReason;
}

class AdminConfigItem {
  const AdminConfigItem({
    required this.configKey,
    required this.configValueJson,
    required this.status,
    this.updatedAt,
  });

  final String configKey;
  final String configValueJson;
  final String status;
  final String? updatedAt;

  factory AdminConfigItem.fromJson(Map<String, dynamic> json) {
    return AdminConfigItem(
      configKey: '${json['configKey'] ?? ''}',
      configValueJson: '${json['configValueJson'] ?? '[]'}',
      status: '${json['status'] ?? ''}',
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

/// 后台版本更新总策略。
///
/// 对应后端 `app.version_policy` 配置项，管理 Android 官方渠道、Android 应用商店渠道和 iOS 默认渠道。
class VersionUpdatePolicy {
  const VersionUpdatePolicy({
    required this.enabled,
    required this.androidOffice,
    required this.androidStore,
    required this.iosDefault,
  });

  final bool enabled;
  final VersionChannelPolicy androidOffice;
  final VersionChannelPolicy androidStore;
  final VersionChannelPolicy iosDefault;

  factory VersionUpdatePolicy.fromJson(Map<String, dynamic> json) {
    return VersionUpdatePolicy(
      enabled: json['enabled'] == true,
      androidOffice: VersionChannelPolicy.fromJson(
        asMap(asMap(json['android'])['office']),
        fallbackActionType: 'DOWNLOAD_APK',
      ),
      androidStore: VersionChannelPolicy.fromJson(
        asMap(asMap(json['android'])['store']),
        fallbackActionType: 'APP_STORE',
      ),
      iosDefault: VersionChannelPolicy.fromJson(
        asMap(asMap(json['ios'])['default']),
        fallbackActionType: 'APP_STORE',
      ).copyWith(actionType: 'APP_STORE'),
    );
  }

  factory VersionUpdatePolicy.fromConfigItem(AdminConfigItem item) {
    try {
      return VersionUpdatePolicy.fromJson(
        asMap(jsonDecode(item.configValueJson)),
      );
    } catch (_) {
      return VersionUpdatePolicy.defaults;
    }
  }

  VersionUpdatePolicy copyWith({
    bool? enabled,
    VersionChannelPolicy? androidOffice,
    VersionChannelPolicy? androidStore,
    VersionChannelPolicy? iosDefault,
  }) {
    return VersionUpdatePolicy(
      enabled: enabled ?? this.enabled,
      androidOffice: androidOffice ?? this.androidOffice,
      androidStore: androidStore ?? this.androidStore,
      iosDefault: iosDefault ?? this.iosDefault,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'enabled': enabled,
      'android': {
        'office': androidOffice.toJson(),
        'store': androidStore.toJson(),
      },
      'ios': {'default': iosDefault.copyWith(actionType: 'APP_STORE').toJson()},
    };
  }

  String toConfigJson() => jsonEncode(toJson());

  static const defaults = VersionUpdatePolicy(
    enabled: false,
    androidOffice: VersionChannelPolicy(
      latestVersionName: '',
      latestVersionCode: 0,
      minSupportedVersionCode: 0,
      forceUpdate: false,
      actionType: 'DOWNLOAD_APK',
      downloadUrl: '',
      storeUrl: '',
      title: '发现新版本',
      message: '请升级到最新版本',
      releaseNotes: [],
    ),
    androidStore: VersionChannelPolicy(
      latestVersionName: '',
      latestVersionCode: 0,
      minSupportedVersionCode: 0,
      forceUpdate: false,
      actionType: 'APP_STORE',
      downloadUrl: '',
      storeUrl: '',
      title: '发现新版本',
      message: '请前往应用商店升级到最新版本',
      releaseNotes: [],
    ),
    iosDefault: VersionChannelPolicy(
      latestVersionName: '',
      latestVersionCode: 0,
      minSupportedVersionCode: 0,
      forceUpdate: false,
      actionType: 'APP_STORE',
      downloadUrl: '',
      storeUrl: '',
      title: '发现新版本',
      message: '请前往 App Store 升级到最新版本',
      releaseNotes: [],
    ),
  );
}

/// 单个平台渠道的版本更新配置。
class VersionChannelPolicy {
  const VersionChannelPolicy({
    required this.latestVersionName,
    required this.latestVersionCode,
    required this.minSupportedVersionCode,
    required this.forceUpdate,
    required this.actionType,
    required this.downloadUrl,
    required this.storeUrl,
    required this.title,
    required this.message,
    required this.releaseNotes,
  });

  final String latestVersionName;
  final int latestVersionCode;
  final int minSupportedVersionCode;
  final bool forceUpdate;
  final String actionType;
  final String downloadUrl;
  final String storeUrl;
  final String title;
  final String message;
  final List<String> releaseNotes;

  factory VersionChannelPolicy.fromJson(
    Map<String, dynamic> json, {
    required String fallbackActionType,
  }) {
    return VersionChannelPolicy(
      latestVersionName: '${json['latestVersionName'] ?? ''}',
      latestVersionCode: (json['latestVersionCode'] as num?)?.toInt() ?? 0,
      minSupportedVersionCode:
          (json['minSupportedVersionCode'] as num?)?.toInt() ?? 0,
      forceUpdate: json['forceUpdate'] == true,
      actionType: '${json['actionType'] ?? fallbackActionType}'.toUpperCase(),
      downloadUrl: '${json['downloadUrl'] ?? ''}',
      storeUrl: '${json['storeUrl'] ?? ''}',
      title: '${json['title'] ?? '发现新版本'}',
      message: '${json['message'] ?? '请升级到最新版本'}',
      releaseNotes: _stringList(json['releaseNotes']),
    );
  }

  VersionChannelPolicy copyWith({
    String? latestVersionName,
    int? latestVersionCode,
    int? minSupportedVersionCode,
    bool? forceUpdate,
    String? actionType,
    String? downloadUrl,
    String? storeUrl,
    String? title,
    String? message,
    List<String>? releaseNotes,
  }) {
    return VersionChannelPolicy(
      latestVersionName: latestVersionName ?? this.latestVersionName,
      latestVersionCode: latestVersionCode ?? this.latestVersionCode,
      minSupportedVersionCode:
          minSupportedVersionCode ?? this.minSupportedVersionCode,
      forceUpdate: forceUpdate ?? this.forceUpdate,
      actionType: actionType ?? this.actionType,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      storeUrl: storeUrl ?? this.storeUrl,
      title: title ?? this.title,
      message: message ?? this.message,
      releaseNotes: releaseNotes ?? this.releaseNotes,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'latestVersionName': latestVersionName.trim(),
      'latestVersionCode': latestVersionCode,
      'minSupportedVersionCode': minSupportedVersionCode,
      'forceUpdate': forceUpdate,
      'actionType': actionType.trim().toUpperCase(),
      'downloadUrl': downloadUrl.trim(),
      'storeUrl': storeUrl.trim(),
      'title': title.trim(),
      'message': message.trim(),
      'releaseNotes': releaseNotes
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
    };
  }
}

/// 百度 VOD 音色刷新摘要。
///
/// 后台点击“从百度获取音色”后，后端返回本次写入的配置项、数量和更新时间。
class InviteRulesConfig {
  const InviteRulesConfig({
    required this.registerRewardPoints,
    required this.level1Rate,
    required this.level2Rate,
    required this.level3Rate,
    required this.level2Threshold,
    required this.level3Threshold,
    required this.indirectCommissionRate,
    required this.minWithdrawCents,
    required this.landingDownloadUrl,
  });

  final int registerRewardPoints;
  final int level1Rate;
  final int level2Rate;
  final int level3Rate;
  final int level2Threshold;
  final int level3Threshold;
  final int indirectCommissionRate;
  final int minWithdrawCents;
  final String landingDownloadUrl;

  Map<String, Object?> toPayload() {
    return <String, Object?>{
      'registerRewardPoints': registerRewardPoints,
      'directCommissionRates': <String, int>{
        'level1': level1Rate,
        'level2': level2Rate,
        'level3': level3Rate,
      },
      'agentLevelThresholds': <String, int>{
        'level2': level2Threshold,
        'level3': level3Threshold,
      },
      'indirectCommissionRate': indirectCommissionRate,
      'minWithdrawCents': minWithdrawCents,
      'landingDownloadUrl': landingDownloadUrl,
    };
  }

  factory InviteRulesConfig.fromJson(Map<String, dynamic> json) {
    final rates = asMap(json['directCommissionRates']);
    final thresholds = asMap(json['agentLevelThresholds']);
    return InviteRulesConfig(
      registerRewardPoints:
          (json['registerRewardPoints'] as num?)?.toInt() ?? 10,
      level1Rate: (rates['level1'] as num?)?.toInt() ?? 10,
      level2Rate: (rates['level2'] as num?)?.toInt() ?? 20,
      level3Rate: (rates['level3'] as num?)?.toInt() ?? 30,
      level2Threshold: (thresholds['level2'] as num?)?.toInt() ?? 10,
      level3Threshold: (thresholds['level3'] as num?)?.toInt() ?? 30,
      indirectCommissionRate:
          (json['indirectCommissionRate'] as num?)?.toInt() ?? 10,
      minWithdrawCents: (json['minWithdrawCents'] as num?)?.toInt() ?? 100,
      landingDownloadUrl:
          json['landingDownloadUrl']?.toString() ??
          'https://example.com/download',
    );
  }

  static const defaults = InviteRulesConfig(
    registerRewardPoints: 10,
    level1Rate: 10,
    level2Rate: 20,
    level3Rate: 30,
    level2Threshold: 10,
    level3Threshold: 30,
    indirectCommissionRate: 10,
    minWithdrawCents: 100,
    landingDownloadUrl: 'https://example.com/download',
  );
}

/// 后台任务中心规则配置。
///
/// 对应后端 `/api/admin/task-center/rules` 的查询与保存数据结构。
class TaskCenterRulesConfig {
  const TaskCenterRulesConfig({
    required this.enabled,
    required this.checkInRewards,
    required this.inviteTaskTitle,
    required this.inviteTaskDescription,
    required this.inviteTaskTarget,
    required this.inviteTaskRewardText,
    required this.inviteTaskActionText,
  });

  /// 是否启用任务中心；关闭后 App 不允许签到领取积分。
  final bool enabled;

  /// 7 天连续签到奖励配置，必须保持 7 个正整数。
  final List<int> checkInRewards;

  /// 邀请好友每日任务在 App 中展示的标题。
  final String inviteTaskTitle;

  /// 邀请好友每日任务在 App 中展示的说明文案。
  final String inviteTaskDescription;

  /// 邀请好友每日任务的目标人数，用于进度展示。
  final int inviteTaskTarget;

  /// 邀请好友每日任务的奖励展示文案，例如 `+10/人`。
  final String inviteTaskRewardText;

  /// 邀请好友每日任务按钮文案，例如 `去邀请`。
  final String inviteTaskActionText;

  /// 转换为后台保存接口需要的请求体。
  Map<String, Object?> toPayload() {
    return <String, Object?>{
      'enabled': enabled,
      'checkInRewards': checkInRewards,
      'inviteTaskTitle': inviteTaskTitle,
      'inviteTaskDescription': inviteTaskDescription,
      'inviteTaskTarget': inviteTaskTarget,
      'inviteTaskRewardText': inviteTaskRewardText,
      'inviteTaskActionText': inviteTaskActionText,
    };
  }

  /// 从后台规则查询接口返回体解析为配置对象。
  factory TaskCenterRulesConfig.fromJson(Map<String, dynamic> json) {
    final rewards = asList(json['checkInRewards'])
        .map((item) => (item as num?)?.toInt() ?? 0)
        .where((value) => value > 0)
        .toList();
    return TaskCenterRulesConfig(
      enabled: json['enabled'] != false,
      checkInRewards: rewards.length == 7 ? rewards : defaults.checkInRewards,
      inviteTaskTitle: '${json['inviteTaskTitle'] ?? defaults.inviteTaskTitle}',
      inviteTaskDescription:
          '${json['inviteTaskDescription'] ?? defaults.inviteTaskDescription}',
      inviteTaskTarget:
          (json['inviteTaskTarget'] as num?)?.toInt() ??
          defaults.inviteTaskTarget,
      inviteTaskRewardText:
          '${json['inviteTaskRewardText'] ?? defaults.inviteTaskRewardText}',
      inviteTaskActionText:
          '${json['inviteTaskActionText'] ?? defaults.inviteTaskActionText}',
    );
  }

  /// 复制并替换部分配置，供页面局部编辑或测试构造使用。
  TaskCenterRulesConfig copyWith({
    bool? enabled,
    List<int>? checkInRewards,
    String? inviteTaskTitle,
    String? inviteTaskDescription,
    int? inviteTaskTarget,
    String? inviteTaskRewardText,
    String? inviteTaskActionText,
  }) {
    return TaskCenterRulesConfig(
      enabled: enabled ?? this.enabled,
      checkInRewards: checkInRewards ?? this.checkInRewards,
      inviteTaskTitle: inviteTaskTitle ?? this.inviteTaskTitle,
      inviteTaskDescription:
          inviteTaskDescription ?? this.inviteTaskDescription,
      inviteTaskTarget: inviteTaskTarget ?? this.inviteTaskTarget,
      inviteTaskRewardText: inviteTaskRewardText ?? this.inviteTaskRewardText,
      inviteTaskActionText: inviteTaskActionText ?? this.inviteTaskActionText,
    );
  }

  /// 服务端缺字段时使用的安全默认任务中心规则。
  static const defaults = TaskCenterRulesConfig(
    enabled: true,
    checkInRewards: [3, 3, 4, 3, 4, 5, 10],
    inviteTaskTitle: '邀请好友领积分',
    inviteTaskDescription: '邀请好友注册，复用邀请奖励',
    inviteTaskTarget: 1,
    inviteTaskRewardText: '+10/人',
    inviteTaskActionText: '去邀请',
  );
}

class InviteAgentConfig {
  const InviteAgentConfig({
    required this.userId,
    required this.agentLevel,
    required this.directInviteCount,
    required this.indirectCommissionEnabled,
    required this.remark,
    this.updatedAt,
    this.user,
    this.directInviter,
    this.indirectInviter,
    this.directInvitees = const [],
    this.indirectInvitees = const [],
  });

  final String userId;
  final int agentLevel;
  final int directInviteCount;
  final bool indirectCommissionEnabled;
  final String remark;
  final String? updatedAt;
  final BackendInviteUserSummary? user;
  final BackendInviteUserSummary? directInviter;
  final BackendInviteUserSummary? indirectInviter;
  final List<BackendInviteUserSummary> directInvitees;
  final List<BackendInviteUserSummary> indirectInvitees;

  factory InviteAgentConfig.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final directInviter = json['directInviter'];
    final indirectInviter = json['indirectInviter'];
    return InviteAgentConfig(
      userId: '${json['userId'] ?? ''}',
      agentLevel: (json['agentLevel'] as num?)?.toInt() ?? 1,
      directInviteCount: (json['directInviteCount'] as num?)?.toInt() ?? 0,
      indirectCommissionEnabled: json['indirectCommissionEnabled'] == true,
      remark: '${json['remark'] ?? ''}',
      updatedAt: json['updatedAt']?.toString(),
      user: user == null
          ? null
          : BackendInviteUserSummary.fromJson(asMap(user)),
      directInviter: directInviter == null
          ? null
          : BackendInviteUserSummary.fromJson(asMap(directInviter)),
      indirectInviter: indirectInviter == null
          ? null
          : BackendInviteUserSummary.fromJson(asMap(indirectInviter)),
      directInvitees: asList(
        json['directInvitees'],
      ).map((item) => BackendInviteUserSummary.fromJson(asMap(item))).toList(),
      indirectInvitees: asList(
        json['indirectInvitees'],
      ).map((item) => BackendInviteUserSummary.fromJson(asMap(item))).toList(),
    );
  }
}

class InviteWithdrawalAdminItem {
  const InviteWithdrawalAdminItem({
    required this.id,
    required this.userId,
    required this.amountCents,
    required this.channel,
    required this.accountNoMasked,
    required this.accountName,
    required this.status,
    required this.reviewRemark,
    this.reviewedAt,
    this.paidAt,
    this.createdAt,
  });

  final String id;
  final String userId;
  final int amountCents;
  final String channel;
  final String accountNoMasked;
  final String accountName;
  final String status;
  final String reviewRemark;
  final String? reviewedAt;
  final String? paidAt;
  final String? createdAt;

  String get statusLabel {
    return switch (status) {
      'PENDING_REVIEW' => '待审核',
      'APPROVED' => '待打款',
      'REJECTED' => '已驳回',
      'PAID' => '已打款',
      'PAY_FAILED' => '打款失败',
      _ => status,
    };
  }

  factory InviteWithdrawalAdminItem.fromJson(Map<String, dynamic> json) {
    return InviteWithdrawalAdminItem(
      id: '${json['id'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      channel: '${json['channel'] ?? ''}',
      accountNoMasked: '${json['accountNoMasked'] ?? ''}',
      accountName: '${json['accountName'] ?? ''}',
      status: '${json['status'] ?? ''}',
      reviewRemark: '${json['reviewRemark'] ?? ''}',
      reviewedAt: json['reviewedAt']?.toString(),
      paidAt: json['paidAt']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }

  InviteWithdrawalAdminItem copyWith({
    String? status,
    String? reviewRemark,
    String? reviewedAt,
    String? paidAt,
  }) {
    return InviteWithdrawalAdminItem(
      id: id,
      userId: userId,
      amountCents: amountCents,
      channel: channel,
      accountNoMasked: accountNoMasked,
      accountName: accountName,
      status: status ?? this.status,
      reviewRemark: reviewRemark ?? this.reviewRemark,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      paidAt: paidAt ?? this.paidAt,
      createdAt: createdAt,
    );
  }
}

class RedeemCodeBatch {
  const RedeemCodeBatch({
    required this.id,
    required this.batchName,
    required this.productType,
    required this.codeCount,
    required this.perUserLimit,
    required this.redeemedCount,
    required this.status,
    this.rewardPoints,
    this.membershipDays,
    this.totalLimit,
    this.validFrom,
    this.validUntil,
    this.remark,
    this.createdAt,
    this.updatedAt,
    this.generatedCodes = const [],
  });

  final String id;
  final String batchName;
  final String productType;
  final int? rewardPoints;
  final int? membershipDays;
  final int codeCount;
  final int perUserLimit;
  final int? totalLimit;
  final int redeemedCount;
  final String status;
  final String? validFrom;
  final String? validUntil;
  final String? remark;
  final String? createdAt;
  final String? updatedAt;
  final List<String> generatedCodes;

  String get productTypeLabel {
    return switch (productType) {
      'POINTS' => '积分',
      'MEMBERSHIP' => '会员',
      _ => productType,
    };
  }

  String get statusLabel {
    return switch (status) {
      'ACTIVE' => '启用',
      'DISABLED' => '停用',
      _ => status,
    };
  }

  String get rewardText {
    if (productType == 'POINTS') {
      return '${rewardPoints ?? 0} 积分';
    }
    if (productType == 'MEMBERSHIP') {
      return '${membershipDays ?? 0} 天会员';
    }
    return '-';
  }

  factory RedeemCodeBatch.fromJson(Map<String, dynamic> json) {
    return RedeemCodeBatch(
      id: '${json['id'] ?? ''}',
      batchName: '${json['batchName'] ?? ''}',
      productType: '${json['productType'] ?? ''}',
      rewardPoints: (json['rewardPoints'] as num?)?.toInt(),
      membershipDays: (json['membershipDays'] as num?)?.toInt(),
      codeCount: (json['codeCount'] as num?)?.toInt() ?? 0,
      perUserLimit: (json['perUserLimit'] as num?)?.toInt() ?? 1,
      totalLimit: (json['totalLimit'] as num?)?.toInt(),
      redeemedCount: (json['redeemedCount'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? ''}',
      validFrom: json['validFrom']?.toString(),
      validUntil: json['validUntil']?.toString(),
      remark: json['remark']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      generatedCodes: asList(
        json['generatedCodes'],
      ).map((item) => '$item').toList(),
    );
  }

  RedeemCodeBatch copyWith({
    String? status,
    String? remark,
    int? redeemedCount,
    List<String>? generatedCodes,
  }) {
    return RedeemCodeBatch(
      id: id,
      batchName: batchName,
      productType: productType,
      rewardPoints: rewardPoints,
      membershipDays: membershipDays,
      codeCount: codeCount,
      perUserLimit: perUserLimit,
      totalLimit: totalLimit,
      redeemedCount: redeemedCount ?? this.redeemedCount,
      status: status ?? this.status,
      validFrom: validFrom,
      validUntil: validUntil,
      remark: remark ?? this.remark,
      createdAt: createdAt,
      updatedAt: updatedAt,
      generatedCodes: generatedCodes ?? this.generatedCodes,
    );
  }
}

class RedeemCodeRedemption {
  const RedeemCodeRedemption({
    required this.id,
    required this.batchId,
    required this.code,
    required this.userId,
    required this.productType,
    required this.status,
    this.rewardPoints,
    this.membershipDays,
    this.redeemedAt,
  });

  final String id;
  final String batchId;
  final String code;
  final String userId;
  final String productType;
  final int? rewardPoints;
  final int? membershipDays;
  final String status;
  final String? redeemedAt;

  String get productTypeLabel {
    return switch (productType) {
      'POINTS' => '积分',
      'MEMBERSHIP' => '会员',
      _ => productType,
    };
  }

  String get rewardText {
    if (productType == 'POINTS') {
      return '${rewardPoints ?? 0} 积分';
    }
    if (productType == 'MEMBERSHIP') {
      return '${membershipDays ?? 0} 天会员';
    }
    return '-';
  }

  factory RedeemCodeRedemption.fromJson(Map<String, dynamic> json) {
    return RedeemCodeRedemption(
      id: '${json['id'] ?? ''}',
      batchId: '${json['batchId'] ?? ''}',
      code: '${json['code'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      productType: '${json['productType'] ?? ''}',
      rewardPoints: (json['rewardPoints'] as num?)?.toInt(),
      membershipDays: (json['membershipDays'] as num?)?.toInt(),
      status: '${json['status'] ?? ''}',
      redeemedAt: json['redeemedAt']?.toString(),
    );
  }
}

class AdminAppOption {
  const AdminAppOption({
    required this.appCode,
    required this.schema,
    this.defaultFlag = false,
  });

  final String appCode;
  final String schema;
  final bool defaultFlag;

  String get label {
    return switch (appCode) {
      'android_interview' => 'Offer Hunter',
      'zhixingli' => '知行力',
      'solfeggio' => '钢琴视奏',
      'melodeer' => '小鹿写歌',
      _ => appCode,
    };
  }

  factory AdminAppOption.fromJson(Map<String, dynamic> json) {
    return AdminAppOption(
      appCode: '${json['appCode'] ?? ''}',
      schema: '${json['schema'] ?? ''}',
      defaultFlag: json['defaultFlag'] == true,
    );
  }
}

class SolfeggioAdminSong {
  const SolfeggioAdminSong({
    this.id,
    required this.songKey,
    required this.title,
    required this.composer,
    required this.difficulty,
    required this.level,
    required this.requiredLevel,
    this.requiredChordStage = 0,
    this.accessTier = 'MEMBER',
    required this.coverUrl,
    required this.copyrightStatus,
    required this.copyrightSource,
    required this.onlineStatus,
    required this.sortOrder,
    this.updatedAt,
  });

  final int? id;
  final String songKey;
  final String title;
  final String composer;
  final String difficulty;
  final int level;

  /// 固定权限配置返回的只读门槛，不提交到曲目编辑接口。
  final int requiredLevel;
  final int requiredChordStage;
  final String accessTier;
  final String coverUrl;
  final String copyrightStatus;
  final String copyrightSource;
  final String onlineStatus;
  final int sortOrder;
  final String? updatedAt;

  bool get published => onlineStatus.toUpperCase() == 'PUBLISHED';

  factory SolfeggioAdminSong.fromJson(Map<String, dynamic> json) {
    return SolfeggioAdminSong(
      id: (json['id'] as num?)?.toInt(),
      songKey: '${json['songKey'] ?? ''}',
      title: '${json['title'] ?? ''}',
      composer: '${json['composer'] ?? ''}',
      difficulty: '${json['difficulty'] ?? 'EASY'}',
      level: (json['level'] as num?)?.toInt() ?? 1,
      requiredLevel: (json['requiredLevel'] as num?)?.toInt() ?? 0,
      requiredChordStage: (json['requiredChordStage'] as num?)?.toInt() ?? 0,
      accessTier: '${json['accessTier'] ?? 'MEMBER'}',
      coverUrl: '${json['coverUrl'] ?? ''}',
      copyrightStatus: '${json['copyrightStatus'] ?? 'PUBLIC_DOMAIN'}',
      copyrightSource: '${json['copyrightSource'] ?? ''}',
      onlineStatus: '${json['onlineStatus'] ?? 'DRAFT'}',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, Object?> toPayload() {
    return {
      if (id != null) 'id': id,
      if (songKey.trim().isNotEmpty) 'songKey': songKey.trim(),
      'title': title.trim(),
      if (composer.trim().isNotEmpty) 'composer': composer.trim(),
      'difficulty': difficulty.trim().isEmpty ? 'EASY' : difficulty.trim(),
      'level': level,
      if (coverUrl.trim().isNotEmpty) 'coverUrl': coverUrl.trim(),
      'copyrightStatus': copyrightStatus.trim().isEmpty
          ? 'PUBLIC_DOMAIN'
          : copyrightStatus.trim(),
      if (copyrightSource.trim().isNotEmpty)
        'copyrightSource': copyrightSource.trim(),
      'sortOrder': sortOrder,
    };
  }

  SolfeggioAdminSong copyWith({String? onlineStatus}) {
    return SolfeggioAdminSong(
      id: id,
      songKey: songKey,
      title: title,
      composer: composer,
      difficulty: difficulty,
      level: level,
      requiredLevel: requiredLevel,
      requiredChordStage: requiredChordStage,
      accessTier: accessTier,
      coverUrl: coverUrl,
      copyrightStatus: copyrightStatus,
      copyrightSource: copyrightSource,
      onlineStatus: onlineStatus ?? this.onlineStatus,
      sortOrder: sortOrder,
      updatedAt: updatedAt,
    );
  }
}

class SolfeggioAdminArrangement {
  const SolfeggioAdminArrangement({
    this.id,
    required this.songId,
    required this.arrangementKey,
    required this.title,
    required this.mode,
    required this.staffType,
    required this.keySignature,
    required this.timeSignature,
    required this.bpm,
    required this.phoneModeAvailable,
    required this.pianoModeAvailable,
    required this.status,
    required this.sheetJson,
    this.updatedAt,
  });

  final int? id;
  final int songId;
  final String arrangementKey;
  final String title;
  final String mode;
  final String staffType;
  final String keySignature;
  final String timeSignature;
  final int bpm;
  final bool phoneModeAvailable;
  final bool pianoModeAvailable;
  final String status;
  final Map<String, dynamic> sheetJson;
  final String? updatedAt;

  bool get published => status.toUpperCase() == 'PUBLISHED';

  factory SolfeggioAdminArrangement.fromJson(Map<String, dynamic> json) {
    return SolfeggioAdminArrangement(
      id: (json['id'] as num?)?.toInt(),
      songId: (json['songId'] as num?)?.toInt() ?? 0,
      arrangementKey: '${json['arrangementKey'] ?? ''}',
      title: '${json['title'] ?? ''}',
      mode: '${json['mode'] ?? 'PHONE'}',
      staffType: '${json['staffType'] ?? ''}',
      keySignature: '${json['keySignature'] ?? ''}',
      timeSignature: '${json['timeSignature'] ?? ''}',
      bpm: (json['bpm'] as num?)?.toInt() ?? 80,
      phoneModeAvailable: json['phoneModeAvailable'] == true,
      pianoModeAvailable: json['pianoModeAvailable'] == true,
      status: '${json['status'] ?? 'DRAFT'}',
      sheetJson: asMap(json['sheetJson']),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, Object?> toPayload() {
    return {
      if (id != null) 'id': id,
      'songId': songId,
      if (arrangementKey.trim().isNotEmpty)
        'arrangementKey': arrangementKey.trim(),
      if (title.trim().isNotEmpty) 'title': title.trim(),
      'mode': mode.trim().isEmpty ? 'PHONE' : mode.trim(),
      if (staffType.trim().isNotEmpty) 'staffType': staffType.trim(),
      if (keySignature.trim().isNotEmpty) 'keySignature': keySignature.trim(),
      if (timeSignature.trim().isNotEmpty)
        'timeSignature': timeSignature.trim(),
      'bpm': bpm,
      'phoneModeAvailable': phoneModeAvailable,
      'pianoModeAvailable': pianoModeAvailable,
      'sheetJson': sheetJson,
    };
  }

  SolfeggioAdminArrangement copyWith({
    int? id,
    int? songId,
    String? arrangementKey,
    String? title,
    String? mode,
    String? staffType,
    String? keySignature,
    String? timeSignature,
    int? bpm,
    bool? phoneModeAvailable,
    bool? pianoModeAvailable,
    String? status,
    Map<String, dynamic>? sheetJson,
    String? updatedAt,
  }) {
    return SolfeggioAdminArrangement(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      arrangementKey: arrangementKey ?? this.arrangementKey,
      title: title ?? this.title,
      mode: mode ?? this.mode,
      staffType: staffType ?? this.staffType,
      keySignature: keySignature ?? this.keySignature,
      timeSignature: timeSignature ?? this.timeSignature,
      bpm: bpm ?? this.bpm,
      phoneModeAvailable: phoneModeAvailable ?? this.phoneModeAvailable,
      pianoModeAvailable: pianoModeAvailable ?? this.pianoModeAvailable,
      status: status ?? this.status,
      sheetJson: sheetJson ?? this.sheetJson,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SolfeggioPublishResult {
  const SolfeggioPublishResult({required this.id, required this.status});

  final int id;
  final String status;

  factory SolfeggioPublishResult.fromJson(Map<String, dynamic> json) {
    return SolfeggioPublishResult(
      id: (json['id'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? ''}',
    );
  }
}

class SolfeggioCatalogSummary {
  const SolfeggioCatalogSummary({
    required this.totalSongs,
    required this.publishedSongs,
    required this.copyrightIssues,
    required this.incompleteSongs,
  });

  final int totalSongs;
  final int publishedSongs;
  final int copyrightIssues;
  final int incompleteSongs;

  factory SolfeggioCatalogSummary.fromJson(Map<String, dynamic> json) {
    return SolfeggioCatalogSummary(
      totalSongs: (json['totalSongs'] as num?)?.toInt() ?? 0,
      publishedSongs: (json['publishedSongs'] as num?)?.toInt() ?? 0,
      copyrightIssues:
          (json['copyrightIssueSongs'] as num?)?.toInt() ??
          (json['copyrightIssues'] as num?)?.toInt() ??
          0,
      incompleteSongs: (json['incompleteSongs'] as num?)?.toInt() ?? 0,
    );
  }
}

class SolfeggioCheckItem {
  const SolfeggioCheckItem({
    required this.code,
    required this.label,
    required this.message,
    required this.severity,
    required this.path,
  });

  final String code;
  final String label;
  final String message;
  final String severity;
  final String path;

  bool get passed => severity.toUpperCase() == 'PASS';

  factory SolfeggioCheckItem.fromJson(Map<String, dynamic> json) {
    return SolfeggioCheckItem(
      code: '${json['code'] ?? ''}',
      label: '${json['label'] ?? ''}',
      message: '${json['message'] ?? ''}',
      severity: '${json['severity'] ?? ''}',
      path: '${json['path'] ?? ''}',
    );
  }
}

class SolfeggioPublishCheck {
  const SolfeggioPublishCheck({required this.valid, required this.checks});

  final bool valid;
  final List<SolfeggioCheckItem> checks;

  int get errors =>
      checks.where((item) => item.severity.toUpperCase() == 'ERROR').length;
  int get warnings =>
      checks.where((item) => item.severity.toUpperCase() == 'WARNING').length;

  factory SolfeggioPublishCheck.fromJson(Map<String, dynamic> json) {
    return SolfeggioPublishCheck(
      valid: json['valid'] == true,
      checks: asList(
        json['checks'],
      ).map((item) => SolfeggioCheckItem.fromJson(asMap(item))).toList(),
    );
  }
}

class AiModelProvider {
  const AiModelProvider({
    required this.id,
    required this.providerCode,
    required this.providerName,
    required this.logoUrl,
    required this.status,
    required this.sortOrder,
    required this.remark,
  });

  final String id;
  final String providerCode;
  final String providerName;
  final String logoUrl;
  final int status;
  final int sortOrder;
  final String remark;

  bool get enabled => status == 1;

  Map<String, Object?> toPayload() => {
    'providerCode': providerCode,
    'providerName': providerName,
    'logoUrl': logoUrl,
    'status': status,
    'sortOrder': sortOrder,
    'remark': remark,
  };

  factory AiModelProvider.fromJson(Map<String, dynamic> json) {
    return AiModelProvider(
      id: '${json['id'] ?? ''}',
      providerCode: '${json['providerCode'] ?? ''}',
      providerName: '${json['providerName'] ?? ''}',
      logoUrl: '${json['logoUrl'] ?? ''}',
      status: (json['status'] as num?)?.toInt() ?? 1,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      remark: '${json['remark'] ?? ''}',
    );
  }
}

class AiModelConfig {
  const AiModelConfig({
    required this.id,
    required this.capabilityType,
    required this.providerCode,
    required this.providerName,
    required this.providerLogoUrl,
    required this.modelCode,
    required this.modelName,
    required this.paramsJson,
    required this.chargeItemCode,
    required this.chargeItemName,
    required this.unitType,
    required this.unitPoints,
    required this.pricingVersion,
    required this.defaultFlag,
    required this.enabled,
    required this.sortOrder,
    required this.remark,
    this.sceneCode = '',
  });

  final String id;

  /// 业务场景编码（后端新增、编辑必填，同一能力可按场景配置不同默认模型）。
  final String sceneCode;
  final String capabilityType;
  final String providerCode;
  final String providerName;
  final String providerLogoUrl;
  final String modelCode;
  final String modelName;
  final String paramsJson;
  final String chargeItemCode;
  final String chargeItemName;
  final String unitType;
  final int unitPoints;
  final int pricingVersion;
  final bool defaultFlag;
  final bool enabled;
  final int sortOrder;
  final String remark;

  AiModelConfig copyWith({String? id, bool? defaultFlag, bool? enabled}) {
    return AiModelConfig(
      id: id ?? this.id,
      sceneCode: sceneCode,
      capabilityType: capabilityType,
      providerCode: providerCode,
      providerName: providerName,
      providerLogoUrl: providerLogoUrl,
      modelCode: modelCode,
      modelName: modelName,
      paramsJson: paramsJson,
      chargeItemCode: chargeItemCode,
      chargeItemName: chargeItemName,
      unitType: unitType,
      unitPoints: unitPoints,
      pricingVersion: pricingVersion,
      defaultFlag: defaultFlag ?? this.defaultFlag,
      enabled: enabled ?? this.enabled,
      sortOrder: sortOrder,
      remark: remark,
    );
  }

  Map<String, Object?> toPayload() => {
    'sceneCode': sceneCode,
    'capabilityType': capabilityType,
    'providerCode': providerCode,
    'modelCode': modelCode,
    'modelName': modelName,
    'paramsJson': paramsJson,
    'chargeItemCode': chargeItemCode,
    'defaultFlag': defaultFlag,
    'enabled': enabled,
    'sortOrder': sortOrder,
    'remark': remark,
  };

  factory AiModelConfig.fromJson(Map<String, dynamic> json) {
    return AiModelConfig(
      id: '${json['id'] ?? ''}',
      sceneCode: '${json['sceneCode'] ?? ''}',
      capabilityType: '${json['capabilityType'] ?? ''}',
      providerCode: '${json['providerCode'] ?? ''}',
      providerName: '${json['providerName'] ?? ''}',
      providerLogoUrl: '${json['providerLogoUrl'] ?? ''}',
      modelCode: '${json['modelCode'] ?? ''}',
      modelName: '${json['modelName'] ?? ''}',
      paramsJson: '${json['paramsJson'] ?? '{}'}',
      chargeItemCode: '${json['chargeItemCode'] ?? ''}',
      chargeItemName: '${json['chargeItemName'] ?? ''}',
      unitType: '${json['unitType'] ?? ''}',
      unitPoints: (json['unitPoints'] as num?)?.toInt() ?? 0,
      pricingVersion: (json['pricingVersion'] as num?)?.toInt() ?? 1,
      defaultFlag: json['defaultFlag'] == true,
      enabled: json['enabled'] != false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      remark: '${json['remark'] ?? ''}',
    );
  }
}

/// AI 模型表单里可选的业务场景：来自已有计费项和已有模型配置，不写死。
class AiModelSceneOption {
  const AiModelSceneOption({required this.code, this.name = ''});

  final String code;
  final String name;

  String get label => name.isEmpty ? code : '$name（$code）';
}

class PointBillingItem {
  const PointBillingItem({
    required this.id,
    required this.itemCode,
    required this.itemName,
    required this.unitType,
    required this.unitPoints,
    required this.pricingVersion,
    required this.status,
    required this.remark,
  });

  final String id;
  final String itemCode;
  final String itemName;
  final String unitType;
  final int unitPoints;
  final int pricingVersion;
  final int status;
  final String remark;

  bool get enabled => status == 1;

  Map<String, Object?> toPayload() => {
    'itemCode': itemCode,
    'itemName': itemName,
    'unitType': unitType,
    'unitPoints': unitPoints,
    'pricingVersion': pricingVersion,
    'status': status,
    'remark': remark,
  };

  factory PointBillingItem.fromJson(Map<String, dynamic> json) {
    return PointBillingItem(
      id: '${json['id'] ?? ''}',
      itemCode: '${json['itemCode'] ?? ''}',
      itemName: '${json['itemName'] ?? ''}',
      unitType: '${json['unitType'] ?? ''}',
      unitPoints: (json['unitPoints'] as num?)?.toInt() ?? 0,
      pricingVersion: (json['pricingVersion'] as num?)?.toInt() ?? 1,
      status: (json['status'] as num?)?.toInt() ?? 1,
      remark: '${json['remark'] ?? ''}',
    );
  }
}

class PointBillingBinding {
  const PointBillingBinding({
    required this.id,
    required this.bindingKey,
    required this.bindingName,
    required this.chargeItemCode,
    required this.chargeItemName,
    required this.unitType,
    required this.unitPoints,
    required this.pricingVersion,
    required this.status,
    required this.remark,
  });

  final String id;
  final String bindingKey;
  final String bindingName;
  final String chargeItemCode;
  final String chargeItemName;
  final String unitType;
  final int unitPoints;
  final int pricingVersion;
  final int status;
  final String remark;

  Map<String, Object?> toPayload() => {
    'bindingKey': bindingKey,
    'bindingName': bindingName,
    'chargeItemCode': chargeItemCode,
    'status': status,
    'remark': remark,
  };

  factory PointBillingBinding.fromJson(Map<String, dynamic> json) {
    return PointBillingBinding(
      id: '${json['id'] ?? ''}',
      bindingKey: '${json['bindingKey'] ?? ''}',
      bindingName: '${json['bindingName'] ?? ''}',
      chargeItemCode: '${json['chargeItemCode'] ?? ''}',
      chargeItemName: '${json['chargeItemName'] ?? ''}',
      unitType: '${json['unitType'] ?? ''}',
      unitPoints: (json['unitPoints'] as num?)?.toInt() ?? 0,
      pricingVersion: (json['pricingVersion'] as num?)?.toInt() ?? 1,
      status: (json['status'] as num?)?.toInt() ?? 1,
      remark: '${json['remark'] ?? ''}',
    );
  }
}

class PointChargeOrderSummary {
  const PointChargeOrderSummary({
    required this.orderNo,
    required this.userId,
    required this.bizType,
    required this.bizId,
    required this.sceneCode,
    required this.sceneName,
    required this.status,
    required this.totalPoints,
    required this.confirmedPoints,
    required this.refundedPoints,
    required this.createdAt,
  });

  final String orderNo;
  final int userId;
  final String bizType;
  final String bizId;
  final String sceneCode;
  final String sceneName;
  final String status;
  final int totalPoints;
  final int confirmedPoints;
  final int refundedPoints;
  final DateTime? createdAt;

  factory PointChargeOrderSummary.fromJson(Map<String, dynamic> json) {
    return PointChargeOrderSummary(
      orderNo: '${json['orderNo'] ?? ''}',
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      bizType: '${json['bizType'] ?? ''}',
      bizId: '${json['bizId'] ?? ''}',
      sceneCode: '${json['sceneCode'] ?? ''}',
      sceneName: '${json['sceneName'] ?? ''}',
      status: '${json['status'] ?? ''}',
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      confirmedPoints: (json['confirmedPoints'] as num?)?.toInt() ?? 0,
      refundedPoints: (json['refundedPoints'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
    );
  }
}

class PointChargeOrderDetail {
  const PointChargeOrderDetail({
    required this.orderNo,
    required this.userId,
    required this.sceneName,
    required this.status,
    required this.totalPoints,
    required this.lines,
    required this.batches,
  });

  final String orderNo;
  final int userId;
  final String sceneName;
  final String status;
  final int totalPoints;
  final List<PointChargeLine> lines;
  final List<PointChargeBatch> batches;

  factory PointChargeOrderDetail.fromJson(Map<String, dynamic> json) {
    return PointChargeOrderDetail(
      orderNo: '${json['orderNo'] ?? ''}',
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      sceneName: '${json['sceneName'] ?? ''}',
      status: '${json['status'] ?? ''}',
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      lines: asList(
        json['lines'],
      ).map((item) => PointChargeLine.fromJson(asMap(item))).toList(),
      batches: asList(
        json['batches'],
      ).map((item) => PointChargeBatch.fromJson(asMap(item))).toList(),
    );
  }
}

class PointChargeLine {
  const PointChargeLine({
    required this.providerName,
    required this.modelName,
    required this.chargeItemName,
    required this.unitPoints,
    required this.pricingVersion,
    required this.quantity,
    required this.subtotalPoints,
    required this.status,
  });

  final String providerName;
  final String modelName;
  final String chargeItemName;
  final int unitPoints;
  final int pricingVersion;
  final num quantity;
  final int subtotalPoints;
  final String status;

  factory PointChargeLine.fromJson(Map<String, dynamic> json) {
    return PointChargeLine(
      providerName: '${json['providerName'] ?? ''}',
      modelName: '${json['modelName'] ?? ''}',
      chargeItemName: '${json['chargeItemName'] ?? ''}',
      unitPoints: (json['unitPoints'] as num?)?.toInt() ?? 0,
      pricingVersion: (json['pricingVersion'] as num?)?.toInt() ?? 1,
      quantity: (json['chargeQuantity'] as num?) ?? 0,
      subtotalPoints: (json['subtotalPoints'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? ''}',
    );
  }
}

class PointChargeBatch {
  const PointChargeBatch({
    required this.batchNo,
    required this.status,
    required this.totalPoints,
  });

  final String batchNo;
  final String status;
  final int totalPoints;

  factory PointChargeBatch.fromJson(Map<String, dynamic> json) {
    return PointChargeBatch(
      batchNo: '${json['batchNo'] ?? ''}',
      status: '${json['status'] ?? ''}',
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 反馈类型；[songReport] 是小鹿写歌 App 内举报（后端 type=`SONG_REPORT`）。
enum FeedbackType { suggestion, bug, complaint, other, songReport }

extension FeedbackTypeCode on FeedbackType {
  /// 后端 type 取值；`songReport` 对应 `SONG_REPORT`，其余沿用枚举名大写。
  String get code => switch (this) {
    FeedbackType.songReport => 'SONG_REPORT',
    _ => name.toUpperCase(),
  };
}

enum FeedbackStatus { pending, processing, resolved, closed }

class UserFeedback {
  const UserFeedback({
    required this.id,
    required this.userId,
    required this.appCode,
    required this.type,
    required this.content,
    this.contact,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int userId;
  final String appCode;
  final FeedbackType type;
  final String content;
  final String? contact;
  final FeedbackStatus status;
  final String? createdAt;
  final String? updatedAt;

  factory UserFeedback.fromJson(Map<String, dynamic> json) {
    return UserFeedback(
      id: json['id'] as int? ?? 0,
      userId: json['userId'] as int? ?? 0,
      appCode: json['appCode'] as String? ?? '',
      type: _parseFeedbackType(json['type'] as String? ?? ''),
      content: json['content'] as String? ?? '',
      contact: json['contact'] as String?,
      status: _parseFeedbackStatus(json['status'] as String? ?? ''),
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  static FeedbackType _parseFeedbackType(String value) {
    switch (value) {
      case 'SUGGESTION':
        return FeedbackType.suggestion;
      case 'BUG':
        return FeedbackType.bug;
      case 'COMPLAINT':
        return FeedbackType.complaint;
      case 'SONG_REPORT':
        return FeedbackType.songReport;
      default:
        return FeedbackType.other;
    }
  }

  static FeedbackStatus _parseFeedbackStatus(String value) {
    switch (value) {
      case 'PENDING':
        return FeedbackStatus.pending;
      case 'PROCESSING':
        return FeedbackStatus.processing;
      case 'RESOLVED':
        return FeedbackStatus.resolved;
      case 'CLOSED':
        return FeedbackStatus.closed;
      default:
        return FeedbackStatus.pending;
    }
  }

  String get typeText {
    switch (type) {
      case FeedbackType.suggestion:
        return '功能建议';
      case FeedbackType.bug:
        return '问题反馈';
      case FeedbackType.complaint:
        return '投诉';
      case FeedbackType.other:
        return '其他';
      case FeedbackType.songReport:
        return '举报';
    }
  }

  String get statusText {
    switch (status) {
      case FeedbackStatus.pending:
        return '待处理';
      case FeedbackStatus.processing:
        return '处理中';
      case FeedbackStatus.resolved:
        return '已解决';
      case FeedbackStatus.closed:
        return '已关闭';
    }
  }
}

Map<String, dynamic> asMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return <String, dynamic>{};
}

List<dynamic> asList(Object? value) {
  return value is List ? value : const <dynamic>[];
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value
        .map((item) => '$item'.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  final text = '${value ?? ''}'.trim();
  return text.isEmpty ? <String>[] : <String>[text];
}

/// 后台首页真实聚合数据。
class AdminDashboardOverview {
  const AdminDashboardOverview({
    required this.summary,
    required this.userTrend,
    required this.orderTrend,
    required this.alerts,
    required this.range,
    required this.comparisons,
    required this.appStatus,
    this.updatedAt,
  });

  final AdminDashboardSummary summary;
  final List<AdminDashboardTrend> userTrend;
  final List<AdminDashboardTrend> orderTrend;
  final List<AdminDashboardAlert> alerts;
  final AdminDashboardRange range;
  final DateTime? updatedAt;
  final Map<String, AdminDashboardComparison> comparisons;
  final AdminDashboardAppStatus appStatus;

  factory AdminDashboardOverview.fromJson(Map<String, dynamic> json) {
    return AdminDashboardOverview(
      summary: AdminDashboardSummary.fromJson(asMap(json['summary'])),
      userTrend: asList(
        json['userTrend'],
      ).map((item) => AdminDashboardTrend.fromJson(asMap(item))).toList(),
      orderTrend: asList(
        json['orderTrend'],
      ).map((item) => AdminDashboardTrend.fromJson(asMap(item))).toList(),
      alerts: asList(
        json['alerts'],
      ).map((item) => AdminDashboardAlert.fromJson(asMap(item))).toList(),
      range: AdminDashboardRange.fromJson(asMap(json['range'])),
      updatedAt: _adminDate(json['updatedAt']),
      comparisons: asMap(json['comparisons']).map(
        (key, value) =>
            MapEntry(key, AdminDashboardComparison.fromJson(asMap(value))),
      ),
      appStatus: AdminDashboardAppStatus.fromJson(asMap(json['appStatus'])),
    );
  }
}

class AdminDashboardRange {
  const AdminDashboardRange({required this.from, required this.to});

  final String from;
  final String to;

  factory AdminDashboardRange.fromJson(Map<String, dynamic> json) {
    return AdminDashboardRange(
      from: '${json['from'] ?? ''}',
      to: '${json['to'] ?? ''}',
    );
  }
}

class AdminDashboardComparison {
  const AdminDashboardComparison({
    required this.deltaRate,
    required this.comparisonLabel,
  });

  final double deltaRate;
  final String comparisonLabel;

  factory AdminDashboardComparison.fromJson(Map<String, dynamic> json) {
    return AdminDashboardComparison(
      deltaRate: (json['deltaRate'] as num?)?.toDouble() ?? 0,
      comparisonLabel: '${json['comparisonLabel'] ?? '较昨日'}',
    );
  }
}

class AdminDashboardAppStatus {
  const AdminDashboardAppStatus({
    required this.appCode,
    required this.displayName,
    required this.latestVersion,
    required this.versionPolicyEnabled,
    required this.apiStatus,
  });

  final String appCode;
  final String displayName;
  final String latestVersion;
  final bool versionPolicyEnabled;
  final String apiStatus;

  factory AdminDashboardAppStatus.fromJson(Map<String, dynamic> json) {
    return AdminDashboardAppStatus(
      appCode: '${json['appCode'] ?? ''}',
      displayName: '${json['displayName'] ?? ''}',
      latestVersion: '${json['latestVersion'] ?? ''}',
      versionPolicyEnabled: json['versionPolicyEnabled'] == true,
      apiStatus: '${json['apiStatus'] ?? ''}',
    );
  }
}

class AdminDashboardSummary {
  const AdminDashboardSummary({
    required this.totalUsers,
    required this.newUsersToday,
    required this.loginUsersToday,
    required this.ordersToday,
    required this.revenueTodayCents,
    required this.smsSentToday,
    required this.smsLoginSuccessRate,
  });

  final int totalUsers;
  final int newUsersToday;
  final int loginUsersToday;
  final int ordersToday;
  final int revenueTodayCents;
  final int smsSentToday;
  final double smsLoginSuccessRate;

  factory AdminDashboardSummary.fromJson(Map<String, dynamic> json) {
    return AdminDashboardSummary(
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      newUsersToday: (json['newUsersToday'] as num?)?.toInt() ?? 0,
      loginUsersToday: (json['loginUsersToday'] as num?)?.toInt() ?? 0,
      ordersToday: (json['ordersToday'] as num?)?.toInt() ?? 0,
      revenueTodayCents: (json['revenueTodayCents'] as num?)?.toInt() ?? 0,
      smsSentToday: (json['smsSentToday'] as num?)?.toInt() ?? 0,
      smsLoginSuccessRate:
          (json['smsLoginSuccessRate'] as num?)?.toDouble() ?? 0,
    );
  }
}

class AdminDashboardTrend {
  const AdminDashboardTrend({
    required this.date,
    required this.label,
    required this.value,
  });

  final String date;
  final String label;
  final int value;

  factory AdminDashboardTrend.fromJson(Map<String, dynamic> json) {
    return AdminDashboardTrend(
      date: '${json['date'] ?? ''}',
      label: '${json['label'] ?? ''}',
      value: (json['value'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminDashboardAlert {
  const AdminDashboardAlert({
    required this.severity,
    required this.message,
    required this.type,
    this.targetId,
    this.happenedAt,
  });

  final String severity;
  final String message;
  final String type;
  final String? targetId;
  final DateTime? happenedAt;

  factory AdminDashboardAlert.fromJson(Map<String, dynamic> json) {
    return AdminDashboardAlert(
      severity: '${json['severity'] ?? ''}',
      message: '${json['message'] ?? ''}',
      type: '${json['type'] ?? ''}',
      targetId: json['targetId']?.toString(),
      happenedAt: _adminDate(json['happenedAt']),
    );
  }
}

/// 后台会员权益列表项。
class AdminMembershipRecord {
  const AdminMembershipRecord({
    required this.userId,
    required this.phoneMasked,
    required this.nickname,
    required this.entitlementCode,
    required this.status,
    this.sourceOrderNo,
    this.startAt,
    this.endAt,
    this.updatedAt,
  });

  final String userId;
  final String phoneMasked;
  final String nickname;
  final String entitlementCode;
  final String status;
  final String? sourceOrderNo;
  final DateTime? startAt;
  final DateTime? endAt;
  final DateTime? updatedAt;

  factory AdminMembershipRecord.fromJson(Map<String, dynamic> json) {
    return AdminMembershipRecord(
      userId: '${json['userId'] ?? ''}',
      phoneMasked: '${json['phoneMasked'] ?? ''}',
      nickname: '${json['nickname'] ?? ''}',
      entitlementCode: '${json['entitlementCode'] ?? 'VIP'}',
      status: '${json['status'] ?? 'NONE'}',
      sourceOrderNo: json['sourceOrderNo']?.toString(),
      startAt: _adminDate(json['startAt']),
      endAt: _adminDate(json['endAt']),
      updatedAt: _adminDate(json['updatedAt']),
    );
  }
}

/// 后台积分账户响应。
class AdminPointAccountRecord {
  const AdminPointAccountRecord({
    required this.userId,
    required this.phoneMasked,
    required this.status,
    required this.availablePoints,
    required this.frozenPoints,
    required this.permanentAvailablePoints,
    required this.memberAvailablePoints,
    this.updatedAt,
  });

  final String userId;
  final String phoneMasked;
  final String status;
  final int availablePoints;
  final int frozenPoints;
  final int permanentAvailablePoints;
  final int memberAvailablePoints;
  final DateTime? updatedAt;

  factory AdminPointAccountRecord.fromJson(Map<String, dynamic> json) {
    return AdminPointAccountRecord(
      userId: '${json['userId'] ?? ''}',
      phoneMasked: '${json['phoneMasked'] ?? ''}',
      status: '${json['status'] ?? 'ACTIVE'}',
      availablePoints: (json['availablePoints'] as num?)?.toInt() ?? 0,
      frozenPoints: (json['frozenPoints'] as num?)?.toInt() ?? 0,
      permanentAvailablePoints:
          (json['permanentAvailablePoints'] as num?)?.toInt() ?? 0,
      memberAvailablePoints:
          (json['memberAvailablePoints'] as num?)?.toInt() ?? 0,
      updatedAt: _adminDate(json['updatedAt']),
    );
  }
}

/// 后台支付订单列表与详情项。
class AdminPaymentOrderRecord {
  const AdminPaymentOrderRecord({
    required this.orderNo,
    required this.userId,
    required this.userPhoneMasked,
    required this.userStatus,
    required this.productId,
    required this.productCode,
    required this.productType,
    required this.productName,
    required this.amountCents,
    this.storePrice,
    required this.currency,
    required this.channel,
    required this.status,
    required this.providerOrderNo,
    required this.hiddenFromUser,
    this.cardType,
    this.paidAt,
    this.expiresAt,
    this.hiddenFromUserAt,
    this.createdAt,
    this.updatedAt,
  });

  final String orderNo;
  final String userId;
  final String userPhoneMasked;
  final String userStatus;
  final String productId;
  final String productCode;
  final String productType;
  final int? cardType;
  final String productName;
  final int amountCents;
  final OrderStorePrice? storePrice;
  final String currency;
  final String channel;
  final String status;
  final String providerOrderNo;
  final DateTime? paidAt;
  final DateTime? expiresAt;
  final bool hiddenFromUser;
  final DateTime? hiddenFromUserAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AdminPaymentOrderRecord.fromJson(Map<String, dynamic> json) {
    return AdminPaymentOrderRecord(
      orderNo: '${json['orderNo'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      userPhoneMasked: '${json['userPhoneMasked'] ?? ''}',
      userStatus: '${json['userStatus'] ?? ''}',
      productId: '${json['productId'] ?? ''}',
      productCode: '${json['productCode'] ?? ''}',
      productType: '${json['productType'] ?? ''}',
      cardType: (json['cardType'] as num?)?.toInt(),
      productName: '${json['productName'] ?? ''}',
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      storePrice: OrderStorePrice.parse(json['storePrice']),
      currency: '${json['currency'] ?? ''}',
      channel: '${json['channel'] ?? ''}',
      status: '${json['status'] ?? ''}',
      providerOrderNo: '${json['providerOrderNo'] ?? ''}',
      paidAt: _adminDate(json['paidAt']),
      expiresAt: _adminDate(json['expiresAt']),
      hiddenFromUser: json['hiddenFromUser'] == true,
      hiddenFromUserAt: _adminDate(json['hiddenFromUserAt']),
      createdAt: _adminDate(json['createdAt']),
      updatedAt: _adminDate(json['updatedAt']),
    );
  }
}

/// 后台商品模型。
class AdminProductRecord {
  const AdminProductRecord({
    required this.id,
    required this.appCode,
    required this.productCode,
    required this.productName,
    required this.productType,
    required this.purchaseType,
    required this.requiresActiveSubscription,
    required this.amountCents,
    required this.priority,
    required this.vipDays,
    required this.pointsAmount,
    required this.pointsCycleDays,
    required this.status,
    required this.source,
    required this.persisted,
    required this.editable,
    required this.immutableFields,
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String appCode;
  final String productCode;
  final String productName;
  final String productType;
  final String purchaseType;
  final bool requiresActiveSubscription;
  final int amountCents;
  final int priority;
  final int vipDays;
  final int pointsAmount;
  final int? pointsCycleDays;
  final int status;
  final String source;
  final bool persisted;
  final bool editable;
  final List<String> immutableFields;
  final DateTime? publishedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get enabled => status == 1;

  factory AdminProductRecord.fromJson(Map<String, dynamic> json) {
    return AdminProductRecord(
      id: '${json['id'] ?? ''}',
      appCode: '${json['appCode'] ?? ''}',
      productCode: '${json['productCode'] ?? ''}',
      productName: '${json['productName'] ?? ''}',
      productType: '${json['productType'] ?? ''}',
      purchaseType: '${json['purchaseType'] ?? ''}',
      requiresActiveSubscription: json['requiresActiveSubscription'] == true,
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      vipDays: (json['vipDays'] as num?)?.toInt() ?? 0,
      pointsAmount: (json['pointsAmount'] as num?)?.toInt() ?? 0,
      pointsCycleDays: (json['pointsCycleDays'] as num?)?.toInt(),
      status: (json['status'] as num?)?.toInt() ?? 0,
      source: '${json['source'] ?? ''}',
      persisted: json['persisted'] == true,
      editable: json['editable'] != false,
      immutableFields: _stringList(json['immutableFields']),
      publishedAt: _adminDate(json['publishedAt']),
      createdAt: _adminDate(json['createdAt']),
      updatedAt: _adminDate(json['updatedAt']),
    );
  }

  Map<String, Object?> toPayload() => {
    'productCode': productCode,
    'productName': productName,
    'productType': productType,
    'purchaseType': purchaseType,
    'requiresActiveSubscription': requiresActiveSubscription,
    'amountCents': amountCents,
    'priority': priority,
    'vipDays': vipDays,
    'pointsAmount': pointsAmount,
    'pointsCycleDays': pointsCycleDays,
    'status': status,
  };
}

/// 后台资源台账模型。
class AdminResourceRecord {
  const AdminResourceRecord({
    required this.resourceId,
    required this.appCode,
    required this.resourceType,
    required this.sourceType,
    required this.storageMode,
    required this.status,
    required this.originalFilename,
    required this.contentType,
    required this.sizeBytes,
    required this.localObjectKey,
    required this.localPath,
    required this.localPublicUrl,
    required this.ossProvider,
    required this.ossBucket,
    required this.ossRegion,
    required this.ossObjectKey,
    required this.ossPublicUrl,
    required this.failureReason,
    required this.retryCount,
    required this.overdueReason,
    required this.businessReferences,
    this.ossType,
    this.localRetainUntilAt,
    this.localDeletedAt,
    this.ossRetainUntilAt,
    this.ossDeletedAt,
    this.lastCheckedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String resourceId;
  final String appCode;
  final String resourceType;
  final String sourceType;
  final String storageMode;
  final String status;
  final String originalFilename;
  final String contentType;
  final int sizeBytes;
  final String localObjectKey;
  final String localPath;
  final String localPublicUrl;
  final DateTime? localRetainUntilAt;
  final DateTime? localDeletedAt;
  final String ossProvider;
  final int? ossType;
  final String ossBucket;
  final String ossRegion;
  final String ossObjectKey;
  final String ossPublicUrl;
  final DateTime? ossRetainUntilAt;
  final DateTime? ossDeletedAt;
  final String failureReason;
  final int retryCount;
  final String overdueReason;
  final DateTime? lastCheckedAt;
  final List<Map<String, dynamic>> businessReferences;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get canRetry => status.toUpperCase() == 'OSS_UPLOAD_FAILED';
  bool get canDelete => status.toUpperCase() != 'DELETED';

  factory AdminResourceRecord.fromJson(Map<String, dynamic> json) {
    return AdminResourceRecord(
      resourceId: '${json['resourceId'] ?? ''}',
      appCode: '${json['appCode'] ?? ''}',
      resourceType: '${json['resourceType'] ?? ''}',
      sourceType: '${json['sourceType'] ?? ''}',
      storageMode: '${json['storageMode'] ?? ''}',
      status: '${json['status'] ?? ''}',
      originalFilename: '${json['originalFilename'] ?? ''}',
      contentType: '${json['contentType'] ?? ''}',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      localObjectKey: '${json['localObjectKey'] ?? ''}',
      localPath: '${json['localPath'] ?? ''}',
      localPublicUrl: '${json['localPublicUrl'] ?? ''}',
      localRetainUntilAt: _adminDate(json['localRetainUntilAt']),
      localDeletedAt: _adminDate(json['localDeletedAt']),
      ossProvider: '${json['ossProvider'] ?? ''}',
      ossType: (json['ossType'] as num?)?.toInt(),
      ossBucket: '${json['ossBucket'] ?? ''}',
      ossRegion: '${json['ossRegion'] ?? ''}',
      ossObjectKey: '${json['ossObjectKey'] ?? ''}',
      ossPublicUrl: '${json['ossPublicUrl'] ?? ''}',
      ossRetainUntilAt: _adminDate(json['ossRetainUntilAt']),
      ossDeletedAt: _adminDate(json['ossDeletedAt']),
      failureReason: '${json['failureReason'] ?? ''}',
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
      overdueReason: '${json['overdueReason'] ?? ''}',
      lastCheckedAt: _adminDate(json['lastCheckedAt']),
      businessReferences: asList(
        json['businessReferences'],
      ).map((item) => asMap(item)).toList(),
      createdAt: _adminDate(json['createdAt']),
      updatedAt: _adminDate(json['updatedAt']),
    );
  }
}

/// 保存的全用户开关和受沙盒总开关约束的实际放行状态。
class AdminReviewSandboxAccess {
  const AdminReviewSandboxAccess({
    required this.supported,
    required this.enabled,
    required this.sandboxPayAllowed,
  });

  final bool supported;
  final bool enabled;
  final bool sandboxPayAllowed;

  factory AdminReviewSandboxAccess.fromJson(Map<String, dynamic> json) =>
      AdminReviewSandboxAccess(
        supported: json['supported'] == true,
        enabled: json['enabled'] == true,
        sandboxPayAllowed: json['sandboxPayAllowed'] == true,
      );
}

class AdminReviewAccount {
  const AdminReviewAccount({
    required this.enabled,
    required this.appCode,
    required this.phone,
    required this.created,
    required this.frozen,
    required this.appleIapEnabled,
    required this.reviewSandboxSupported,
    required this.reviewSandboxEnabled,
    required this.sandboxPayAllowed,
    this.userId,
    this.status,
  });

  final bool enabled;
  final String appCode;
  final String phone;
  final bool created;
  final String? userId;
  final String? status;
  final bool frozen;
  final bool appleIapEnabled;
  final bool reviewSandboxSupported;
  final bool reviewSandboxEnabled;
  final bool sandboxPayAllowed;

  factory AdminReviewAccount.fromJson(Map<String, dynamic> json) {
    return AdminReviewAccount(
      enabled: json['enabled'] == true,
      appCode: '${json['appCode'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      created: json['created'] == true,
      userId: json['userId']?.toString(),
      status: json['status']?.toString(),
      frozen: json['frozen'] == true,
      appleIapEnabled: json['appleIapEnabled'] == true,
      reviewSandboxSupported: json['reviewSandboxSupported'] == true,
      reviewSandboxEnabled: json['reviewSandboxEnabled'] == true,
      sandboxPayAllowed: json['sandboxPayAllowed'] == true,
    );
  }
}

class AdminRoleRecord {
  const AdminRoleRecord({
    required this.id,
    required this.roleCode,
    required this.roleName,
    required this.superAdmin,
    required this.enabled,
    required this.permissions,
  });

  final String id;
  final String roleCode;
  final String roleName;
  final bool superAdmin;
  final bool enabled;
  final List<String> permissions;

  factory AdminRoleRecord.fromJson(Map<String, dynamic> json) {
    return AdminRoleRecord(
      id: '${json['id'] ?? ''}',
      roleCode: '${json['roleCode'] ?? ''}',
      roleName: '${json['roleName'] ?? ''}',
      superAdmin: json['superAdmin'] == true,
      enabled: json['enabled'] == true,
      permissions: _stringList(json['permissions']),
    );
  }
}

class AdminAuditLogRecord {
  const AdminAuditLogRecord({
    required this.id,
    required this.appCode,
    required this.adminUsername,
    required this.module,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.beforeJson,
    required this.afterJson,
    required this.traceId,
    this.createdAt,
  });

  final String id;
  final String appCode;
  final String adminUsername;
  final String module;
  final String action;
  final String targetType;
  final String targetId;
  final String reason;
  final String beforeJson;
  final String afterJson;
  final String traceId;
  final DateTime? createdAt;

  factory AdminAuditLogRecord.fromJson(Map<String, dynamic> json) {
    return AdminAuditLogRecord(
      id: '${json['id'] ?? ''}',
      appCode: '${json['appCode'] ?? ''}',
      adminUsername: '${json['adminUsername'] ?? ''}',
      module: '${json['module'] ?? ''}',
      action: '${json['action'] ?? ''}',
      targetType: '${json['targetType'] ?? ''}',
      targetId: '${json['targetId'] ?? ''}',
      reason: '${json['reason'] ?? ''}',
      beforeJson: '${json['beforeJson'] ?? ''}',
      afterJson: '${json['afterJson'] ?? ''}',
      traceId: '${json['traceId'] ?? ''}',
      createdAt: _adminDate(json['createdAt']),
    );
  }
}

class OfferHunterDashboard {
  const OfferHunterDashboard({
    required this.activeVersion,
    required this.categories,
    required this.modules,
    required this.points,
    required this.publishedPoints,
    required this.questions,
    required this.publishedQuestions,
    this.lastSeedAt,
  });

  final String activeVersion;
  final int categories;
  final int modules;
  final int points;
  final int publishedPoints;
  final int questions;
  final int publishedQuestions;
  final DateTime? lastSeedAt;

  factory OfferHunterDashboard.fromJson(Map<String, dynamic> json) {
    return OfferHunterDashboard(
      activeVersion: '${json['activeVersion'] ?? ''}',
      categories: (json['categories'] as num?)?.toInt() ?? 0,
      modules: (json['modules'] as num?)?.toInt() ?? 0,
      points: (json['points'] as num?)?.toInt() ?? 0,
      publishedPoints: (json['publishedPoints'] as num?)?.toInt() ?? 0,
      questions: (json['questions'] as num?)?.toInt() ?? 0,
      publishedQuestions: (json['publishedQuestions'] as num?)?.toInt() ?? 0,
      lastSeedAt: _adminDate(json['lastSeedAt']),
    );
  }
}

class OfferHunterCategory {
  const OfferHunterCategory({
    required this.categoryId,
    required this.code,
    required this.title,
    required this.description,
    required this.sortOrder,
  });

  final String categoryId;
  final String code;
  final String title;
  final String description;
  final int sortOrder;

  factory OfferHunterCategory.fromJson(Map<String, dynamic> json) {
    return OfferHunterCategory(
      categoryId: '${json['categoryId'] ?? ''}',
      code: '${json['code'] ?? ''}',
      title: '${json['title'] ?? ''}',
      description: '${json['description'] ?? ''}',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class OfferHunterPoint {
  const OfferHunterPoint({
    required this.pointId,
    required this.categoryId,
    required this.moduleId,
    required this.title,
    required this.summary,
    required this.tags,
    required this.difficulty,
    required this.estimatedMinutes,
    required this.published,
    required this.questionCount,
    required this.sortOrder,
    required this.blocks,
  });

  final String pointId;
  final String categoryId;
  final String moduleId;
  final String title;
  final String summary;
  final List<String> tags;
  final String difficulty;
  final int estimatedMinutes;
  final bool published;
  final int questionCount;
  final int sortOrder;
  final List<Map<String, dynamic>> blocks;

  String get detail =>
      blocks.map((item) => '${item['content'] ?? ''}').join('\n');

  factory OfferHunterPoint.fromJson(Map<String, dynamic> json) {
    return OfferHunterPoint(
      pointId: '${json['pointId'] ?? ''}',
      categoryId: '${json['categoryId'] ?? ''}',
      moduleId: '${json['moduleId'] ?? ''}',
      title: '${json['title'] ?? ''}',
      summary: '${json['summary'] ?? ''}',
      tags: _stringList(json['tags']),
      difficulty: '${json['difficulty'] ?? ''}',
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 0,
      published: json['published'] == true,
      questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      blocks: asList(json['blocks']).map((item) => asMap(item)).toList(),
    );
  }
}

class OfferHunterQuestion {
  const OfferHunterQuestion({
    required this.questionId,
    required this.categoryId,
    required this.pointId,
    required this.title,
    required this.prompt,
    required this.answer,
    required this.tags,
    required this.difficulty,
    required this.frequency,
    required this.published,
    required this.sortOrder,
  });

  final String questionId;
  final String categoryId;
  final String pointId;
  final String title;
  final String prompt;
  final String answer;
  final List<String> tags;
  final String difficulty;
  final String frequency;
  final bool published;
  final int sortOrder;

  factory OfferHunterQuestion.fromJson(Map<String, dynamic> json) {
    return OfferHunterQuestion(
      questionId: '${json['questionId'] ?? ''}',
      categoryId: '${json['categoryId'] ?? ''}',
      pointId: '${json['pointId'] ?? ''}',
      title: '${json['title'] ?? ''}',
      prompt: '${json['prompt'] ?? ''}',
      answer: '${json['answer'] ?? ''}',
      tags: _stringList(json['tags']),
      difficulty: '${json['difficulty'] ?? ''}',
      frequency: '${json['frequency'] ?? ''}',
      published: json['published'] == true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

DateTime? _adminDate(Object? value) {
  final text = value?.toString();
  return text == null || text.isEmpty ? null : DateTime.tryParse(text);
}
