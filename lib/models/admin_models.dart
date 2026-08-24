import 'dart:convert';

enum AdminSection {
  dashboard,
  users,
  members,
  points,
  modelProviders,
  aiModels,
  pointBilling,

  /// 后台任务中心配置页，管理签到奖励和邀请任务展示规则。
  taskCenter,
  orders,
  redeemCodes,
  invite,
  works,
  songConfig,
  hotCases,

  /// 钢琴视奏曲库和谱面管理。
  solfeggioCatalog,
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
      role: json['role']?.toString() ?? '超级管理员',
    );
  }

  static const demo = AdminInfo(
    id: '1',
    username: '管理员',
    status: 'ACTIVE',
    forcePasswordChange: false,
    role: '超级管理员',
  );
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
    required this.points,
    required this.membership,
    required this.stats,
    required this.recentOrders,
    this.inviteRelation,
  });

  final BackendAccount account;
  final BackendPoints points;
  final BackendMembership membership;
  final BackendStats stats;
  final List<BackendOrder> recentOrders;
  final BackendInviteRelationInfo? inviteRelation;

  factory BackendUserDetail.fromJson(Map<String, dynamic> json) {
    final inviteRelationJson = json['inviteRelation'];
    return BackendUserDetail(
      account: BackendAccount.fromJson(asMap(json['account'])),
      points: BackendPoints.fromJson(asMap(json['points'])),
      membership: BackendMembership.fromJson(asMap(json['membership'])),
      stats: BackendStats.fromJson(asMap(json['stats'])),
      recentOrders: asList(
        json['recentOrders'],
      ).map((item) => BackendOrder.fromJson(asMap(item))).toList(),
      inviteRelation: inviteRelationJson == null
          ? null
          : BackendInviteRelationInfo.fromJson(asMap(inviteRelationJson)),
    );
  }
}

class BackendAccount {
  const BackendAccount({
    required this.id,
    this.phone,
    this.nickname,
    this.avatar,
    this.status,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? phone;
  final String? nickname;
  final String? avatar;
  final String? status;
  final String? createdAt;
  final String? updatedAt;

  factory BackendAccount.fromJson(Map<String, dynamic> json) {
    return BackendAccount(
      id: '${json['id'] ?? ''}',
      phone: json['phone']?.toString(),
      nickname: json['nickname']?.toString(),
      avatar: json['avatar']?.toString(),
      status: json['status']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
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

class BackendWorkOverview {
  const BackendWorkOverview({
    required this.todayNewWorks,
    required this.todayCreatorCount,
    required this.pendingReviewWorks,
    required this.abnormalWorks,
  });

  final int todayNewWorks;
  final int todayCreatorCount;
  final int pendingReviewWorks;
  final int abnormalWorks;

  factory BackendWorkOverview.fromJson(Map<String, dynamic> json) {
    return BackendWorkOverview(
      todayNewWorks: (json['todayNewWorks'] as num?)?.toInt() ?? 0,
      todayCreatorCount: (json['todayCreatorCount'] as num?)?.toInt() ?? 0,
      pendingReviewWorks: (json['pendingReviewWorks'] as num?)?.toInt() ?? 0,
      abnormalWorks: (json['abnormalWorks'] as num?)?.toInt() ?? 0,
    );
  }
}

class BackendWorkUserInfo {
  const BackendWorkUserInfo({
    required this.userId,
    this.phone,
    this.nickname,
    this.avatar,
    this.memberStatus,
    this.registeredAt,
    this.lastLoginAt,
    this.accountStatus,
  });

  final String userId;
  final String? phone;
  final String? nickname;
  final String? avatar;
  final String? memberStatus;
  final String? registeredAt;
  final String? lastLoginAt;
  final String? accountStatus;

  factory BackendWorkUserInfo.fromJson(Map<String, dynamic> json) {
    return BackendWorkUserInfo(
      userId: '${json['userId'] ?? ''}',
      phone: json['phone']?.toString(),
      nickname: json['nickname']?.toString(),
      avatar: json['avatar']?.toString(),
      memberStatus: json['memberStatus']?.toString(),
      registeredAt: json['registeredAt']?.toString(),
      lastLoginAt: json['lastLoginAt']?.toString(),
      accountStatus: json['accountStatus']?.toString(),
    );
  }
}

class BackendWorkListItem {
  const BackendWorkListItem({
    required this.id,
    required this.title,
    required this.workType,
    required this.status,
    required this.statusLabel,
    required this.visible,
    required this.memberWork,
    this.coverUrl,
    this.user,
    this.phone,
    this.memberStatus,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? coverUrl;
  final String title;
  final String workType;
  final BackendWorkUserInfo? user;
  final String? phone;
  final String? memberStatus;
  final bool memberWork;
  final String status;
  final String statusLabel;
  final bool visible;
  final String? createdAt;
  final String? updatedAt;

  factory BackendWorkListItem.fromJson(Map<String, dynamic> json) {
    return BackendWorkListItem(
      id: '${json['id'] ?? ''}',
      coverUrl: json['coverUrl']?.toString(),
      title: '${json['title'] ?? ''}',
      workType: '${json['workType'] ?? 'VIDEO'}',
      user: json['user'] == null
          ? null
          : BackendWorkUserInfo.fromJson(asMap(json['user'])),
      phone: json['phone']?.toString(),
      memberStatus: json['memberStatus']?.toString(),
      memberWork: json['memberWork'] == true,
      status: '${json['status'] ?? ''}',
      statusLabel: '${json['statusLabel'] ?? json['status'] ?? ''}',
      visible: json['visible'] == true,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class BackendWorkContentPreview {
  const BackendWorkContentPreview({
    required this.workType,
    this.summary,
    this.coverUrl,
    this.providerMediaId,
    this.fileName,
    this.mediaUrl,
    this.prompt,
    this.lyrics,
    this.styleTags = const [],
    this.durationMs,
    this.failureReason,
  });

  final String workType;
  final String? summary;
  final String? coverUrl;
  final String? providerMediaId;
  final String? fileName;
  final String? mediaUrl;
  final String? prompt;
  final String? lyrics;
  final List<String> styleTags;
  final int? durationMs;
  final String? failureReason;

  factory BackendWorkContentPreview.fromJson(Map<String, dynamic> json) {
    return BackendWorkContentPreview(
      workType: '${json['workType'] ?? 'VIDEO'}',
      summary: json['summary']?.toString(),
      coverUrl: json['coverUrl']?.toString(),
      providerMediaId: json['providerMediaId']?.toString(),
      fileName: json['fileName']?.toString(),
      mediaUrl: json['mediaUrl']?.toString(),
      prompt: json['prompt']?.toString(),
      lyrics: json['lyrics']?.toString(),
      styleTags: asList(json['styleTags']).map((item) => '$item').toList(),
      durationMs: (json['durationMs'] as num?)?.toInt(),
      failureReason: json['failureReason']?.toString(),
    );
  }
}

class BackendWorkDebugInfo {
  const BackendWorkDebugInfo({
    this.appCode,
    this.provider,
    this.providerMediaId,
    this.generationTaskId,
    this.expiredAt,
    this.adminUpdatedAt,
  });

  final String? appCode;
  final String? provider;
  final String? providerMediaId;
  final String? generationTaskId;
  final String? expiredAt;
  final String? adminUpdatedAt;

  factory BackendWorkDebugInfo.fromJson(Map<String, dynamic> json) {
    return BackendWorkDebugInfo(
      appCode: json['appCode']?.toString(),
      provider: json['provider']?.toString(),
      providerMediaId: json['providerMediaId']?.toString(),
      generationTaskId: json['generationTaskId']?.toString(),
      expiredAt: json['expiredAt']?.toString(),
      adminUpdatedAt: json['adminUpdatedAt']?.toString(),
    );
  }
}

class BackendWorkOperationLogItem {
  const BackendWorkOperationLogItem({
    required this.id,
    required this.operation,
    this.beforeStatus,
    this.afterStatus,
    this.reason,
    this.operator,
    this.createdAt,
  });

  final String id;
  final String operation;
  final String? beforeStatus;
  final String? afterStatus;
  final String? reason;
  final String? operator;
  final String? createdAt;

  factory BackendWorkOperationLogItem.fromJson(Map<String, dynamic> json) {
    return BackendWorkOperationLogItem(
      id: '${json['id'] ?? ''}',
      operation: '${json['operation'] ?? ''}',
      beforeStatus: json['beforeStatus']?.toString(),
      afterStatus: json['afterStatus']?.toString(),
      reason: json['reason']?.toString(),
      operator: json['operator']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class BackendWorkDetail {
  const BackendWorkDetail({
    required this.work,
    required this.user,
    required this.content,
    required this.debug,
    required this.operationLogs,
  });

  final BackendWorkListItem work;
  final BackendWorkUserInfo user;
  final BackendWorkContentPreview content;
  final BackendWorkDebugInfo debug;
  final List<BackendWorkOperationLogItem> operationLogs;

  factory BackendWorkDetail.fromJson(Map<String, dynamic> json) {
    return BackendWorkDetail(
      work: BackendWorkListItem.fromJson(asMap(json['work'])),
      user: BackendWorkUserInfo.fromJson(asMap(json['user'])),
      content: BackendWorkContentPreview.fromJson(asMap(json['content'])),
      debug: BackendWorkDebugInfo.fromJson(asMap(json['debug'])),
      operationLogs: asList(json['operationLogs'])
          .map((item) => BackendWorkOperationLogItem.fromJson(asMap(item)))
          .toList(),
    );
  }
}

class BackendWorkUserStats {
  const BackendWorkUserStats({
    required this.totalWorks,
    required this.normalWorks,
    required this.hiddenWorks,
    required this.deletedWorks,
    this.latestCreatedAt,
  });

  final int totalWorks;
  final int normalWorks;
  final int hiddenWorks;
  final int deletedWorks;
  final String? latestCreatedAt;

  factory BackendWorkUserStats.fromJson(Map<String, dynamic> json) {
    return BackendWorkUserStats(
      totalWorks: (json['totalWorks'] as num?)?.toInt() ?? 0,
      normalWorks: (json['normalWorks'] as num?)?.toInt() ?? 0,
      hiddenWorks: (json['hiddenWorks'] as num?)?.toInt() ?? 0,
      deletedWorks: (json['deletedWorks'] as num?)?.toInt() ?? 0,
      latestCreatedAt: json['latestCreatedAt']?.toString(),
    );
  }
}

class BackendWorkUserOverview {
  const BackendWorkUserOverview({required this.user, required this.stats});

  final BackendWorkUserInfo user;
  final BackendWorkUserStats stats;

  factory BackendWorkUserOverview.fromJson(Map<String, dynamic> json) {
    return BackendWorkUserOverview(
      user: BackendWorkUserInfo.fromJson(asMap(json['user'])),
      stats: BackendWorkUserStats.fromJson(asMap(json['stats'])),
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

class BackendOrder {
  const BackendOrder({
    required this.orderNo,
    required this.productType,
    required this.productCode,
    required this.amountCents,
    required this.status,
    this.channel,
    this.createdAt,
    this.paidAt,
  });

  final String orderNo;
  final String productType;
  final String productCode;
  final int amountCents;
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

class WorkOverviewStats {
  const WorkOverviewStats({
    required this.todayNewWorks,
    required this.todayCreatorCount,
    required this.pendingReviewWorks,
    required this.abnormalWorks,
  });

  final int todayNewWorks;
  final int todayCreatorCount;
  final int pendingReviewWorks;
  final int abnormalWorks;
}

class WorkUserInfo {
  WorkUserInfo({
    required this.userId,
    required this.phone,
    required this.nickname,
    required this.avatarText,
    required this.memberStatus,
    required this.registeredAt,
    required this.lastLoginAt,
    required this.accountStatus,
  });

  final String userId;
  final String phone;
  final String nickname;
  final String avatarText;
  final MemberStatus memberStatus;
  final DateTime? registeredAt;
  final DateTime? lastLoginAt;
  final UserAccountStatus accountStatus;
}

class WorkItem {
  WorkItem({
    required this.id,
    required this.coverUrl,
    required this.title,
    required this.workType,
    required this.user,
    required this.phone,
    required this.memberStatus,
    required this.memberWork,
    required this.status,
    required this.statusLabel,
    required this.visible,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  String? coverUrl;
  String title;
  String workType;
  WorkUserInfo user;
  String phone;
  MemberStatus memberStatus;
  bool memberWork;
  String status;
  String statusLabel;
  bool visible;
  DateTime? createdAt;
  DateTime? updatedAt;
}

class WorkContentPreview {
  const WorkContentPreview({
    required this.workType,
    required this.summary,
    this.coverUrl,
    this.providerMediaId,
    this.fileName,
    this.mediaUrl,
    this.prompt,
    this.lyrics,
    this.styleTags = const [],
    this.durationMs,
    this.failureReason,
  });

  final String workType;
  final String summary;
  final String? coverUrl;
  final String? providerMediaId;
  final String? fileName;
  final String? mediaUrl;
  final String? prompt;
  final String? lyrics;
  final List<String> styleTags;
  final int? durationMs;
  final String? failureReason;
}

class WorkDebugInfo {
  const WorkDebugInfo({
    this.appCode,
    this.provider,
    this.providerMediaId,
    this.generationTaskId,
    this.expiredAt,
    this.adminUpdatedAt,
  });

  final String? appCode;
  final String? provider;
  final String? providerMediaId;
  final String? generationTaskId;
  final DateTime? expiredAt;
  final DateTime? adminUpdatedAt;
}

class WorkOperationLog {
  const WorkOperationLog({
    required this.id,
    required this.operation,
    required this.beforeStatus,
    required this.afterStatus,
    required this.reason,
    required this.operator,
    required this.createdAt,
  });

  final String id;
  final String operation;
  final String beforeStatus;
  final String afterStatus;
  final String reason;
  final String operator;
  final DateTime? createdAt;
}

class WorkDetail {
  const WorkDetail({
    required this.work,
    required this.user,
    required this.content,
    required this.debug,
    required this.operationLogs,
  });

  final WorkItem work;
  final WorkUserInfo user;
  final WorkContentPreview content;
  final WorkDebugInfo debug;
  final List<WorkOperationLog> operationLogs;
}

class WorkUserStats {
  const WorkUserStats({
    required this.totalWorks,
    required this.normalWorks,
    required this.hiddenWorks,
    required this.deletedWorks,
    required this.latestCreatedAt,
  });

  final int totalWorks;
  final int normalWorks;
  final int hiddenWorks;
  final int deletedWorks;
  final DateTime? latestCreatedAt;
}

class WorkUserOverview {
  const WorkUserOverview({required this.user, required this.stats});

  final WorkUserInfo user;
  final WorkUserStats stats;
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

class AdminAccount {
  const AdminAccount({
    required this.id,
    required this.username,
    required this.name,
    required this.role,
    required this.status,
    required this.lastLoginAt,
  });

  final String id;
  final String username;
  final String name;
  final String role;
  final String status;
  final DateTime lastLoginAt;
}

class RolePermission {
  const RolePermission({
    required this.id,
    required this.name,
    required this.description,
    required this.scopes,
  });

  final String id;
  final String name;
  final String description;
  final List<String> scopes;
}

class OperationLog {
  OperationLog({
    required this.id,
    required this.operator,
    required this.module,
    required this.type,
    required this.object,
    required this.before,
    required this.after,
    required this.reason,
    required this.ip,
    required this.time,
  });

  final String id;
  final String operator;
  final String module;
  final String type;
  final String object;
  final String before;
  final String after;
  final String reason;
  final String ip;
  final DateTime time;
}

/// 后台配置项详情。
///
/// 管理端读取 app_configs 时使用，configValueJson 保留后端原始 JSON 字符串。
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
class BaiduVodVoiceRefreshSummary {
  const BaiduVodVoiceRefreshSummary({
    required this.configKey,
    required this.count,
    this.updatedAt,
  });

  final String configKey;
  final int count;
  final String? updatedAt;

  factory BaiduVodVoiceRefreshSummary.fromJson(Map<String, dynamic> json) {
    return BaiduVodVoiceRefreshSummary(
      configKey: '${json['configKey'] ?? ''}',
      count: (json['count'] as num?)?.toInt() ?? 0,
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

/// 百度 VOD 音色展示项。
///
/// 字段来自后端 preset.voices，兼容旧的 code/name/language，并新增试听、封面和推荐标记。
class BaiduVodVoiceItem {
  const BaiduVodVoiceItem({
    required this.code,
    required this.name,
    required this.language,
    required this.description,
    required this.auditionUrl,
    required this.coverUrl,
    required this.gender,
    required this.recommend,
    required this.newVoice,
    required this.sortOrder,
  });

  final String code;
  final String name;
  final String language;
  final String description;
  final String auditionUrl;
  final String coverUrl;
  final String gender;
  final bool recommend;
  final bool newVoice;
  final int sortOrder;

  factory BaiduVodVoiceItem.fromJson(Map<String, dynamic> json) {
    return BaiduVodVoiceItem(
      code: '${json['code'] ?? json['voiceId'] ?? ''}',
      name: '${json['name'] ?? ''}',
      language: '${json['language'] ?? ''}',
      description: '${json['description'] ?? ''}',
      auditionUrl: '${json['auditionUrl'] ?? json['url'] ?? ''}',
      coverUrl: '${json['coverUrl'] ?? ''}',
      gender: '${json['gender'] ?? ''}',
      recommend: json['recommend'] == true,
      newVoice: json['newVoice'] == true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class DashboardStats {
  const DashboardStats({
    required this.newUsersToday,
    required this.loginUsersToday,
    required this.ordersToday,
    required this.revenueTodayCents,
    required this.smsSentToday,
    required this.smsLoginSuccessRate,
  });

  final int newUsersToday;
  final int loginUsersToday;
  final int ordersToday;
  final int revenueTodayCents;
  final int smsSentToday;
  final double smsLoginSuccessRate;
}

class HotCaseCategory {
  const HotCaseCategory({
    required this.id,
    required this.categoryCode,
    required this.categoryName,
    required this.sortOrder,
    required this.status,
    required this.hotTab,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String categoryCode;
  final String categoryName;
  final int sortOrder;
  final String status;
  final bool hotTab;
  final String? createdAt;
  final String? updatedAt;

  bool get enabled => status.toUpperCase() == 'ACTIVE';

  factory HotCaseCategory.fromJson(Map<String, dynamic> json) {
    return HotCaseCategory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      categoryCode: '${json['categoryCode'] ?? ''}',
      categoryName: '${json['categoryName'] ?? ''}',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? 'ACTIVE'}',
      hotTab: json['hotTab'] == true,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class HotCaseOverview {
  const HotCaseOverview({
    required this.totalCases,
    required this.publishedCases,
    required this.offlineCases,
    required this.todayNewCases,
  });

  final int totalCases;
  final int publishedCases;
  final int offlineCases;
  final int todayNewCases;

  factory HotCaseOverview.fromJson(Map<String, dynamic> json) {
    return HotCaseOverview(
      totalCases: (json['totalCases'] as num?)?.toInt() ?? 0,
      publishedCases: (json['publishedCases'] as num?)?.toInt() ?? 0,
      offlineCases: (json['offlineCases'] as num?)?.toInt() ?? 0,
      todayNewCases: (json['todayNewCases'] as num?)?.toInt() ?? 0,
    );
  }

  static const empty = HotCaseOverview(
    totalCases: 0,
    publishedCases: 0,
    offlineCases: 0,
    todayNewCases: 0,
  );
}

class HotCaseItem {
  const HotCaseItem({
    required this.id,
    required this.numericId,
    required this.categoryId,
    required this.categoryCode,
    required this.categoryName,
    required this.title,
    required this.description,
    required this.displayLabel,
    required this.coverUrl,
    required this.videoUrl,
    required this.styleName,
    required this.styleApplicableText,
    required this.styleExplanationText,
    this.relatedWorkId,
    required this.relatedTemplateId,
    required this.homeRecommended,
    required this.sortOrder,
    required this.status,
    required this.statusLabel,
    this.scheduledPublishAt,
    required this.usageCount,
    required this.remark,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final int numericId;
  final int categoryId;
  final String categoryCode;
  final String categoryName;
  final String title;
  final String description;
  final String displayLabel;
  final String coverUrl;
  final String videoUrl;
  final String styleName;
  final String styleApplicableText;
  final String styleExplanationText;
  final int? relatedWorkId;
  final String relatedTemplateId;
  final bool homeRecommended;
  final int sortOrder;
  final String status;
  final String statusLabel;
  final String? scheduledPublishAt;
  final int usageCount;
  final String remark;
  final String? createdAt;
  final String? updatedAt;

  bool get published => status.toUpperCase() == 'PUBLISHED';

  factory HotCaseItem.fromJson(Map<String, dynamic> json) {
    return HotCaseItem(
      id: '${json['id'] ?? ''}',
      numericId: (json['numericId'] as num?)?.toInt() ?? 0,
      categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
      categoryCode: '${json['categoryCode'] ?? ''}',
      categoryName: '${json['categoryName'] ?? ''}',
      title: '${json['title'] ?? ''}',
      description: '${json['description'] ?? ''}',
      displayLabel: '${json['displayLabel'] ?? ''}',
      coverUrl: '${json['coverUrl'] ?? ''}',
      videoUrl: '${json['videoUrl'] ?? ''}',
      styleName: '${json['styleName'] ?? ''}',
      styleApplicableText: '${json['styleApplicableText'] ?? ''}',
      styleExplanationText: '${json['styleExplanationText'] ?? ''}',
      relatedWorkId: (json['relatedWorkId'] as num?)?.toInt(),
      relatedTemplateId: '${json['relatedTemplateId'] ?? ''}',
      homeRecommended: json['homeRecommended'] == true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? 'DRAFT'}',
      statusLabel: '${json['statusLabel'] ?? ''}',
      scheduledPublishAt: json['scheduledPublishAt']?.toString(),
      usageCount: (json['usageCount'] as num?)?.toInt() ?? 0,
      remark: '${json['remark'] ?? ''}',
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class HotCaseUploadResult {
  const HotCaseUploadResult({
    this.coverUrl = '',
    this.videoUrl = '',
    required this.fileName,
    required this.fileSize,
    required this.contentType,
  });

  final String coverUrl;
  final String videoUrl;
  final String fileName;
  final int fileSize;
  final String contentType;

  factory HotCaseUploadResult.fromJson(Map<String, dynamic> json) {
    return HotCaseUploadResult(
      coverUrl: '${json['coverUrl'] ?? ''}',
      videoUrl: '${json['videoUrl'] ?? ''}',
      fileName: '${json['fileName'] ?? ''}',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      contentType: '${json['contentType'] ?? ''}',
    );
  }
}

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

  /// 默认任务中心规则，用于 demo 模式和后端缺字段兜底。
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
      'solfeggio' => '钢琴视奏',
      'catsinger' => '喵喵写歌',
      'catcomic' => '喵漫工坊',
      'narrate' => '漫剧工坊',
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
  final int requiredLevel;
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
      'requiredLevel': requiredLevel,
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

  SolfeggioAdminArrangement copyWith({String? status}) {
    return SolfeggioAdminArrangement(
      id: id,
      songId: songId,
      arrangementKey: arrangementKey,
      title: title,
      mode: mode,
      staffType: staffType,
      keySignature: keySignature,
      timeSignature: timeSignature,
      bpm: bpm,
      phoneModeAvailable: phoneModeAvailable,
      pianoModeAvailable: pianoModeAvailable,
      status: status ?? this.status,
      sheetJson: sheetJson,
      updatedAt: updatedAt,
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

class AdminSongModelConfig {
  const AdminSongModelConfig({
    required this.id,
    required this.provider,
    required this.model,
    required this.displayName,
    required this.pricePoints,
    required this.chargeItemCode,
    required this.providerName,
    required this.providerLogoUrl,
    required this.unitType,
    required this.pricingVersion,
    required this.defaultFlag,
    required this.enabled,
    required this.sortOrder,
  });

  final String id;
  final String provider;
  final String model;
  final String displayName;
  final int pricePoints;
  final String chargeItemCode;
  final String providerName;
  final String providerLogoUrl;
  final String unitType;
  final int pricingVersion;
  final bool defaultFlag;
  final bool enabled;
  final int sortOrder;

  Map<String, Object?> toPayload() {
    return {
      'provider': provider,
      'model': model,
      'displayName': displayName,
      'pricePoints': pricePoints,
      'chargeItemCode': chargeItemCode,
      'defaultFlag': defaultFlag,
      'enabled': enabled,
      'sortOrder': sortOrder,
    };
  }

  factory AdminSongModelConfig.fromJson(Map<String, dynamic> json) {
    return AdminSongModelConfig(
      id: '${json['id'] ?? ''}',
      provider: '${json['provider'] ?? 'minimax'}',
      model: '${json['model'] ?? ''}',
      displayName: '${json['displayName'] ?? ''}',
      pricePoints: (json['pricePoints'] as num?)?.toInt() ?? 100,
      chargeItemCode: '${json['chargeItemCode'] ?? ''}',
      providerName: '${json['providerName'] ?? ''}',
      providerLogoUrl: '${json['providerLogoUrl'] ?? ''}',
      unitType: '${json['unitType'] ?? ''}',
      pricingVersion: (json['pricingVersion'] as num?)?.toInt() ?? 1,
      defaultFlag: json['defaultFlag'] == true,
      enabled: json['enabled'] != false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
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
  });

  final String id;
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

  Map<String, Object?> toPayload() => {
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

class AdminSongScenarioQuestion {
  const AdminSongScenarioQuestion({
    required this.questionCode,
    required this.questionText,
    required this.answerTags,
    required this.required,
    required this.sortOrder,
  });

  final String questionCode;
  final String questionText;
  final List<String> answerTags;
  final bool required;
  final int sortOrder;

  Map<String, Object?> toPayload() {
    return {
      'questionCode': questionCode,
      'questionText': questionText,
      'answerTags': answerTags,
      'required': required,
      'sortOrder': sortOrder,
    };
  }

  factory AdminSongScenarioQuestion.fromJson(Map<String, dynamic> json) {
    return AdminSongScenarioQuestion(
      questionCode: '${json['questionCode'] ?? ''}',
      questionText: '${json['questionText'] ?? ''}',
      answerTags: _stringList(json['answerTags']),
      required: json['required'] != false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminSongScenarioConfig {
  const AdminSongScenarioConfig({
    required this.id,
    required this.sceneCode,
    required this.name,
    required this.description,
    required this.questions,
    required this.enabled,
    required this.sortOrder,
  });

  final String id;
  final String sceneCode;
  final String name;
  final String description;
  final List<AdminSongScenarioQuestion> questions;
  final bool enabled;
  final int sortOrder;

  Map<String, Object?> toPayload() {
    return {
      'sceneCode': sceneCode,
      'name': name,
      'description': description,
      'enabled': enabled,
      'sortOrder': sortOrder,
      'questions': [for (final item in questions) item.toPayload()],
    };
  }

  factory AdminSongScenarioConfig.fromJson(Map<String, dynamic> json) {
    return AdminSongScenarioConfig(
      id: '${json['id'] ?? ''}',
      sceneCode: '${json['sceneCode'] ?? ''}',
      name: '${json['name'] ?? ''}',
      description: '${json['description'] ?? ''}',
      questions: asList(
        json['questions'],
      ).map((item) => AdminSongScenarioQuestion.fromJson(asMap(item))).toList(),
      enabled: json['enabled'] != false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminSongExampleConfig {
  const AdminSongExampleConfig({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.audioUrl,
    required this.lyrics,
    required this.styleTags,
    required this.lyricTimeline,
    required this.enabled,
    required this.hotFlag,
    required this.sortOrder,
  });

  final String id;
  final String title;
  final String coverUrl;
  final String audioUrl;
  final String lyrics;
  final List<String> styleTags;
  final List<Map<String, dynamic>> lyricTimeline;
  final bool enabled;
  final bool hotFlag;
  final int sortOrder;

  Map<String, Object?> toPayload() {
    return {
      'title': title,
      'coverUrl': coverUrl,
      'audioUrl': audioUrl,
      'lyrics': lyrics,
      'styleTags': styleTags,
      'lyricTimeline': lyricTimeline,
      'enabled': enabled,
      'hotFlag': hotFlag,
      'sortOrder': sortOrder,
    };
  }

  factory AdminSongExampleConfig.fromJson(Map<String, dynamic> json) {
    return AdminSongExampleConfig(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      coverUrl: '${json['coverUrl'] ?? ''}',
      audioUrl: '${json['audioUrl'] ?? ''}',
      lyrics: '${json['lyrics'] ?? ''}',
      styleTags: _stringList(json['styleTags']),
      lyricTimeline: asList(
        json['lyricTimeline'],
      ).map((item) => asMap(item)).toList(),
      enabled: json['enabled'] != false,
      hotFlag: json['hotFlag'] == true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 反馈类型枚举
enum FeedbackType { suggestion, bug, complaint, other }

/// 反馈状态枚举
enum FeedbackStatus { pending, processing, resolved, closed }

/// 用户反馈模型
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
