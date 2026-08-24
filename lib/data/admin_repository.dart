import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../models/admin_models.dart';

class AdminRepository extends ChangeNotifier {
  AdminRepository({
    required this.api,
    required this.operator,
    this.demoMode = false,
  }) : selectedAppCode = api.appCode;

  final ApiClient api;
  final String operator;
  final bool demoMode;
  String selectedAppCode;

  bool _seeded = false;
  bool _referenceSeeded = false;
  List<AdminAppOption> appOptions = [];
  String? appOptionsError;
  bool appOptionsLoading = false;
  bool userDataLoaded = false;
  bool userDataLoading = false;
  String? userDataError;
  Future<List<AdminUser>>? _userLoadFuture;
  List<AdminUser> users = [];
  List<MemberUser> members = [];
  List<MemberPackage> memberPackages = [];
  List<PointAccount> pointAccounts = [];
  List<PointLedger> pointLedgers = [];
  List<AdminOrder> orders = [];
  WorkOverviewStats workOverview = const WorkOverviewStats(
    todayNewWorks: 0,
    todayCreatorCount: 0,
    pendingReviewWorks: 0,
    abnormalWorks: 0,
  );
  List<WorkItem> works = [];
  String? workDataError;
  List<SmsRecord> smsRecords = [];
  String? smsDataError;
  bool smsDataLoading = false;
  List<BackendTestUserItem> testUsers = [];
  String? testUserDataError;
  bool testUserDataLoading = false;
  List<AdminAccount> adminAccounts = [];
  List<RolePermission> roles = [];
  List<OperationLog> logs = [];
  List<BaiduVodVoiceItem> baiduVodVoices = [];
  String? baiduVodVoiceUpdatedAt;
  bool baiduVodVoiceLoading = false;
  String? baiduVodVoiceError;
  InviteRulesConfig inviteRules = InviteRulesConfig.defaults;
  List<InviteWithdrawalAdminItem> inviteWithdrawals = [];
  String? inviteDataError;
  bool inviteDataLoading = false;
  List<AdminSongModelConfig> songModels = [];
  List<AdminSongScenarioConfig> songScenarios = [];
  List<AdminSongExampleConfig> songExamples = [];
  String? songConfigDataError;
  bool songConfigDataLoading = false;
  List<AiModelProvider> aiModelProviders = [];
  List<AiModelConfig> aiModels = [];
  List<PointBillingItem> billingItems = [];
  List<PointBillingBinding> billingBindings = [];
  List<PointChargeOrderSummary> chargeOrders = [];
  List<SolfeggioAdminSong> solfeggioSongs = [];
  Map<int, List<SolfeggioAdminArrangement>> solfeggioArrangements = {};
  String? solfeggioCatalogError;
  bool solfeggioCatalogLoading = false;

  /// 后台任务中心当前规则配置，供配置页读取和保存后回填。
  TaskCenterRulesConfig taskCenterRules = TaskCenterRulesConfig.defaults;

  /// 后台版本更新配置，管理不同平台和渠道的升级策略。
  VersionUpdatePolicy versionUpdatePolicy = VersionUpdatePolicy.defaults;

  /// 任务中心规则加载失败时展示给后台用户的错误信息。
  String? taskCenterDataError;

  /// 任务中心规则接口请求中的状态，用于页面禁用重复操作。
  bool taskCenterDataLoading = false;

  /// 版本更新配置加载失败时展示给后台用户的错误信息。
  String? versionUpdateDataError;

  /// 版本更新配置接口请求中的状态，用于页面禁用重复保存。
  bool versionUpdateDataLoading = false;

  List<RedeemCodeBatch> redeemCodeBatches = [];
  List<RedeemCodeRedemption> redeemCodeRedemptions = [];
  String? redeemCodeDataError;
  bool redeemCodeDataLoading = false;

  // 反馈数据
  List<UserFeedback> feedbacks = [];
  bool feedbackDataLoaded = false;
  bool feedbackDataLoading = false;
  String? feedbackDataError;

  void ensureSeeded() {
    if (_seeded) {
      return;
    }
    final now = DateTime(2026, 5, 20, 10, 15, 32);
    users = [
      AdminUser(
        id: '100001',
        phone: '13812345678',
        nickname: '张三',
        memberStatus: MemberStatus.active,
        points: 1250,
        registeredAt: DateTime(2026, 3, 15, 10, 23, 45),
        lastLoginAt: DateTime(2026, 5, 20, 9, 15, 32),
        status: UserAccountStatus.normal,
        avatarText: '张',
        memberPackage: '月度会员',
        memberStartAt: DateTime(2026, 5, 15),
        memberEndAt: DateTime(2026, 6, 15),
        orderCount: 7,
        orderAmountCents: 29800,
        loginIp: '120.79.23.45',
      ),
      AdminUser(
        id: '100002',
        phone: '13956789012',
        nickname: '李四',
        memberStatus: MemberStatus.expired,
        points: 580,
        registeredAt: DateTime(2026, 4, 20, 14, 32, 11),
        lastLoginAt: DateTime(2026, 5, 19, 18, 42, 21),
        status: UserAccountStatus.normal,
        avatarText: '李',
        memberPackage: '年度会员',
        memberStartAt: DateTime(2025, 5, 20),
        memberEndAt: DateTime(2026, 5, 20),
        orderCount: 3,
        orderAmountCents: 19900,
        loginIp: '58.87.123.98',
      ),
      AdminUser(
        id: '100003',
        phone: '18612342345',
        nickname: '王五',
        memberStatus: MemberStatus.none,
        points: 320,
        registeredAt: DateTime(2026, 5, 10, 8, 12, 33),
        lastLoginAt: DateTime(2026, 5, 20, 7, 25, 18),
        status: UserAccountStatus.normal,
        avatarText: '王',
        memberPackage: '未开通',
        memberStartAt: null,
        memberEndAt: null,
        orderCount: 1,
        orderAmountCents: 990,
        loginIp: '180.123.45.67',
      ),
      AdminUser(
        id: '100004',
        phone: '15643216789',
        nickname: '赵六',
        memberStatus: MemberStatus.paused,
        points: 0,
        registeredAt: DateTime(2026, 5, 18, 12, 4, 10),
        lastLoginAt: DateTime(2026, 5, 20, 8, 50, 18),
        status: UserAccountStatus.disabled,
        avatarText: '赵',
        memberPackage: '月度会员',
        memberStartAt: DateTime(2026, 5, 18),
        memberEndAt: DateTime(2026, 6, 18),
        orderCount: 2,
        orderAmountCents: 3890,
        loginIp: '202.101.78.90',
      ),
    ];
    members = [
      for (final user in users.where(
        (u) => u.memberStatus != MemberStatus.none,
      ))
        MemberUser(
          userId: user.id,
          phone: user.phone,
          nickname: user.nickname,
          packageName: user.memberPackage,
          status: user.memberStatus,
          openedAt: user.memberStartAt,
          expiresAt: user.memberEndAt,
          source: user.id == '100002' ? '赠送' : '购买',
        ),
    ];
    memberPackages = const [
      MemberPackage(
        name: '月度会员',
        duration: '31 天',
        priceCents: 2990,
        status: '启用',
      ),
      MemberPackage(
        name: '季度会员',
        duration: '93 天',
        priceCents: 7900,
        status: '启用',
      ),
      MemberPackage(
        name: '年度会员',
        duration: '365 天',
        priceCents: 19990,
        status: '启用',
      ),
    ];
    pointAccounts = [
      for (final user in users)
        PointAccount(
          userId: user.id,
          phone: user.phone,
          nickname: user.nickname,
          points: user.points,
          status: user.points == 0
              ? PointAccountStatus.cleared
              : PointAccountStatus.normal,
          lastChangedAt: user.lastLoginAt ?? user.registeredAt,
        ),
    ];
    pointLedgers = [
      PointLedger(
        id: 'T001',
        userId: '100001',
        phone: '13812345678',
        type: '增加',
        amount: 100,
        reason: '每日签到',
        balanceAfter: 1250,
        changedAt: DateTime(2026, 5, 20, 9, 0, 12),
      ),
      PointLedger(
        id: 'T002',
        userId: '100002',
        phone: '13956789012',
        type: '扣减',
        amount: -50,
        reason: '兑换商品',
        balanceAfter: 580,
        changedAt: DateTime(2026, 5, 19, 18, 32, 45),
      ),
      PointLedger(
        id: 'T003',
        userId: '100001',
        phone: '13812345678',
        type: '增加',
        amount: 200,
        reason: '购买会员赠送',
        balanceAfter: 1150,
        changedAt: DateTime(2026, 5, 19, 15, 23, 45),
      ),
    ];
    orders = [
      AdminOrder(
        orderNo: '202605200001',
        userId: '100001',
        phone: '13812345678',
        productName: '月度会员',
        productType: '会员套餐',
        amountCents: 2990,
        status: '已支付',
        channel: '微信支付',
        createdAt: DateTime(2026, 5, 20, 9, 15, 32),
        paidAt: DateTime(2026, 5, 20, 9, 16, 45),
        providerOrderNo: 'WX202605200001',
      ),
      AdminOrder(
        orderNo: '202605200002',
        userId: '100002',
        phone: '13956789012',
        productName: '年度会员',
        productType: '会员套餐',
        amountCents: 19990,
        status: '已支付',
        channel: '支付宝',
        createdAt: DateTime(2026, 5, 20, 10, 23, 11),
        paidAt: DateTime(2026, 5, 20, 10, 24, 33),
        providerOrderNo: 'ALI202605200002',
      ),
      AdminOrder(
        orderNo: '202605200003',
        userId: '100003',
        phone: '18612342345',
        productName: '积分礼包',
        productType: '积分商品',
        amountCents: 990,
        status: '待支付',
        channel: '微信支付',
        createdAt: DateTime(2026, 5, 20, 11, 5, 22),
        paidAt: null,
        providerOrderNo: '-',
      ),
      AdminOrder(
        orderNo: '202605200004',
        userId: '100004',
        phone: '15643216789',
        productName: '季度会员',
        productType: '会员套餐',
        amountCents: 7900,
        status: '支付失败',
        channel: '微信支付',
        createdAt: DateTime(2026, 5, 20, 8, 50, 42),
        paidAt: null,
        providerOrderNo: 'WX202605200004',
      ),
    ];
    works = _demoWorks();
    workOverview = WorkOverviewStats(
      todayNewWorks: works
          .where(
            (work) => work.createdAt?.day == 20 && work.createdAt?.month == 5,
          )
          .length,
      todayCreatorCount: works.map((work) => work.user.userId).toSet().length,
      pendingReviewWorks: works
          .where((work) => work.status == 'PENDING_REVIEW')
          .length,
      abnormalWorks: works.where((work) => work.status == 'FAILED').length,
    );
    smsRecords = [
      SmsRecord(
        id: 'SMS001',
        phone: '13812345678',
        code: '123456',
        scene: '登录',
        channel: 'ALIYUN',
        status: '已验证',
        expiresAt: DateTime(2026, 5, 20, 9, 20, 32),
        verifiedAt: DateTime(2026, 5, 20, 9, 16, 12),
        requestIp: '120.79.23.45',
        deviceId: 'device_abc123',
        createdAt: DateTime(2026, 5, 20, 9, 15, 32),
        codeVisible: false,
      ),
      SmsRecord(
        id: 'SMS002',
        phone: '13956789012',
        code: '789012',
        scene: '注册',
        channel: 'ALIYUN',
        status: '已发送',
        expiresAt: DateTime(2026, 5, 20, 10, 35, 11),
        requestIp: '58.87.123.98',
        deviceId: 'device_def456',
        createdAt: DateTime(2026, 5, 20, 10, 30, 11),
        codeVisible: false,
      ),
      SmsRecord(
        id: 'SMS003',
        phone: '18612342345',
        code: '345678',
        scene: '找回密码',
        channel: 'MOCK',
        status: '已过期',
        expiresAt: DateTime(2026, 5, 19, 15, 45, 22),
        requestIp: '180.123.45.67',
        deviceId: 'device_ghi789',
        createdAt: DateTime(2026, 5, 19, 15, 40, 22),
        codeVisible: false,
      ),
      SmsRecord(
        id: 'SMS004',
        phone: '15643216789',
        code: '-',
        scene: '登录',
        channel: 'ALIYUN',
        status: '发送失败',
        expiresAt: null,
        requestIp: '202.101.78.90',
        deviceId: 'device_jkl012',
        createdAt: DateTime(2026, 5, 20, 8, 42, 21),
        codeVisible: false,
        failureReason: '短信通道异常',
      ),
      SmsRecord(
        id: 'SMS005',
        phone: '19900001001',
        code: '654321',
        scene: '登录',
        channel: '本地测试',
        status: '已发送',
        expiresAt: DateTime(2026, 6, 3, 10, 5),
        requestIp: '127.0.0.1',
        deviceId: 'demo-device',
        createdAt: DateTime(2026, 6, 3, 10),
      ),
    ];
    adminAccounts = [
      AdminAccount(
        id: '1',
        username: 'admin',
        name: '系统管理员',
        role: '超级管理员',
        status: '正常',
        lastLoginAt: DateTime(2026, 5, 20, 9),
      ),
      AdminAccount(
        id: '2',
        username: 'operator',
        name: '运营人员',
        role: '运营',
        status: '正常',
        lastLoginAt: DateTime(2026, 5, 19, 16, 30),
      ),
    ];
    roles = const [
      RolePermission(
        id: '1',
        name: '超级管理员',
        description: '拥有所有权限',
        scopes: ['用户管理', '会员管理', '积分管理', '订单管理', '系统管理'],
      ),
      RolePermission(
        id: '2',
        name: '运营',
        description: '负责日常运营工作',
        scopes: ['用户管理', '会员管理', '积分管理', '订单管理'],
      ),
    ];
    logs = [
      OperationLog(
        id: 'LOG001',
        operator: '系统管理员',
        module: '用户管理',
        type: '删除用户',
        object: '用户ID：100005',
        before: '正常',
        after: '已删除',
        reason: '测试账号清理',
        ip: '192.168.1.100',
        time: now,
      ),
      OperationLog(
        id: 'LOG002',
        operator: '运营人员',
        module: '积分管理',
        type: '调整积分',
        object: '用户ID：100001',
        before: '1150',
        after: '1250',
        reason: '活动补发',
        ip: '192.168.1.101',
        time: DateTime(2026, 5, 20, 9, 45, 21),
      ),
    ];
    baiduVodVoices = const [
      BaiduVodVoiceItem(
        code: 'vod-clone-jieshuonan1',
        name: '专业解说男',
        language: 'zh-CN,en-US',
        description: '百度智能集锦推荐解说音色',
        auditionUrl:
            'https://vodstatic1.exp.bcevod.com/voices/sample_url/vod-clone-jieshuonan1.mp3',
        coverUrl: '',
        gender: 'man',
        recommend: true,
        newVoice: false,
        sortOrder: 1,
      ),
      BaiduVodVoiceItem(
        code: 'BV142_streaming',
        name: '沉稳解说男',
        language: 'zh-CN',
        description: '视频配音',
        auditionUrl:
            'https://vodstatic1.exp.bcevod.com/voices/sample_url/BV142_streaming.mp3',
        coverUrl: '',
        gender: 'man',
        recommend: false,
        newVoice: false,
        sortOrder: 2,
      ),
    ];
    baiduVodVoiceUpdatedAt = now.toIso8601String();
    inviteRules = InviteRulesConfig.defaults;
    inviteWithdrawals = [
      InviteWithdrawalAdminItem(
        id: 'W202606020001',
        userId: '100001',
        amountCents: 2860,
        channel: 'ALIPAY',
        accountNoMasked: '138****5678',
        accountName: '张三',
        status: 'PENDING_REVIEW',
        reviewRemark: '',
        createdAt: DateTime(2026, 6, 2, 10, 15).toIso8601String(),
      ),
      InviteWithdrawalAdminItem(
        id: 'W202606010002',
        userId: '100002',
        amountCents: 9800,
        channel: 'ALIPAY',
        accountNoMasked: '139****9012',
        accountName: '李四',
        status: 'APPROVED',
        reviewRemark: '审核通过，待人工打款',
        reviewedAt: DateTime(2026, 6, 1, 16, 20).toIso8601String(),
        createdAt: DateTime(2026, 6, 1, 15, 50).toIso8601String(),
      ),
      InviteWithdrawalAdminItem(
        id: 'W202605300003',
        userId: '100003',
        amountCents: 1500,
        channel: 'ALIPAY',
        accountNoMasked: '186****2345',
        accountName: '王五',
        status: 'PAY_FAILED',
        reviewRemark: '收款账号异常，已退回可提现余额',
        reviewedAt: DateTime(2026, 5, 30, 11, 20).toIso8601String(),
        createdAt: DateTime(2026, 5, 30, 10, 40).toIso8601String(),
      ),
    ];
    redeemCodeBatches = [
      RedeemCodeBatch(
        id: 'RCB202606020001',
        batchName: '六月积分补偿',
        productType: 'POINTS',
        rewardPoints: 100,
        codeCount: 20,
        perUserLimit: 1,
        totalLimit: 20,
        redeemedCount: 3,
        status: 'ACTIVE',
        validFrom: DateTime(2026, 6, 1).toIso8601String(),
        validUntil: DateTime(2026, 6, 30, 23, 59, 59).toIso8601String(),
        remark: '运营活动',
        createdAt: DateTime(2026, 6, 2, 11, 20).toIso8601String(),
        generatedCodes: const ['PT8K2M6H4XQ', 'PT93HD2KAQ7'],
      ),
      RedeemCodeBatch(
        id: 'RCB202606020002',
        batchName: 'VIP 体验兑换',
        productType: 'MEMBERSHIP',
        membershipDays: 30,
        codeCount: 10,
        perUserLimit: 1,
        totalLimit: 10,
        redeemedCount: 1,
        status: 'DISABLED',
        validFrom: DateTime(2026, 6, 1).toIso8601String(),
        validUntil: DateTime(2026, 7, 1).toIso8601String(),
        remark: '测试结束',
        createdAt: DateTime(2026, 6, 2, 12, 10).toIso8601String(),
        generatedCodes: const ['VIP2P8KQ9FA'],
      ),
    ];
    redeemCodeRedemptions = [
      RedeemCodeRedemption(
        id: 'RCR202606020001',
        batchId: 'RCB202606020001',
        code: 'PT8K2M6H4XQ',
        userId: '100001',
        productType: 'POINTS',
        rewardPoints: 100,
        status: 'SUCCESS',
        redeemedAt: DateTime(2026, 6, 2, 12, 30).toIso8601String(),
      ),
      RedeemCodeRedemption(
        id: 'RCR202606020002',
        batchId: 'RCB202606020002',
        code: 'VIP2P8KQ9FA',
        userId: '100002',
        productType: 'MEMBERSHIP',
        membershipDays: 30,
        status: 'SUCCESS',
        redeemedAt: DateTime(2026, 6, 2, 13, 5).toIso8601String(),
      ),
    ];
    _seeded = true;
    _referenceSeeded = true;
    userDataLoaded = true;
  }

  void ensureReferenceData() {
    if (_referenceSeeded) {
      return;
    }
    final now = DateTime(2026, 5, 20, 10, 15, 32);
    if (memberPackages.isEmpty) {
      memberPackages = const [
        MemberPackage(
          name: '月度会员',
          duration: '31 天',
          priceCents: 2990,
          status: '启用',
        ),
        MemberPackage(
          name: '季度会员',
          duration: '93 天',
          priceCents: 7900,
          status: '启用',
        ),
        MemberPackage(
          name: '年度会员',
          duration: '365 天',
          priceCents: 19990,
          status: '启用',
        ),
      ];
    }
    if (orders.isEmpty) {
      orders = [
        AdminOrder(
          orderNo: '202605200001',
          userId: '100001',
          phone: '13812345678',
          productName: '月度会员',
          productType: '会员套餐',
          amountCents: 2990,
          status: '已支付',
          channel: '微信支付',
          createdAt: DateTime(2026, 5, 20, 9, 15, 32),
          paidAt: DateTime(2026, 5, 20, 9, 16, 45),
          providerOrderNo: 'WX202605200001',
        ),
        AdminOrder(
          orderNo: '202605200002',
          userId: '100002',
          phone: '13956789012',
          productName: '年度会员',
          productType: '会员套餐',
          amountCents: 19990,
          status: '已支付',
          channel: '支付宝',
          createdAt: DateTime(2026, 5, 20, 10, 23, 11),
          paidAt: DateTime(2026, 5, 20, 10, 24, 33),
          providerOrderNo: 'ALI202605200002',
        ),
        AdminOrder(
          orderNo: '202605200003',
          userId: '100003',
          phone: '18612342345',
          productName: '积分礼包',
          productType: '积分商品',
          amountCents: 990,
          status: '待支付',
          channel: '微信支付',
          createdAt: DateTime(2026, 5, 20, 11, 5, 22),
          paidAt: null,
          providerOrderNo: '-',
        ),
        AdminOrder(
          orderNo: '202605200004',
          userId: '100004',
          phone: '15643216789',
          productName: '季度会员',
          productType: '会员套餐',
          amountCents: 7900,
          status: '支付失败',
          channel: '微信支付',
          createdAt: DateTime(2026, 5, 20, 8, 50, 42),
          paidAt: null,
          providerOrderNo: 'WX202605200004',
        ),
      ];
    }
    if (smsRecords.isEmpty) {
      smsRecords = [
        SmsRecord(
          id: 'SMS001',
          phone: '13812345678',
          code: '123456',
          scene: '登录',
          channel: 'ALIYUN',
          status: '已验证',
          expiresAt: DateTime(2026, 5, 20, 9, 20, 32),
          verifiedAt: DateTime(2026, 5, 20, 9, 16, 12),
          requestIp: '120.79.23.45',
          deviceId: 'device_abc123',
          createdAt: DateTime(2026, 5, 20, 9, 15, 32),
        ),
        SmsRecord(
          id: 'SMS002',
          phone: '13956789012',
          code: '789012',
          scene: '注册',
          channel: 'ALIYUN',
          status: '已发送',
          expiresAt: DateTime(2026, 5, 20, 10, 35, 11),
          requestIp: '58.87.123.98',
          deviceId: 'device_def456',
          createdAt: DateTime(2026, 5, 20, 10, 30, 11),
        ),
        SmsRecord(
          id: 'SMS003',
          phone: '18612342345',
          code: '345678',
          scene: '找回密码',
          channel: 'MOCK',
          status: '已过期',
          expiresAt: DateTime(2026, 5, 19, 15, 45, 22),
          requestIp: '180.123.45.67',
          deviceId: 'device_ghi789',
          createdAt: DateTime(2026, 5, 19, 15, 40, 22),
        ),
        SmsRecord(
          id: 'SMS004',
          phone: '15643216789',
          code: '-',
          scene: '登录',
          channel: 'ALIYUN',
          status: '发送失败',
          expiresAt: null,
          requestIp: '202.101.78.90',
          deviceId: 'device_jkl012',
          createdAt: DateTime(2026, 5, 20, 8, 42, 21),
          failureReason: '短信通道异常',
        ),
      ];
    }
    if (adminAccounts.isEmpty) {
      adminAccounts = [
        AdminAccount(
          id: '1',
          username: 'admin',
          name: '系统管理员',
          role: '超级管理员',
          status: '正常',
          lastLoginAt: DateTime(2026, 5, 20, 9),
        ),
        AdminAccount(
          id: '2',
          username: 'operator',
          name: '运营人员',
          role: '运营',
          status: '正常',
          lastLoginAt: DateTime(2026, 5, 19, 16, 30),
        ),
      ];
    }
    if (roles.isEmpty) {
      roles = const [
        RolePermission(
          id: '1',
          name: '超级管理员',
          description: '拥有所有权限',
          scopes: ['用户管理', '会员管理', '积分管理', '订单管理', '系统管理'],
        ),
        RolePermission(
          id: '2',
          name: '运营',
          description: '负责日常运营工作',
          scopes: ['用户管理', '会员管理', '积分管理', '订单管理'],
        ),
      ];
    }
    if (logs.isEmpty) {
      logs = [
        OperationLog(
          id: 'LOG001',
          operator: '系统管理员',
          module: '用户管理',
          type: '删除用户',
          object: '用户ID：100005',
          before: '正常',
          after: '已删除',
          reason: '测试账号清理',
          ip: '192.168.1.100',
          time: now,
        ),
        OperationLog(
          id: 'LOG002',
          operator: '运营人员',
          module: '积分管理',
          type: '调整积分',
          object: '用户ID：100001',
          before: '1150',
          after: '1250',
          reason: '活动补发',
          ip: '192.168.1.101',
          time: DateTime(2026, 5, 20, 9, 45, 21),
        ),
      ];
    }
    _referenceSeeded = true;
  }

  Future<List<AdminAppOption>> loadAppOptions({bool force = false}) async {
    if (demoMode) {
      appOptions = _demoAppOptions();
      appOptionsError = null;
      notifyListeners();
      return appOptions;
    }
    if (!force && appOptions.isNotEmpty && appOptionsError == null) {
      return appOptions;
    }
    appOptionsLoading = true;
    appOptionsError = null;
    notifyListeners();
    try {
      appOptions = await api.adminApps();
      if (appOptions.isEmpty) {
        appOptions = [
          AdminAppOption(appCode: api.appCode, schema: api.appCode),
        ];
      }
      final hasSelected = appOptions.any(
        (item) => item.appCode == selectedAppCode,
      );
      if (!hasSelected) {
        final fallback = appOptions.firstWhere(
          (item) => item.defaultFlag,
          orElse: () => appOptions.first,
        );
        switchAppCode(fallback.appCode, notify: false);
      }
      appOptionsError = null;
    } catch (error) {
      appOptionsError = readableError(error);
      rethrow;
    } finally {
      appOptionsLoading = false;
      notifyListeners();
    }
    return appOptions;
  }

  void switchAppCode(String appCode, {bool notify = true}) {
    final normalized = appCode.trim();
    if (normalized.isEmpty || normalized == selectedAppCode) {
      return;
    }
    selectedAppCode = normalized;
    api.appCode = normalized;
    _clearAppScopedData();
    if (notify) {
      notifyListeners();
    }
  }

  Future<List<SolfeggioAdminSong>> loadSolfeggioSongs({
    String? keyword,
    bool force = false,
  }) async {
    if (demoMode) {
      solfeggioSongs = _demoSolfeggioSongs();
      solfeggioCatalogError = null;
      notifyListeners();
      return solfeggioSongs;
    }
    if (!force && solfeggioSongs.isNotEmpty && solfeggioCatalogError == null) {
      return solfeggioSongs;
    }
    solfeggioCatalogLoading = true;
    solfeggioCatalogError = null;
    notifyListeners();
    try {
      final page = await api.solfeggioSongs(
        page: 1,
        pageSize: 100,
        keyword: keyword?.trim(),
      );
      solfeggioSongs = page.items;
      solfeggioCatalogError = null;
      return solfeggioSongs;
    } catch (error) {
      solfeggioCatalogError = readableError(error);
      rethrow;
    } finally {
      solfeggioCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<SolfeggioAdminSong> saveSolfeggioSong(SolfeggioAdminSong song) async {
    final saved = demoMode ? song : await api.saveSolfeggioSong(song);
    solfeggioSongs = _replaceSolfeggioSong(saved);
    _addLog(
      module: '钢琴视奏曲库',
      type: song.id == null ? '新增歌曲' : '编辑歌曲',
      object: saved.title,
      before: song.id == null ? '-' : song.title,
      after: saved.onlineStatus,
      reason: '后台曲库维护',
    );
    notifyListeners();
    return saved;
  }

  Future<SolfeggioAdminSong> publishSolfeggioSong(
    SolfeggioAdminSong song, {
    required bool published,
  }) async {
    final result = demoMode
        ? SolfeggioPublishResult(
            id: song.id ?? 0,
            status: published ? 'PUBLISHED' : 'DRAFT',
          )
        : await api.publishSolfeggioSong(
            songId: song.id!,
            published: published,
          );
    final updated = song.copyWith(onlineStatus: result.status);
    solfeggioSongs = _replaceSolfeggioSong(updated);
    _addLog(
      module: '钢琴视奏曲库',
      type: published ? '发布歌曲' : '下架歌曲',
      object: song.title,
      before: song.onlineStatus,
      after: result.status,
      reason: '后台发布操作',
    );
    notifyListeners();
    return updated;
  }

  Future<List<SolfeggioAdminArrangement>> loadSolfeggioArrangements(
    int songId, {
    bool force = false,
  }) async {
    if (demoMode) {
      solfeggioArrangements[songId] = _demoSolfeggioArrangements(songId);
      notifyListeners();
      return solfeggioArrangements[songId]!;
    }
    final cached = solfeggioArrangements[songId];
    if (!force && cached != null) {
      return cached;
    }
    solfeggioCatalogLoading = true;
    solfeggioCatalogError = null;
    notifyListeners();
    try {
      final items = await api.solfeggioArrangements(songId);
      solfeggioArrangements[songId] = items;
      return items;
    } catch (error) {
      solfeggioCatalogError = readableError(error);
      rethrow;
    } finally {
      solfeggioCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<SolfeggioAdminArrangement> saveSolfeggioArrangement(
    SolfeggioAdminArrangement arrangement,
  ) async {
    final saved = demoMode
        ? arrangement
        : await api.saveSolfeggioArrangement(arrangement);
    final current = solfeggioArrangements[saved.songId] ?? const [];
    solfeggioArrangements[saved.songId] = [
      ...current.where((item) => item.id != saved.id),
      saved,
    ];
    _addLog(
      module: '钢琴视奏谱面',
      type: arrangement.id == null ? '新增谱面' : '编辑谱面',
      object: saved.title.isEmpty ? saved.arrangementKey : saved.title,
      before: arrangement.id == null ? '-' : arrangement.title,
      after: saved.status,
      reason: '后台谱面维护',
    );
    notifyListeners();
    return saved;
  }

  Future<SolfeggioAdminArrangement> publishSolfeggioArrangement(
    SolfeggioAdminArrangement arrangement, {
    required bool published,
  }) async {
    final result = demoMode
        ? SolfeggioPublishResult(
            id: arrangement.id ?? 0,
            status: published ? 'PUBLISHED' : 'DRAFT',
          )
        : await api.publishSolfeggioArrangement(
            arrangementId: arrangement.id!,
            published: published,
          );
    final updated = arrangement.copyWith(status: result.status);
    final current = solfeggioArrangements[updated.songId] ?? const [];
    solfeggioArrangements[updated.songId] = [
      for (final item in current)
        if (item.id == updated.id) updated else item,
    ];
    _addLog(
      module: '钢琴视奏谱面',
      type: published ? '发布谱面' : '下架谱面',
      object: arrangement.title.isEmpty
          ? arrangement.arrangementKey
          : arrangement.title,
      before: arrangement.status,
      after: result.status,
      reason: '后台发布操作',
    );
    notifyListeners();
    return updated;
  }

  Future<Map<String, dynamic>> seedSolfeggioDefaultCatalog() async {
    final result = demoMode
        ? <String, dynamic>{'seededSongs': _demoSolfeggioSongs().length}
        : await api.seedSolfeggioDefaultCatalog();
    await loadSolfeggioSongs(force: true);
    return result;
  }

  Future<void> loadSongConfigs({bool force = false}) async {
    if (demoMode) {
      songModels = _demoSongModels();
      songScenarios = _demoSongScenarios();
      songExamples = _demoSongExamples();
      songConfigDataError = null;
      notifyListeners();
      return;
    }
    if (!force &&
        songModels.isNotEmpty &&
        songScenarios.isNotEmpty &&
        songExamples.isNotEmpty &&
        songConfigDataError == null) {
      return;
    }
    songConfigDataLoading = true;
    songConfigDataError = null;
    notifyListeners();
    try {
      songModels = await api.songModels();
      songScenarios = await api.songScenarios();
      songExamples = await api.songExamples();
      songConfigDataError = null;
    } catch (error) {
      songConfigDataError = readableError(error);
      rethrow;
    } finally {
      songConfigDataLoading = false;
      notifyListeners();
    }
  }

  Future<AdminSongModelConfig> saveSongModel(AdminSongModelConfig item) async {
    final saved = demoMode ? item : await api.saveSongModel(item);
    songModels = _replaceById(songModels, saved.id, saved);
    _addLog(
      module: '歌曲配置',
      type: item.id.isEmpty ? '新增模型' : '编辑模型',
      object: saved.model,
      before: item.id.isEmpty ? '-' : '${item.pricePoints}积分',
      after: '${saved.pricePoints}积分',
      reason: '后台模型配置',
    );
    notifyListeners();
    return saved;
  }

  Future<AdminSongScenarioConfig> saveSongScenario(
    AdminSongScenarioConfig item,
  ) async {
    final saved = demoMode ? item : await api.saveSongScenario(item);
    songScenarios = _replaceById(songScenarios, saved.id, saved);
    _addLog(
      module: '歌曲配置',
      type: item.id.isEmpty ? '新增情景' : '编辑情景',
      object: saved.sceneCode,
      before: item.id.isEmpty ? '-' : '${item.questions.length}题',
      after: '${saved.questions.length}题',
      reason: '后台情景写歌配置',
    );
    notifyListeners();
    return saved;
  }

  Future<AdminSongExampleConfig> saveSongExample(
    AdminSongExampleConfig item,
  ) async {
    final saved = demoMode ? item : await api.saveSongExample(item);
    songExamples = _replaceById(songExamples, saved.id, saved);
    _addLog(
      module: '歌曲配置',
      type: item.id.isEmpty ? '新增示例' : '编辑示例',
      object: saved.title,
      before: item.id.isEmpty ? '-' : item.title,
      after: saved.enabled ? '启用' : '停用',
      reason: '后台首页示例配置',
    );
    notifyListeners();
    return saved;
  }

  void _clearAppScopedData() {
    userDataLoaded = false;
    users = [];
    members = [];
    pointAccounts = [];
    pointLedgers = [];
    orders = [];
    works = [];
    feedbacks = [];
    feedbackDataLoaded = false;
    songModels = [];
    songScenarios = [];
    songExamples = [];
    songConfigDataError = null;
    solfeggioSongs = [];
    solfeggioArrangements = {};
    solfeggioCatalogError = null;
  }

  List<AdminAppOption> _demoAppOptions() {
    return const [
      AdminAppOption(
        appCode: 'solfeggio',
        schema: 'solfeggio',
        defaultFlag: true,
      ),
      AdminAppOption(appCode: 'narrate', schema: 'narrate'),
      AdminAppOption(appCode: 'catsinger', schema: 'catsinger'),
      AdminAppOption(appCode: 'catcomic', schema: 'catcomic'),
    ];
  }

  List<SolfeggioAdminSong> _replaceSolfeggioSong(SolfeggioAdminSong song) {
    final exists = solfeggioSongs.any((item) => item.id == song.id);
    if (!exists) {
      return [...solfeggioSongs, song];
    }
    return [
      for (final item in solfeggioSongs)
        if (item.id == song.id) song else item,
    ];
  }

  List<SolfeggioAdminSong> _demoSolfeggioSongs() {
    return const [
      SolfeggioAdminSong(
        id: 1,
        songKey: 'twinkle_little_star',
        title: '小星星',
        composer: 'Traditional',
        difficulty: 'EASY',
        level: 1,
        requiredLevel: 0,
        coverUrl: '',
        copyrightStatus: 'PUBLIC_DOMAIN',
        copyrightSource: 'Public domain',
        onlineStatus: 'PUBLISHED',
        sortOrder: 1,
      ),
      SolfeggioAdminSong(
        id: 2,
        songKey: 'ode_to_joy',
        title: '欢乐颂',
        composer: 'Beethoven',
        difficulty: 'NORMAL',
        level: 2,
        requiredLevel: 1,
        coverUrl: '',
        copyrightStatus: 'PUBLIC_DOMAIN',
        copyrightSource: 'Public domain',
        onlineStatus: 'DRAFT',
        sortOrder: 2,
      ),
    ];
  }

  List<SolfeggioAdminArrangement> _demoSolfeggioArrangements(int songId) {
    return [
      SolfeggioAdminArrangement(
        id: songId * 10 + 1,
        songId: songId,
        arrangementKey: 'demo_${songId}_phone',
        title: '手机模式入门谱',
        mode: 'PHONE',
        staffType: 'TREBLE',
        keySignature: 'C',
        timeSignature: '4/4',
        bpm: 80,
        phoneModeAvailable: true,
        pianoModeAvailable: false,
        status: 'PUBLISHED',
        sheetJson: const {'bars': [], 'notes': []},
      ),
    ];
  }

  List<AdminSongModelConfig> _demoSongModels() {
    return const [
      AdminSongModelConfig(
        id: 'demo-model-1',
        provider: 'minimax',
        model: 'music-2.6',
        displayName: 'MiniMax music-2.6',
        pricePoints: 100,
        chargeItemCode: 'music.minimax.music-2.6.generate',
        providerName: 'MiniMax',
        providerLogoUrl: '',
        unitType: 'PER_REQUEST',
        pricingVersion: 1,
        defaultFlag: true,
        enabled: true,
        sortOrder: 0,
      ),
    ];
  }

  List<AdminSongScenarioConfig> _demoSongScenarios() {
    return const [
      AdminSongScenarioConfig(
        id: 'demo-scene-1',
        sceneCode: 'love',
        name: '送给 TA',
        description: '告白、纪念日、求婚等情感类写歌场景',
        enabled: true,
        sortOrder: 0,
        questions: [
          AdminSongScenarioQuestion(
            questionCode: 'scene',
            questionText: '什么场景下送给她/他',
            answerTags: ['告白', '求婚', '纪念日'],
            required: true,
            sortOrder: 0,
          ),
        ],
      ),
    ];
  }

  Future<List<AiModelProvider>> loadAiModelProviders() async {
    if (demoMode) {
      aiModelProviders = const [
        AiModelProvider(
          id: 'demo-provider-1',
          providerCode: 'minimax',
          providerName: 'MiniMax',
          logoUrl: '',
          status: 1,
          sortOrder: 10,
          remark: '示例商家',
        ),
      ];
      notifyListeners();
      return aiModelProviders;
    }
    aiModelProviders = await api.aiModelProviders();
    notifyListeners();
    return aiModelProviders;
  }

  Future<AiModelProvider> saveAiModelProvider(AiModelProvider item) async {
    final saved = demoMode ? item : await api.saveAiModelProvider(item: item);
    await loadAiModelProviders();
    return saved;
  }

  Future<AiModelProvider> uploadAiModelProviderLogo({
    required String providerCode,
    required List<int> bytes,
    required String filename,
  }) async {
    final saved = await api.uploadAiModelProviderLogo(
      providerCode: providerCode,
      bytes: bytes,
      filename: filename,
    );
    await loadAiModelProviders();
    return saved;
  }

  Future<List<AiModelConfig>> loadAiModels({String? capabilityType}) async {
    if (demoMode) {
      aiModels = const [
        AiModelConfig(
          id: 'demo-model-1',
          capabilityType: 'MUSIC',
          providerCode: 'minimax',
          providerName: 'MiniMax',
          providerLogoUrl: '',
          modelCode: 'music-2.6',
          modelName: 'MiniMax Music 2.6',
          paramsJson: '{}',
          chargeItemCode: 'music.minimax.music-2.6.generate',
          chargeItemName: '音乐生成',
          unitType: 'PER_REQUEST',
          unitPoints: 100,
          pricingVersion: 1,
          defaultFlag: true,
          enabled: true,
          sortOrder: 10,
          remark: '示例模型',
        ),
      ];
      notifyListeners();
      return aiModels;
    }
    aiModels = await api.aiModels(capabilityType: capabilityType);
    notifyListeners();
    return aiModels;
  }

  Future<AiModelConfig> saveAiModel(AiModelConfig item) async {
    final saved = demoMode ? item : await api.saveAiModel(item: item);
    await loadAiModels();
    return saved;
  }

  Future<List<PointBillingItem>> loadBillingItems() async {
    if (demoMode) {
      billingItems = const [
        PointBillingItem(
          id: 'demo-billing-1',
          itemCode: 'music.minimax.music-2.6.generate',
          itemName: '音乐生成',
          unitType: 'PER_REQUEST',
          unitPoints: 100,
          pricingVersion: 1,
          status: 1,
          remark: '示例计费项',
        ),
      ];
      notifyListeners();
      return billingItems;
    }
    billingItems = (await api.billingItems()).items;
    notifyListeners();
    return billingItems;
  }

  Future<PointBillingItem> saveBillingItem(PointBillingItem item) async {
    final saved = demoMode ? item : await api.saveBillingItem(item: item);
    await loadBillingItems();
    return saved;
  }

  Future<PointBillingItem> changeBillingItemPrice({
    required PointBillingItem item,
    required int unitPoints,
    required String reason,
  }) async {
    final saved = await api.changeBillingItemPrice(
      item: item,
      unitPoints: unitPoints,
      reason: reason,
    );
    await loadBillingItems();
    return saved;
  }

  Future<PointBillingItem> changeBillingItemStatus({
    required PointBillingItem item,
    required int status,
  }) async {
    final saved = await api.changeBillingItemStatus(item: item, status: status);
    await loadBillingItems();
    return saved;
  }

  Future<List<PointBillingBinding>> loadBillingBindings() async {
    if (demoMode) {
      billingBindings = const [];
      notifyListeners();
      return billingBindings;
    }
    billingBindings = (await api.billingBindings()).items;
    notifyListeners();
    return billingBindings;
  }

  Future<PointBillingBinding> saveBillingBinding(
    PointBillingBinding item,
  ) async {
    final saved = demoMode ? item : await api.saveBillingBinding(item: item);
    await loadBillingBindings();
    return saved;
  }

  Future<List<PointChargeOrderSummary>> loadChargeOrders() async {
    if (demoMode) {
      chargeOrders = const [];
      notifyListeners();
      return chargeOrders;
    }
    chargeOrders = (await api.chargeOrders()).items;
    notifyListeners();
    return chargeOrders;
  }

  Future<PointChargeOrderDetail> chargeOrderDetail(String orderNo) {
    return api.chargeOrderDetail(orderNo);
  }

  Future<PointChargeOrderDetail> reconcileChargeBatch(String batchNo) {
    return api.reconcileChargeBatch(batchNo);
  }

  List<AdminSongExampleConfig> _demoSongExamples() {
    return const [
      AdminSongExampleConfig(
        id: 'demo-example-1',
        title: '雨后小猫的歌',
        coverUrl: '',
        audioUrl: '',
        lyrics: '雨后街角有一只小猫\n轻轻把旋律唱到云端',
        styleTags: ['indie-pop', 'warm'],
        lyricTimeline: [],
        enabled: true,
        hotFlag: true,
        sortOrder: 0,
      ),
    ];
  }

  List<T> _replaceById<T>(List<T> items, String id, T saved) {
    final next = [...items];
    final index = next.indexWhere((item) {
      final currentId = switch (item) {
        AdminSongModelConfig value => value.id,
        AdminSongScenarioConfig value => value.id,
        AdminSongExampleConfig value => value.id,
        _ => '',
      };
      return currentId == id && id.isNotEmpty;
    });
    if (index >= 0) {
      next[index] = saved;
    } else {
      next.add(saved);
    }
    return next;
  }

  /// 读取当前数据库中的百度 VOD 音色列表。
  ///
  /// 用户端也使用同一份 preset.voices；后台这里只负责展示当前缓存和更新时间。
  Future<List<BaiduVodVoiceItem>> loadBaiduVodVoices({
    bool force = false,
  }) async {
    if (demoMode) {
      ensureSeeded();
      baiduVodVoiceError = null;
      return baiduVodVoices;
    }
    if (!force && baiduVodVoices.isNotEmpty && baiduVodVoiceError == null) {
      return baiduVodVoices;
    }
    baiduVodVoiceLoading = true;
    baiduVodVoiceError = null;
    notifyListeners();
    try {
      final config = await api.configDetail('preset.voices');
      baiduVodVoices = _parseBaiduVodVoices(config.configValueJson);
      baiduVodVoiceUpdatedAt = config.updatedAt;
      baiduVodVoiceError = null;
    } catch (error) {
      baiduVodVoiceError = error is FormatException
          ? error.message
          : readableError(error);
    } finally {
      baiduVodVoiceLoading = false;
      notifyListeners();
    }
    return baiduVodVoices;
  }

  /// 从百度实时拉取音色并刷新当前数据库配置。
  ///
  /// 后端刷新失败时保留页面已有列表，只记录错误给 UI 展示。
  Future<BaiduVodVoiceRefreshSummary> refreshBaiduVodVoices() async {
    if (demoMode) {
      ensureSeeded();
      baiduVodVoiceUpdatedAt = DateTime.now().toIso8601String();
      baiduVodVoiceError = null;
      notifyListeners();
      return BaiduVodVoiceRefreshSummary(
        configKey: 'preset.voices',
        count: baiduVodVoices.length,
        updatedAt: baiduVodVoiceUpdatedAt,
      );
    }
    try {
      final summary = await api.refreshBaiduVodVoices();
      await loadBaiduVodVoices(force: true);
      baiduVodVoiceUpdatedAt = summary.updatedAt ?? baiduVodVoiceUpdatedAt;
      baiduVodVoiceError = null;
      notifyListeners();
      return summary;
    } catch (error) {
      baiduVodVoiceError = readableError(error);
      notifyListeners();
      rethrow;
    }
  }

  /// 解析 preset.voices 的 JSON 字符串。
  ///
  /// 配置损坏时抛出可展示错误，避免管理端默默显示空数据。
  List<BaiduVodVoiceItem> _parseBaiduVodVoices(String json) {
    try {
      final decoded = jsonDecode(json);
      return asList(decoded)
          .map((item) => BaiduVodVoiceItem.fromJson(asMap(item)))
          .where((item) => item.code.isNotEmpty)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    } catch (_) {
      throw const FormatException('音色配置 JSON 解析失败');
    }
  }

  Future<InviteRulesConfig> loadInviteRules() async {
    if (demoMode) {
      ensureSeeded();
      inviteDataError = null;
      return inviteRules;
    }
    inviteDataLoading = true;
    inviteDataError = null;
    notifyListeners();
    try {
      inviteRules = await api.inviteRules();
      return inviteRules;
    } catch (error) {
      inviteDataError = readableError(error);
      rethrow;
    } finally {
      inviteDataLoading = false;
      notifyListeners();
    }
  }

  Future<InviteRulesConfig> saveInviteRules(InviteRulesConfig rules) async {
    final before =
        '${inviteRules.registerRewardPoints}积分 / ${inviteRules.level1Rate}-${inviteRules.level2Rate}-${inviteRules.level3Rate}%';
    inviteRules = demoMode ? rules : await api.updateInviteRules(rules);
    _addLog(
      module: '邀请收益管理',
      type: '保存邀请规则',
      object: 'invite.rules',
      before: before,
      after:
          '${inviteRules.registerRewardPoints}积分 / ${inviteRules.level1Rate}-${inviteRules.level2Rate}-${inviteRules.level3Rate}%',
      reason: '后台规则配置',
    );
    notifyListeners();
    return inviteRules;
  }

  /// 加载后台任务中心规则。
  ///
  /// 真实模式调用 `GET /api/admin/task-center/rules`，demo 模式返回本地默认配置。
  Future<TaskCenterRulesConfig> loadTaskCenterRules() async {
    if (demoMode) {
      ensureSeeded();
      taskCenterDataError = null;
      return taskCenterRules;
    }
    taskCenterDataLoading = true;
    taskCenterDataError = null;
    notifyListeners();
    try {
      taskCenterRules = await api.taskCenterRules();
      return taskCenterRules;
    } catch (error) {
      taskCenterDataError = readableError(error);
      rethrow;
    } finally {
      taskCenterDataLoading = false;
      notifyListeners();
    }
  }

  /// 保存后台任务中心规则并记录操作日志。
  ///
  /// 真实模式调用 `PUT /api/admin/task-center/rules`，返回后端归一化后的最新配置。
  Future<TaskCenterRulesConfig> saveTaskCenterRules(
    TaskCenterRulesConfig rules,
  ) async {
    final before =
        '${taskCenterRules.enabled ? '开启' : '关闭'} / ${taskCenterRules.checkInRewards.join(',')}';
    taskCenterRules = demoMode ? rules : await api.updateTaskCenterRules(rules);
    _addLog(
      module: '任务中心',
      type: '保存任务规则',
      object: 'task-center.rules',
      before: before,
      after:
          '${taskCenterRules.enabled ? '开启' : '关闭'} / ${taskCenterRules.checkInRewards.join(',')}',
      reason: '后台任务中心配置',
    );
    notifyListeners();
    return taskCenterRules;
  }

  /// 加载后台版本更新策略。
  ///
  /// 真实模式读取 `app.version_policy` 配置项，demo 模式返回本地默认策略。
  Future<VersionUpdatePolicy> loadVersionUpdatePolicy() async {
    if (demoMode) {
      ensureSeeded();
      versionUpdateDataError = null;
      return versionUpdatePolicy;
    }
    versionUpdateDataLoading = true;
    versionUpdateDataError = null;
    notifyListeners();
    try {
      final config = await api.configDetail('app.version_policy');
      versionUpdatePolicy = VersionUpdatePolicy.fromConfigItem(config);
      return versionUpdatePolicy;
    } catch (error) {
      versionUpdateDataError = readableError(error);
      rethrow;
    } finally {
      versionUpdateDataLoading = false;
      notifyListeners();
    }
  }

  /// 保存后台版本更新策略并记录操作日志。
  Future<VersionUpdatePolicy> saveVersionUpdatePolicy(
    VersionUpdatePolicy policy,
  ) async {
    final before = _versionPolicySummary(versionUpdatePolicy);
    if (demoMode) {
      versionUpdatePolicy = policy;
    } else {
      final config = await api.upsertConfig(
        configKey: 'app.version_policy',
        configValueJson: policy.toConfigJson(),
      );
      versionUpdatePolicy = VersionUpdatePolicy.fromConfigItem(config);
    }
    _addLog(
      module: '版本更新',
      type: '保存版本策略',
      object: 'app.version_policy',
      before: before,
      after: _versionPolicySummary(versionUpdatePolicy),
      reason: '后台版本更新配置',
    );
    notifyListeners();
    return versionUpdatePolicy;
  }

  String _versionPolicySummary(VersionUpdatePolicy policy) {
    return '${policy.enabled ? '开启' : '关闭'} / '
        'Android office ${policy.androidOffice.latestVersionName}:${policy.androidOffice.latestVersionCode} / '
        'Android store ${policy.androidStore.latestVersionName}:${policy.androidStore.latestVersionCode} / '
        'iOS ${policy.iosDefault.latestVersionName}:${policy.iosDefault.latestVersionCode}';
  }

  Future<InviteAgentConfig> loadInviteAgent(String phone) async {
    final normalized = phone.trim();
    if (demoMode) {
      ensureSeeded();
      final user = users
          .where((item) => item.phone == normalized || item.id == normalized)
          .firstOrNull;
      final resolvedUser = user ?? users.first;
      final secondLevel = resolvedUser.id == '100002';
      final chainIndex = users.indexWhere((item) => item.id == resolvedUser.id);
      final directInvitees = chainIndex >= 0 && chainIndex + 1 < users.length
          ? [_inviteSummaryFromUser(users[chainIndex + 1], bindSource: 'APP')]
          : const <BackendInviteUserSummary>[];
      final indirectInvitees =
          secondLevel && chainIndex >= 0 && chainIndex + 2 < users.length
          ? [_inviteSummaryFromUser(users[chainIndex + 2], bindSource: 'APP')]
          : const <BackendInviteUserSummary>[];
      return InviteAgentConfig(
        userId: resolvedUser.id,
        agentLevel: secondLevel ? 2 : 1,
        directInviteCount: directInvitees.length,
        indirectCommissionEnabled: secondLevel,
        remark: user == null ? '演示手机号未命中，展示默认配置' : '演示配置',
        updatedAt: DateTime.now().toIso8601String(),
        user: _inviteSummaryFromUser(resolvedUser),
        directInviter: chainIndex > 0
            ? _inviteSummaryFromUser(users[chainIndex - 1], bindSource: 'APP')
            : null,
        indirectInviter: secondLevel && chainIndex > 1
            ? _inviteSummaryFromUser(users[chainIndex - 2], bindSource: 'APP')
            : null,
        directInvitees: directInvitees,
        indirectInvitees: indirectInvitees,
      );
    }
    return api.inviteAgentByPhone(normalized);
  }

  Future<InviteAgentConfig> saveInviteAgent({
    required String userId,
    required int agentLevel,
    required bool indirectCommissionEnabled,
    required String remark,
  }) async {
    final updated = demoMode
        ? InviteAgentConfig(
            userId: userId,
            agentLevel: agentLevel,
            directInviteCount: 0,
            indirectCommissionEnabled: indirectCommissionEnabled,
            remark: remark,
            updatedAt: DateTime.now().toIso8601String(),
          )
        : await api.updateInviteAgent(
            userId: userId,
            agentLevel: agentLevel,
            indirectCommissionEnabled: indirectCommissionEnabled,
            remark: remark,
          );
    _addLog(
      module: '邀请收益管理',
      type: '更新代理配置',
      object: '用户ID：$userId',
      before: '-',
      after:
          '代理等级 ${updated.agentLevel} / 二级代理 ${updated.indirectCommissionEnabled ? '开启' : '关闭'}',
      reason: remark,
    );
    notifyListeners();
    return updated;
  }

  Future<List<InviteWithdrawalAdminItem>> loadInviteWithdrawals({
    String? status,
    String? userId,
  }) async {
    if (demoMode) {
      ensureSeeded();
      inviteDataError = null;
      return _filterInviteWithdrawals(
        source: inviteWithdrawals,
        status: status,
        userId: userId,
      );
    }
    inviteDataLoading = true;
    inviteDataError = null;
    notifyListeners();
    try {
      final page = await api.inviteWithdrawals(
        status: status?.trim(),
        userId: userId?.trim(),
      );
      inviteWithdrawals = page.items;
      return inviteWithdrawals;
    } catch (error) {
      inviteWithdrawals = [];
      inviteDataError = readableError(error);
      rethrow;
    } finally {
      inviteDataLoading = false;
      notifyListeners();
    }
  }

  Future<InviteWithdrawalAdminItem> updateInviteWithdrawalStatus({
    required InviteWithdrawalAdminItem item,
    required String action,
    required String remark,
  }) async {
    final before = item.statusLabel;
    final updated = demoMode
        ? _demoInviteWithdrawalAction(item, action, remark)
        : await api.inviteWithdrawalAction(
            id: item.id,
            action: action,
            remark: remark,
          );
    _mergeInviteWithdrawal(updated);
    _addLog(
      module: '邀请收益管理',
      type: _inviteWithdrawalActionLabel(action),
      object: '提现ID：${item.id}',
      before: before,
      after: updated.statusLabel,
      reason: remark,
    );
    notifyListeners();
    return updated;
  }

  List<InviteWithdrawalAdminItem> _filterInviteWithdrawals({
    required List<InviteWithdrawalAdminItem> source,
    String? status,
    String? userId,
  }) {
    final statusText = status?.trim();
    final userText = userId?.trim();
    return source.where((item) {
      return (statusText == null ||
              statusText.isEmpty ||
              item.status == statusText) &&
          (userText == null ||
              userText.isEmpty ||
              item.userId.contains(userText));
    }).toList();
  }

  InviteWithdrawalAdminItem _demoInviteWithdrawalAction(
    InviteWithdrawalAdminItem item,
    String action,
    String remark,
  ) {
    final now = DateTime.now().toIso8601String();
    final nextStatus = switch (action) {
      'approve' => 'APPROVED',
      'reject' => 'REJECTED',
      'mark-paid' => 'PAID',
      'mark-failed' => 'PAY_FAILED',
      _ => item.status,
    };
    return item.copyWith(
      status: nextStatus,
      reviewRemark: remark,
      reviewedAt: action == 'approve' || action == 'reject'
          ? now
          : item.reviewedAt,
      paidAt: action == 'mark-paid' ? now : item.paidAt,
    );
  }

  void _mergeInviteWithdrawal(InviteWithdrawalAdminItem updated) {
    final index = inviteWithdrawals.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      inviteWithdrawals.insert(0, updated);
      return;
    }
    inviteWithdrawals[index] = updated;
  }

  String _inviteWithdrawalActionLabel(String action) {
    return switch (action) {
      'approve' => '提现审核通过',
      'reject' => '提现驳回',
      'mark-paid' => '标记打款成功',
      'mark-failed' => '标记打款失败',
      _ => action,
    };
  }

  Future<List<RedeemCodeBatch>> loadRedeemCodeBatches({
    String? status,
    String? productType,
  }) async {
    if (demoMode) {
      ensureSeeded();
      redeemCodeDataError = null;
      return _filterRedeemCodeBatches(
        source: redeemCodeBatches,
        status: status,
        productType: productType,
      );
    }
    redeemCodeDataLoading = true;
    redeemCodeDataError = null;
    notifyListeners();
    try {
      final page = await api.redeemCodeBatches(
        status: status?.trim(),
        productType: productType?.trim(),
      );
      redeemCodeBatches = page.items;
      return redeemCodeBatches;
    } catch (error) {
      redeemCodeBatches = [];
      redeemCodeDataError = readableError(error);
      rethrow;
    } finally {
      redeemCodeDataLoading = false;
      notifyListeners();
    }
  }

  Future<RedeemCodeBatch> createRedeemCodeBatch({
    required String batchName,
    required String productType,
    int? rewardPoints,
    int? membershipDays,
    required int codeCount,
    required String codePrefix,
    required int perUserLimit,
    int? totalLimit,
    String? validFrom,
    String? validUntil,
    required String remark,
  }) async {
    final payload = <String, Object?>{
      'batchName': batchName,
      'productType': productType,
      'codeCount': codeCount,
      'codePrefix': codePrefix,
      'perUserLimit': perUserLimit,
      'totalLimit': totalLimit,
      'validFrom': validFrom,
      'validUntil': validUntil,
      'remark': remark,
      if (productType == 'POINTS') 'rewardPoints': rewardPoints,
      if (productType == 'MEMBERSHIP') 'membershipDays': membershipDays,
    };
    final created = demoMode
        ? _createDemoRedeemCodeBatch(payload)
        : await api.createRedeemCodeBatch(payload: payload);
    redeemCodeBatches.insert(0, created);
    _addLog(
      module: '兑换码管理',
      type: '创建兑换码批次',
      object: created.batchName,
      before: '-',
      after: '${created.productTypeLabel} / ${created.rewardText}',
      reason: remark,
    );
    notifyListeners();
    return created;
  }

  Future<RedeemCodeBatch> updateRedeemCodeBatchStatus({
    required RedeemCodeBatch batch,
    required String action,
    required String remark,
  }) async {
    final before = batch.statusLabel;
    final updated = demoMode
        ? batch.copyWith(
            status: action == 'disable' ? 'DISABLED' : 'ACTIVE',
            remark: remark,
          )
        : await api.redeemCodeBatchAction(
            id: batch.id,
            action: action,
            remark: remark,
          );
    _mergeRedeemCodeBatch(updated);
    _addLog(
      module: '兑换码管理',
      type: action == 'disable' ? '停用兑换码批次' : '启用兑换码批次',
      object: batch.batchName,
      before: before,
      after: updated.statusLabel,
      reason: remark,
    );
    notifyListeners();
    return updated;
  }

  Future<List<RedeemCodeRedemption>> loadRedeemCodeRedemptions({
    String? userId,
    String? code,
    String? productType,
  }) async {
    if (demoMode) {
      ensureSeeded();
      redeemCodeDataError = null;
      return _filterRedeemCodeRedemptions(
        source: redeemCodeRedemptions,
        userId: userId,
        code: code,
        productType: productType,
      );
    }
    redeemCodeDataLoading = true;
    redeemCodeDataError = null;
    notifyListeners();
    try {
      final page = await api.redeemCodeRedemptions(
        userId: userId?.trim(),
        code: code?.trim(),
        productType: productType?.trim(),
      );
      redeemCodeRedemptions = page.items;
      return redeemCodeRedemptions;
    } catch (error) {
      redeemCodeRedemptions = [];
      redeemCodeDataError = readableError(error);
      rethrow;
    } finally {
      redeemCodeDataLoading = false;
      notifyListeners();
    }
  }

  List<RedeemCodeBatch> _filterRedeemCodeBatches({
    required List<RedeemCodeBatch> source,
    String? status,
    String? productType,
  }) {
    final statusText = status?.trim();
    final typeText = productType?.trim();
    return source.where((batch) {
      return (statusText == null ||
              statusText.isEmpty ||
              batch.status == statusText) &&
          (typeText == null ||
              typeText.isEmpty ||
              batch.productType == typeText);
    }).toList();
  }

  List<RedeemCodeRedemption> _filterRedeemCodeRedemptions({
    required List<RedeemCodeRedemption> source,
    String? userId,
    String? code,
    String? productType,
  }) {
    final userText = userId?.trim();
    final codeText = code?.trim().toUpperCase();
    final typeText = productType?.trim();
    return source.where((item) {
      return (userText == null ||
              userText.isEmpty ||
              item.userId.contains(userText)) &&
          (codeText == null ||
              codeText.isEmpty ||
              item.code.contains(codeText)) &&
          (typeText == null ||
              typeText.isEmpty ||
              item.productType == typeText);
    }).toList();
  }

  RedeemCodeBatch _createDemoRedeemCodeBatch(Map<String, Object?> payload) {
    final now = DateTime.now();
    final productType = '${payload['productType']}';
    final codeCount = (payload['codeCount'] as int?) ?? 1;
    final prefix = ('${payload['codePrefix'] ?? 'JS'}').trim().toUpperCase();
    final generated = [
      for (var index = 0; index < codeCount; index += 1)
        '$prefix${now.millisecondsSinceEpoch.toString().substring(6)}$index',
    ];
    return RedeemCodeBatch(
      id: 'RCB${now.millisecondsSinceEpoch}',
      batchName: '${payload['batchName'] ?? ''}',
      productType: productType,
      rewardPoints: productType == 'POINTS'
          ? (payload['rewardPoints'] as int?)
          : null,
      membershipDays: productType == 'MEMBERSHIP'
          ? (payload['membershipDays'] as int?)
          : null,
      codeCount: codeCount,
      perUserLimit: (payload['perUserLimit'] as int?) ?? 1,
      totalLimit: payload['totalLimit'] as int?,
      redeemedCount: 0,
      status: 'ACTIVE',
      validFrom: payload['validFrom']?.toString(),
      validUntil: payload['validUntil']?.toString(),
      remark: payload['remark']?.toString(),
      createdAt: now.toIso8601String(),
      updatedAt: now.toIso8601String(),
      generatedCodes: generated,
    );
  }

  void _mergeRedeemCodeBatch(RedeemCodeBatch updated) {
    final index = redeemCodeBatches.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      redeemCodeBatches.insert(0, updated);
      return;
    }
    redeemCodeBatches[index] = updated;
  }

  DashboardStats dashboardStats() {
    ensureReferenceData();
    return DashboardStats(
      newUsersToday: 128,
      loginUsersToday: 1245,
      ordersToday: 89,
      revenueTodayCents: 1258000,
      smsSentToday: 356,
      smsLoginSuccessRate: 0.945,
    );
  }

  Future<List<WorkItem>> loadWorks({
    String? userId,
    String? phone,
    String? nickname,
    String? workId,
    String? title,
    String? workType,
    String? status,
    String? createdFrom,
    String? createdTo,
    bool? memberWork,
  }) async {
    if (demoMode) {
      ensureSeeded();
      workDataError = null;
      return _filterWorks(
        source: works,
        userId: userId,
        phone: phone,
        nickname: nickname,
        workId: workId,
        title: title,
        workType: workType,
        status: status,
        memberWork: memberWork,
      );
    }
    try {
      final overview = await api.workOverview();
      final page = await api.works(
        userId: userId?.trim(),
        phone: phone?.trim(),
        nickname: nickname?.trim(),
        workId: workId?.trim(),
        title: title?.trim(),
        workType: workType?.trim(),
        status: status?.trim(),
        createdFrom: createdFrom?.trim(),
        createdTo: createdTo?.trim(),
        memberWork: memberWork,
      );
      workOverview = _fromBackendWorkOverview(overview);
      works = page.items.map(_fromBackendWork).toList();
      workDataError = null;
      notifyListeners();
    } catch (error) {
      works = [];
      workDataError = readableError(error);
      notifyListeners();
    }
    return works;
  }

  Future<WorkDetail> loadWorkDetail(String workId) async {
    if (demoMode) {
      ensureSeeded();
      final work = works.firstWhere((item) => item.id == workId);
      return _demoWorkDetail(work);
    }
    final detail = await api.workDetail(workId);
    return _fromBackendWorkDetail(detail);
  }

  Future<WorkUserOverview> loadWorkUserOverview(String userId) async {
    if (demoMode) {
      ensureSeeded();
      final userWorks = works
          .where((work) => work.user.userId == userId)
          .toList();
      final user = userWorks.isNotEmpty
          ? userWorks.first.user
          : _workUserFromAdminUser(userById(userId)!);
      return WorkUserOverview(
        user: user,
        stats: WorkUserStats(
          totalWorks: userWorks.length,
          normalWorks: userWorks
              .where(
                (work) => work.status == 'APPROVED' || work.status == 'ACTIVE',
              )
              .length,
          hiddenWorks: userWorks
              .where((work) => work.status == 'HIDDEN')
              .length,
          deletedWorks: userWorks
              .where((work) => work.status == 'DELETED')
              .length,
          latestCreatedAt: userWorks
              .map((work) => work.createdAt)
              .whereType<DateTime>()
              .fold<DateTime?>(
                null,
                (latest, time) =>
                    latest == null || time.isAfter(latest) ? time : latest,
              ),
        ),
      );
    }
    return _fromBackendWorkUserOverview(await api.workUserOverview(userId));
  }

  Future<void> updateWorkStatus({
    required WorkItem work,
    required String action,
    required String reason,
  }) async {
    final before = work.statusLabel;
    final updated = demoMode
        ? _updateDemoWorkStatus(work, action)
        : _fromBackendWork(
            await api.workAction(
              workId: work.id,
              action: action,
              reason: reason,
            ),
          );
    _mergeWork(updated);
    _addLog(
      module: '作品管理',
      type: _workActionLabel(action),
      object: '作品ID：${work.id}',
      before: before,
      after: updated.statusLabel,
      reason: reason,
    );
    notifyListeners();
  }

  Future<List<AdminUser>> loadUsers() async {
    if (demoMode) {
      ensureSeeded();
      return users;
    }
    if (_userLoadFuture != null) {
      return _userLoadFuture!;
    }
    if (userDataLoaded && userDataError == null) {
      return users;
    }
    _userLoadFuture = _loadRealUsers();
    return _userLoadFuture!;
  }

  Future<List<AdminUser>> refreshUsers() {
    userDataLoaded = false;
    _userLoadFuture = null;
    return loadUsers();
  }

  Future<AdminUser?> loadUserDetail(
    String userId, {
    BackendTestUserItem? fallbackTestUser,
  }) async {
    if (demoMode) {
      if (fallbackTestUser != null) {
        return _fromTestUserItem(fallbackTestUser);
      }
      ensureSeeded();
      return userById(userId);
    }
    try {
      final detail = await api.userDetail(userId);
      final fallback = fallbackTestUser == null
          ? BackendUserListItem(
              id: userId,
              availablePoints: detail.points.availablePoints,
              frozenPoints: detail.points.frozenPoints,
              vipStatus: detail.membership.status.isEmpty
                  ? 'NONE'
                  : detail.membership.status,
              orderCount: detail.stats.orderCount,
              phone: detail.account.phone,
              nickname: detail.account.nickname,
              status: detail.account.status,
              createdAt: detail.account.createdAt,
            )
          : BackendUserListItem(
              id: fallbackTestUser.id,
              availablePoints: fallbackTestUser.availablePoints,
              frozenPoints: 0,
              vipStatus: fallbackTestUser.vipStatus,
              orderCount: 0,
              phone: fallbackTestUser.phone,
              nickname: fallbackTestUser.nickname,
              status: fallbackTestUser.status,
              createdAt: fallbackTestUser.createdAt,
            );
      return _fromBackendUserDetail(fallback, detail);
    } catch (_) {
      return fallbackTestUser == null
          ? null
          : _fromTestUserItem(fallbackTestUser);
    }
  }

  Future<List<BackendTestUserItem>> loadTestUsers({bool force = false}) async {
    if (demoMode) {
      ensureReferenceData();
      if (testUsers.isEmpty) {
        testUsers = [
          BackendTestUserItem(
            id: 'test-1001',
            phone: '19900001001',
            nickname: '测试用户1001',
            status: 'ACTIVE',
            inviteCode: 'TST001',
            availablePoints: 0,
            vipStatus: 'NONE',
            createdAt: DateTime(2026, 6, 3, 10).toIso8601String(),
            updatedAt: DateTime(2026, 6, 3, 10).toIso8601String(),
            latestSms: BackendSmsCodeItem(
              id: 'SMS005',
              phone: '19900001001',
              debugCode: '654321',
              scene: 'LOGIN',
              provider: 'LOCAL_TEST',
              status: 'SENT',
              expiresAt: DateTime(2026, 6, 3, 10, 5).toIso8601String(),
              requestIp: '127.0.0.1',
              deviceId: 'demo-device',
              createdAt: DateTime(2026, 6, 3, 10).toIso8601String(),
            ),
          ),
        ];
      }
      return testUsers;
    }
    if (!force && testUsers.isNotEmpty && testUserDataError == null) {
      return testUsers;
    }
    testUserDataLoading = true;
    testUserDataError = null;
    notifyListeners();
    try {
      final page = await api.testUsers();
      testUsers = page.items;
      testUserDataError = null;
    } catch (error) {
      testUsers = [];
      testUserDataError = readableError(error);
    } finally {
      testUserDataLoading = false;
      notifyListeners();
    }
    return testUsers;
  }

  Future<BackendTestUserItem> createTestUser() async {
    if (demoMode) {
      final now = DateTime.now();
      final suffix = (testUsers.length + 1001).toString().padLeft(4, '0');
      final created = BackendTestUserItem(
        id: 'test-$suffix',
        phone: '1990000$suffix',
        nickname: '测试用户$suffix',
        status: 'ACTIVE',
        inviteCode: 'T$suffix',
        availablePoints: 0,
        vipStatus: 'NONE',
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );
      testUsers.insert(0, created);
      notifyListeners();
      return created;
    }
    final created = await api.createTestUser();
    testUsers = [created, ...testUsers];
    notifyListeners();
    return created;
  }

  Future<BackendTestUserItem> deleteTestUser(BackendTestUserItem user) async {
    final updated = demoMode
        ? user.copyWith(status: 'DELETED')
        : await api.deleteTestUser(user.id);
    final nextUsers = List<BackendTestUserItem>.of(testUsers);
    final index = nextUsers.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      nextUsers.insert(0, updated);
    } else {
      nextUsers[index] = updated;
    }
    testUsers = nextUsers;
    notifyListeners();
    return updated;
  }

  Future<BackendTestUserBatchDeleteResult> batchDeleteTestUsers(
    Iterable<BackendTestUserItem> users,
  ) async {
    final ids = users.map((user) => user.id).where((id) => id.isNotEmpty);
    final uniqueIds = ids.toSet().toList();
    if (uniqueIds.isEmpty) {
      return const BackendTestUserBatchDeleteResult(
        requestedCount: 0,
        deletedCount: 0,
        deletedUserIds: [],
      );
    }
    final result = demoMode
        ? BackendTestUserBatchDeleteResult(
            requestedCount: uniqueIds.length,
            deletedCount: uniqueIds.length,
            deletedUserIds: uniqueIds,
          )
        : await api.batchDeleteTestUsers(uniqueIds);
    final deletedIds = result.deletedUserIds.toSet();
    testUsers = testUsers
        .where((user) => !deletedIds.contains(user.id))
        .toList();
    notifyListeners();
    return result;
  }

  Future<List<AdminUser>> _loadRealUsers() async {
    ensureReferenceData();
    userDataLoading = true;
    userDataError = null;
    notifyListeners();
    try {
      final page = await api.users(page: 1, pageSize: 100);
      final loadedUsers = <AdminUser>[];
      final loadedOrders = <AdminOrder>[];
      for (final item in page.items) {
        var user = _fromBackendUser(item);
        try {
          final detail = await api.userDetail(item.id);
          user = _fromBackendUserDetail(item, detail);
          loadedOrders.addAll(
            detail.recentOrders.map((order) => _fromBackendOrder(user, order)),
          );
        } catch (_) {
          // Keep the list item when detail aggregation is temporarily unavailable.
        }
        loadedUsers.add(user);
      }
      users = loadedUsers;
      orders = loadedOrders;
      pointLedgers = [];
      _syncFromUsers();
      userDataLoaded = true;
      userDataError = null;
    } catch (error) {
      users = [];
      members = [];
      pointAccounts = [];
      pointLedgers = [];
      userDataLoaded = true;
      userDataError = readableError(error);
    } finally {
      userDataLoading = false;
      _userLoadFuture = null;
      notifyListeners();
    }
    return users;
  }

  Future<List<MemberPackage>> loadMemberPackages() async {
    if (demoMode) {
      ensureSeeded();
      return memberPackages;
    }
    try {
      final plans = await api.membershipPlans();
      memberPackages = plans.map(_fromBackendMembershipPlan).toList();
      notifyListeners();
    } catch (_) {
      memberPackages = [];
      notifyListeners();
    }
    return memberPackages;
  }

  Future<List<PointLedger>> loadPointLedgers({
    String? userId,
    String? phone,
  }) async {
    if (demoMode) {
      ensureSeeded();
      return pointLedgers;
    }
    try {
      final page = await api.pointLedgers(
        userId: userId?.trim(),
        phone: phone?.trim(),
      );
      pointLedgers = page.items.map(_fromBackendPointLedger).toList();
      userDataError = null;
      notifyListeners();
    } catch (error) {
      pointLedgers = [];
      userDataError = readableError(error);
      notifyListeners();
    }
    return pointLedgers;
  }

  AdminUser? userById(String userId) {
    if (demoMode) {
      ensureSeeded();
    }
    return users.where((user) => user.id == userId).firstOrNull;
  }

  SmsRecord? latestSms(String phone, String scene) {
    if (demoMode) {
      ensureReferenceData();
    }
    final normalized = phone.trim();
    final matches = smsRecords.where(
      (record) => record.phone == normalized && record.scene == scene,
    );
    if (matches.isEmpty) {
      return null;
    }
    return matches.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
  }

  Future<List<SmsRecord>> loadSmsRecords({String? phone}) async {
    if (demoMode) {
      ensureReferenceData();
      final normalized = phone?.trim();
      if (normalized == null || normalized.isEmpty) {
        return smsRecords;
      }
      return smsRecords.where((record) => record.phone == normalized).toList();
    }
    smsDataLoading = true;
    smsDataError = null;
    notifyListeners();
    try {
      final page = await api.smsCodes(phone: phone?.trim());
      smsRecords = page.items.map(_fromBackendSmsCode).toList();
      smsDataError = null;
    } catch (error) {
      smsRecords = [];
      smsDataError = readableError(error);
    } finally {
      smsDataLoading = false;
      notifyListeners();
    }
    return smsRecords;
  }

  void deleteUser(AdminUser user, String reason) {
    final before = userStatusLabel(user.status);
    user.status = UserAccountStatus.deleted;
    _addLog(
      module: '用户管理',
      type: '删除用户',
      object: '用户ID：${user.id}',
      before: before,
      after: userStatusLabel(user.status),
      reason: reason,
    );
    notifyListeners();
  }

  void disableUser(AdminUser user, String reason) {
    final before = userStatusLabel(user.status);
    user.status = UserAccountStatus.disabled;
    _addLog(
      module: '用户管理',
      type: '禁用用户',
      object: '用户ID：${user.id}',
      before: before,
      after: userStatusLabel(user.status),
      reason: reason,
    );
    notifyListeners();
  }

  void adjustMember({
    required MemberUser member,
    required String type,
    required MemberStatus status,
    required String packageName,
    required DateTime? expiresAt,
    required String reason,
  }) {
    final before =
        '${memberStatusLabel(member.status)} / ${member.packageName} / ${formatShortDate(member.expiresAt)}';
    member.status = status;
    member.packageName = packageName;
    member.expiresAt = expiresAt;
    final user = userById(member.userId);
    if (user != null) {
      user.memberStatus = status;
      user.memberPackage = packageName;
      user.memberEndAt = expiresAt;
    }
    _addLog(
      module: '会员管理',
      type: type,
      object: '用户ID：${member.userId}',
      before: before,
      after:
          '${memberStatusLabel(status)} / $packageName / ${formatShortDate(expiresAt)}',
      reason: reason,
    );
    notifyListeners();
  }

  Future<void> adjustPoints({
    required PointAccount account,
    required String mode,
    required int amount,
    required String reason,
  }) async {
    if (demoMode) {
      _adjustPointsLocally(
        account: account,
        mode: mode,
        amount: amount,
        reason: reason,
      );
      return;
    }
    final before = account.points;
    final result = await api.adjustPoints(
      userId: account.userId,
      mode: _pointAdjustModeCode(mode),
      amount: mode == '清零积分' ? null : amount,
      reason: reason,
    );
    account.points = result.availablePoints;
    account.status = account.points == 0
        ? PointAccountStatus.cleared
        : PointAccountStatus.normal;
    account.lastChangedAt = parseDate(result.updatedAt) ?? DateTime.now();
    final user = userById(account.userId);
    if (user != null) {
      user.points = account.points;
    }
    _addLog(
      module: '积分管理',
      type: mode == '清零积分' ? '清零积分' : '调整积分',
      object: '用户ID：${account.userId}',
      before: '$before',
      after: '${account.points}',
      reason: reason,
    );
    await loadPointLedgers(userId: account.userId);
    notifyListeners();
  }

  void _adjustPointsLocally({
    required PointAccount account,
    required String mode,
    required int amount,
    required String reason,
  }) {
    final before = account.points;
    final next = switch (mode) {
      '增加积分' => before + amount,
      '扣减积分' => before - amount,
      '设置为指定积分' => amount,
      '清零积分' => 0,
      _ => before,
    };
    account.points = next < 0 ? 0 : next;
    account.status = account.points == 0
        ? PointAccountStatus.cleared
        : PointAccountStatus.normal;
    account.lastChangedAt = DateTime.now();
    final user = userById(account.userId);
    if (user != null) {
      user.points = account.points;
    }
    pointLedgers.insert(
      0,
      PointLedger(
        id: 'T${(pointLedgers.length + 1).toString().padLeft(3, '0')}',
        userId: account.userId,
        phone: account.phone,
        type: mode,
        amount: mode == '扣减积分' ? -amount : account.points - before,
        reason: reason,
        balanceAfter: account.points,
        changedAt: account.lastChangedAt,
      ),
    );
    _addLog(
      module: '积分管理',
      type: mode == '清零积分' ? '清零积分' : '调整积分',
      object: '用户ID：${account.userId}',
      before: '$before',
      after: '${account.points}',
      reason: reason,
    );
    notifyListeners();
  }

  String _pointAdjustModeCode(String mode) {
    return switch (mode) {
      '增加积分' => 'INCREASE',
      '扣减积分' => 'DECREASE',
      '设置为指定积分' => 'SET',
      '清零积分' => 'CLEAR',
      _ => 'INCREASE',
    };
  }

  void setPointFrozen(PointAccount account, bool frozen, String reason) {
    final before = pointStatusLabel(account.status);
    account.status = frozen
        ? PointAccountStatus.frozen
        : PointAccountStatus.normal;
    account.lastChangedAt = DateTime.now();
    _addLog(
      module: '积分管理',
      type: frozen ? '冻结积分账户' : '解冻积分账户',
      object: '用户ID：${account.userId}',
      before: before,
      after: pointStatusLabel(account.status),
      reason: reason,
    );
    notifyListeners();
  }

  List<WorkItem> _filterWorks({
    required List<WorkItem> source,
    String? userId,
    String? phone,
    String? nickname,
    String? workId,
    String? title,
    String? workType,
    String? status,
    bool? memberWork,
  }) {
    final userIdText = userId?.trim() ?? '';
    final phoneText = phone?.trim() ?? '';
    final nicknameText = nickname?.trim() ?? '';
    final workIdText = workId?.trim() ?? '';
    final titleText = title?.trim() ?? '';
    final workTypeText = workType?.trim() ?? '';
    final statusText = status?.trim() ?? '';
    return source.where((work) {
      return (userIdText.isEmpty || work.user.userId.contains(userIdText)) &&
          (phoneText.isEmpty || work.phone.contains(phoneText)) &&
          (nicknameText.isEmpty || work.user.nickname.contains(nicknameText)) &&
          (workIdText.isEmpty || work.id.contains(workIdText)) &&
          (titleText.isEmpty || work.title.contains(titleText)) &&
          (workTypeText.isEmpty || work.workType == workTypeText) &&
          (statusText.isEmpty || work.status == statusText) &&
          (memberWork == null || work.memberWork == memberWork);
    }).toList();
  }

  WorkOverviewStats _fromBackendWorkOverview(BackendWorkOverview overview) {
    return WorkOverviewStats(
      todayNewWorks: overview.todayNewWorks,
      todayCreatorCount: overview.todayCreatorCount,
      pendingReviewWorks: overview.pendingReviewWorks,
      abnormalWorks: overview.abnormalWorks,
    );
  }

  WorkItem _fromBackendWork(BackendWorkListItem item) {
    final user = _fromBackendWorkUser(
      item.user ??
          BackendWorkUserInfo(
            userId: '',
            phone: item.phone,
            memberStatus: item.memberStatus,
          ),
    );
    return WorkItem(
      id: item.id,
      coverUrl: item.coverUrl,
      title: item.title.isEmpty ? '未命名作品' : item.title,
      workType: item.workType.isEmpty ? 'VIDEO' : item.workType,
      user: user,
      phone: item.phone ?? user.phone,
      memberStatus: _memberStatusFromBackend(item.memberStatus ?? 'NONE', null),
      memberWork: item.memberWork,
      status: item.status,
      statusLabel: item.statusLabel.isEmpty
          ? _workStatusLabel(item.status)
          : item.statusLabel,
      visible: item.visible,
      createdAt: parseDate(item.createdAt),
      updatedAt: parseDate(item.updatedAt),
    );
  }

  WorkUserInfo _fromBackendWorkUser(BackendWorkUserInfo user) {
    final nickname = user.nickname?.isNotEmpty == true ? user.nickname! : '-';
    final avatarSource = nickname != '-' && nickname.isNotEmpty
        ? nickname
        : (user.userId.isNotEmpty ? user.userId : 'U');
    return WorkUserInfo(
      userId: user.userId,
      phone: user.phone ?? '-',
      nickname: nickname,
      avatarText: avatarSource.substring(0, 1),
      memberStatus: _memberStatusFromBackend(user.memberStatus ?? 'NONE', null),
      registeredAt: parseDate(user.registeredAt),
      lastLoginAt: parseDate(user.lastLoginAt),
      accountStatus: _userStatusFromBackend(user.accountStatus),
    );
  }

  WorkDetail _fromBackendWorkDetail(BackendWorkDetail detail) {
    return WorkDetail(
      work: _fromBackendWork(detail.work),
      user: _fromBackendWorkUser(detail.user),
      content: WorkContentPreview(
        workType: detail.content.workType,
        summary: detail.content.summary ?? '-',
        coverUrl: detail.content.coverUrl,
        providerMediaId: detail.content.providerMediaId,
        fileName: detail.content.fileName,
        mediaUrl: detail.content.mediaUrl,
        prompt: detail.content.prompt,
        lyrics: detail.content.lyrics,
        styleTags: detail.content.styleTags,
        durationMs: detail.content.durationMs,
        failureReason: detail.content.failureReason,
      ),
      debug: WorkDebugInfo(
        appCode: detail.debug.appCode,
        provider: detail.debug.provider,
        providerMediaId: detail.debug.providerMediaId,
        generationTaskId: detail.debug.generationTaskId,
        expiredAt: parseDate(detail.debug.expiredAt),
        adminUpdatedAt: parseDate(detail.debug.adminUpdatedAt),
      ),
      operationLogs: detail.operationLogs
          .map(_fromBackendWorkOperationLog)
          .toList(),
    );
  }

  WorkOperationLog _fromBackendWorkOperationLog(
    BackendWorkOperationLogItem item,
  ) {
    return WorkOperationLog(
      id: item.id,
      operation: _workActionLabel(item.operation.toLowerCase()),
      beforeStatus: _workStatusLabel(item.beforeStatus ?? ''),
      afterStatus: _workStatusLabel(item.afterStatus ?? ''),
      reason: item.reason ?? '-',
      operator: item.operator ?? '-',
      createdAt: parseDate(item.createdAt),
    );
  }

  WorkUserOverview _fromBackendWorkUserOverview(BackendWorkUserOverview value) {
    return WorkUserOverview(
      user: _fromBackendWorkUser(value.user),
      stats: WorkUserStats(
        totalWorks: value.stats.totalWorks,
        normalWorks: value.stats.normalWorks,
        hiddenWorks: value.stats.hiddenWorks,
        deletedWorks: value.stats.deletedWorks,
        latestCreatedAt: parseDate(value.stats.latestCreatedAt),
      ),
    );
  }

  void _mergeWork(WorkItem updated) {
    void assign(WorkItem target) {
      target.coverUrl = updated.coverUrl;
      target.title = updated.title;
      target.workType = updated.workType;
      target.user = updated.user;
      target.phone = updated.phone;
      target.memberStatus = updated.memberStatus;
      target.memberWork = updated.memberWork;
      target.status = updated.status;
      target.statusLabel = updated.statusLabel;
      target.visible = updated.visible;
      target.createdAt = updated.createdAt;
      target.updatedAt = updated.updatedAt;
    }

    final existing = works.where((work) => work.id == updated.id).firstOrNull;
    if (existing == null) {
      works.insert(0, updated);
    } else {
      assign(existing);
    }
  }

  WorkItem _updateDemoWorkStatus(WorkItem work, String action) {
    final status = switch (action) {
      'approve' => 'APPROVED',
      'reject' => 'REJECTED',
      'hide' => 'HIDDEN',
      'delete' => 'DELETED',
      _ => 'APPROVED',
    };
    work.status = status;
    work.statusLabel = _workStatusLabel(status);
    work.visible = status == 'APPROVED';
    work.updatedAt = DateTime.now();
    return work;
  }

  WorkDetail _demoWorkDetail(WorkItem work) {
    return WorkDetail(
      work: work,
      user: work.user,
      content: WorkContentPreview(
        workType: work.workType,
        summary: switch (work.workType) {
          'IMAGE' => '图片作品缩略预览',
          'TEXT' => '关于作品《${work.title}》的文本摘要',
          'AUDIO' => '音频播放器占位',
          'FILE' => '文件预览入口',
          _ => '视频播放器占位',
        },
        coverUrl: work.coverUrl,
        providerMediaId: 'demo-media-${work.id}',
        fileName: '作品-${work.id}.${_workTypeExtension(work.workType)}',
        mediaUrl: work.workType == 'AUDIO'
            ? 'https://example.com/demo.mp3'
            : null,
        prompt: work.workType == 'AUDIO' ? '写一首适合夜晚散步的城市流行歌' : null,
        lyrics: work.workType == 'AUDIO' ? '晚风吹过街角\n灯光落在肩膀' : null,
        styleTags: work.workType == 'AUDIO' ? const ['流行', '女声'] : const [],
        durationMs: work.workType == 'AUDIO' ? 182000 : null,
        failureReason: work.status == 'REJECTED' || work.status == 'FAILED'
            ? '内容不符合平台规范'
            : null,
      ),
      debug: WorkDebugInfo(
        appCode: 'narrate',
        provider: 'DEMO',
        providerMediaId: 'demo-media-${work.id}',
        generationTaskId: 'demo-task-${work.id}',
        expiredAt: work.createdAt?.add(const Duration(days: 30)),
        adminUpdatedAt: work.updatedAt,
      ),
      operationLogs: logs
          .where((log) => log.object.contains(work.id))
          .map(
            (log) => WorkOperationLog(
              id: log.id,
              operation: log.type,
              beforeStatus: log.before,
              afterStatus: log.after,
              reason: log.reason,
              operator: log.operator,
              createdAt: log.time,
            ),
          )
          .toList(),
    );
  }

  List<WorkItem> _demoWorks() {
    WorkItem item({
      required String id,
      required String title,
      required String type,
      required String status,
      required AdminUser user,
      required DateTime createdAt,
      bool memberWork = false,
    }) {
      return WorkItem(
        id: id,
        coverUrl: null,
        title: title,
        workType: type,
        user: _workUserFromAdminUser(user),
        phone: user.phone,
        memberStatus: user.memberStatus,
        memberWork: memberWork,
        status: status,
        statusLabel: _workStatusLabel(status),
        visible: status == 'APPROVED' || status == 'ACTIVE',
        createdAt: createdAt,
        updatedAt: createdAt.add(const Duration(minutes: 8)),
      );
    }

    return [
      item(
        id: '100001',
        title: '春日花园摄影集',
        type: 'IMAGE',
        status: 'APPROVED',
        user: users[0],
        createdAt: DateTime(2026, 5, 20, 9, 12, 33),
        memberWork: true,
      ),
      item(
        id: '100002',
        title: '关于离别的现代诗',
        type: 'TEXT',
        status: 'PENDING_REVIEW',
        user: users[1],
        createdAt: DateTime(2026, 5, 20, 8, 45, 11),
      ),
      item(
        id: '100003',
        title: '城市夜景延时视频',
        type: 'VIDEO',
        status: 'APPROVED',
        user: users[0],
        createdAt: DateTime(2026, 5, 20, 8, 30, 22),
        memberWork: true,
      ),
      item(
        id: '100004',
        title: '轻音乐创作录音 Vol.3',
        type: 'AUDIO',
        status: 'PENDING_REVIEW',
        user: users[2],
        createdAt: DateTime(2026, 5, 20, 7, 58, 44),
      ),
      item(
        id: '100005',
        title: '产品设计方案 Q2',
        type: 'FILE',
        status: 'HIDDEN',
        user: users[3],
        createdAt: DateTime(2026, 5, 19, 18, 22, 15),
      ),
      item(
        id: '100006',
        title: '夏日海滩组图',
        type: 'IMAGE',
        status: 'REJECTED',
        user: users[2],
        createdAt: DateTime(2026, 5, 19, 16, 11, 8),
      ),
    ];
  }

  WorkUserInfo _workUserFromAdminUser(AdminUser user) {
    return WorkUserInfo(
      userId: user.id,
      phone: user.phone,
      nickname: user.nickname,
      avatarText: user.avatarText,
      memberStatus: user.memberStatus,
      registeredAt: user.registeredAt,
      lastLoginAt: user.lastLoginAt,
      accountStatus: user.status,
    );
  }

  String _workStatusLabel(String status) {
    return switch (status.toUpperCase()) {
      'ACTIVE' => '已通过',
      'APPROVED' => '已通过',
      'DRAFT' => '草稿',
      'PENDING_REVIEW' || 'GENERATING' => '待审核',
      'REJECTED' => '审核不通过',
      'HIDDEN' => '已隐藏',
      'DELETED' => '已删除',
      'FAILED' || 'EXPIRED' => '异常',
      _ => status.isEmpty ? '-' : status,
    };
  }

  String _workTypeExtension(String type) {
    return switch (type) {
      'IMAGE' => 'png',
      'TEXT' => 'txt',
      'AUDIO' => 'mp3',
      'FILE' => 'dat',
      _ => 'mp4',
    };
  }

  String _workActionLabel(String action) {
    return switch (action.toUpperCase()) {
      'APPROVE' => '审核通过',
      'REJECT' => '审核驳回',
      'HIDE' => '隐藏作品',
      'RESTORE' => '恢复作品',
      'DELETE' => '删除作品',
      _ => action,
    };
  }

  void _syncFromUsers() {
    members = [
      for (final user in users)
        MemberUser(
          userId: user.id,
          phone: user.phone,
          nickname: user.nickname,
          packageName: user.memberPackage,
          status: user.memberStatus,
          openedAt: user.memberStartAt,
          expiresAt: user.memberEndAt,
          source: user.memberStatus == MemberStatus.none ? '-' : '真实接口',
        ),
    ];
    pointAccounts = [
      for (final user in users)
        PointAccount(
          userId: user.id,
          phone: user.phone,
          nickname: user.nickname,
          points: user.points,
          status: user.points == 0
              ? PointAccountStatus.cleared
              : PointAccountStatus.normal,
          lastChangedAt: user.lastLoginAt ?? user.registeredAt,
        ),
    ];
  }

  PointLedger _fromBackendPointLedger(BackendPointLedgerItem item) {
    final user = userById(item.userId);
    return PointLedger(
      id: item.id,
      userId: item.userId,
      phone: item.phone ?? user?.phone ?? '-',
      type: _pointOperationLabel(item.operation),
      amount: item.amount,
      reason: item.reason ?? '-',
      balanceAfter: item.balanceAfter,
      changedAt: parseDate(item.createdAt) ?? DateTime.now(),
    );
  }

  String _pointOperationLabel(String operation) {
    return switch (operation.toUpperCase()) {
      'ADJUST_INCREASE' || 'GRANT' => '增加',
      'ADJUST_DECREASE' || 'CONFIRM' => '扣减',
      'ADJUST_SET' => '设置',
      'ADJUST_CLEAR' => '清零',
      'FREEZE' => '冻结',
      'FREEZE_ADJUST' => '补冻',
      'REFUND' => '退回',
      _ => operation,
    };
  }

  AdminUser _fromBackendUser(BackendUserListItem item) {
    final registeredAt =
        parseDate(item.createdAt) ?? DateTime(2026, 5, 20, 9, 0);
    final memberStatus = switch (item.vipStatus.toUpperCase()) {
      'ACTIVE' => MemberStatus.active,
      'EXPIRED' => MemberStatus.expired,
      _ => MemberStatus.none,
    };
    return AdminUser(
      id: item.id,
      phone: item.phone ?? '-',
      nickname: item.nickname ?? '-',
      memberStatus: memberStatus,
      points: item.availablePoints,
      registeredAt: registeredAt,
      lastLoginAt: null,
      status: _userStatusFromBackend(item.status),
      avatarText: (item.nickname?.isNotEmpty == true ? item.nickname! : item.id)
          .substring(0, 1),
      memberPackage: memberStatus == MemberStatus.none ? '未开通' : 'VIP',
      memberStartAt: null,
      memberEndAt: null,
      orderCount: item.orderCount,
      orderAmountCents: 0,
      loginIp: '-',
    );
  }

  AdminUser _fromBackendUserDetail(
    BackendUserListItem item,
    BackendUserDetail detail,
  ) {
    final account = detail.account;
    final membership = detail.membership;
    final memberStartAt = parseDate(membership.startAt);
    final memberEndAt = parseDate(membership.endAt);
    final memberStatus = _memberStatusFromBackend(
      membership.status,
      memberEndAt,
    );
    final recentOrderAmount = detail.recentOrders.fold<int>(
      0,
      (sum, order) => sum + order.amountCents,
    );
    final nickname = account.nickname ?? item.nickname ?? '-';
    final userId = account.id.isNotEmpty ? account.id : item.id;
    final avatarSource = nickname.isNotEmpty && nickname != '-'
        ? nickname
        : (userId.isNotEmpty ? userId : 'U');
    return AdminUser(
      id: userId,
      phone: account.phone ?? item.phone ?? '-',
      nickname: nickname,
      memberStatus: memberStatus,
      points: detail.points.availablePoints,
      registeredAt:
          parseDate(account.createdAt) ??
          parseDate(item.createdAt) ??
          DateTime(1970),
      lastLoginAt: parseDate(account.updatedAt),
      status: _userStatusFromBackend(account.status ?? item.status),
      avatarText: avatarSource[0],
      memberPackage: memberStatus == MemberStatus.none
          ? '未开通'
          : (membership.entitlementCode ?? 'VIP'),
      memberStartAt: memberStartAt,
      memberEndAt: memberEndAt,
      orderCount: detail.stats.orderCount,
      orderAmountCents: recentOrderAmount,
      loginIp: '-',
      inviteRelation: detail.inviteRelation,
    );
  }

  AdminUser _fromTestUserItem(BackendTestUserItem item) {
    final memberStatus = _memberStatusFromBackend(item.vipStatus, null);
    final nickname = item.nickname.isEmpty ? '测试用户' : item.nickname;
    final avatarSource = nickname.isNotEmpty ? nickname : item.id;
    return AdminUser(
      id: item.id,
      phone: item.phone,
      nickname: nickname,
      memberStatus: memberStatus,
      points: item.availablePoints,
      registeredAt: parseDate(item.createdAt) ?? DateTime(1970),
      lastLoginAt: parseDate(item.updatedAt),
      status: _userStatusFromBackend(item.status),
      avatarText: avatarSource.substring(0, 1),
      memberPackage: memberStatus == MemberStatus.none ? '未开通' : 'VIP',
      memberStartAt: null,
      memberEndAt: null,
      orderCount: 0,
      orderAmountCents: 0,
      loginIp: '-',
      inviteRelation: item.inviteRelation,
    );
  }

  BackendInviteUserSummary _inviteSummaryFromUser(
    AdminUser user, {
    String? bindSource,
  }) {
    return BackendInviteUserSummary(
      userId: user.id,
      phone: user.phone,
      nickname: user.nickname,
      status: userStatusLabel(user.status),
      agentLevel: user.id == '100002' ? 2 : 1,
      secondLevelEnabled: user.id == '100002',
      bindSource: bindSource,
      boundAt: DateTime(2026, 6, 3, 10).toIso8601String(),
    );
  }

  SmsRecord _fromBackendSmsCode(BackendSmsCodeItem item) {
    final debugCode = item.debugCode?.trim();
    final visible = debugCode != null && debugCode.isNotEmpty;
    return SmsRecord(
      id: item.id,
      phone: item.phone,
      code: visible ? debugCode : '******',
      scene: smsSceneLabel(item.scene),
      channel: smsProviderLabel(item.provider),
      status: smsStatusLabel(item.status),
      expiresAt: parseDate(item.expiresAt),
      verifiedAt: parseDate(item.verifiedAt),
      requestIp: item.requestIp?.isNotEmpty == true ? item.requestIp! : '-',
      deviceId: item.deviceId?.isNotEmpty == true ? item.deviceId! : '-',
      createdAt: parseDate(item.createdAt) ?? DateTime(1970),
      codeVisible: visible,
    );
  }

  MemberPackage _fromBackendMembershipPlan(BackendMembershipPlan plan) {
    return MemberPackage(
      name: plan.name.isEmpty ? plan.id : plan.name,
      duration: _periodTypeLabel(plan.periodType),
      priceCents: plan.priceCents,
      status: '启用',
    );
  }

  AdminOrder _fromBackendOrder(AdminUser user, BackendOrder order) {
    return AdminOrder(
      orderNo: order.orderNo,
      userId: user.id,
      phone: user.phone,
      productName: order.productCode,
      productType: _productTypeLabel(order.productType),
      amountCents: order.amountCents,
      status: _orderStatusLabel(order.status),
      channel: order.channel ?? '-',
      createdAt: parseDate(order.createdAt) ?? DateTime(1970),
      paidAt: parseDate(order.paidAt),
      providerOrderNo: '-',
    );
  }

  UserAccountStatus _userStatusFromBackend(String? status) {
    return switch ((status ?? '').toUpperCase()) {
      'DELETE_REQUESTED' || 'DELETED' => UserAccountStatus.deleted,
      'DISABLED' || 'LOCKED' || 'INACTIVE' => UserAccountStatus.disabled,
      _ => UserAccountStatus.normal,
    };
  }

  MemberStatus _memberStatusFromBackend(String status, DateTime? endAt) {
    final upper = status.toUpperCase();
    if (upper == 'NONE' || upper.isEmpty) {
      return MemberStatus.none;
    }
    if (upper == 'CANCELLED' || upper == 'CANCELED') {
      return MemberStatus.cancelled;
    }
    if (upper == 'PAUSED' || upper == 'SUSPENDED') {
      return MemberStatus.paused;
    }
    if (upper == 'EXPIRED') {
      return MemberStatus.expired;
    }
    if (endAt != null) {
      final now = DateTime.now();
      if (endAt.isBefore(now)) {
        return MemberStatus.expired;
      }
      if (endAt.difference(now).inDays <= 7) {
        return MemberStatus.expiring;
      }
    }
    return MemberStatus.active;
  }

  String _periodTypeLabel(String periodType) {
    return switch (periodType.toUpperCase()) {
      'YEARLY' => '365 天',
      'QUARTERLY' => '93 天',
      'MONTHLY' => '31 天',
      _ => periodType.isEmpty ? '-' : periodType,
    };
  }

  String _productTypeLabel(String productType) {
    return switch (productType.toUpperCase()) {
      'MEMBERSHIP' => '会员套餐',
      'POINTS' => '积分商品',
      _ => productType.isEmpty ? '-' : productType,
    };
  }

  String _orderStatusLabel(String status) {
    return switch (status.toUpperCase()) {
      'PAID' || 'SUCCESS' => '已支付',
      'PENDING' || 'CREATED' => '待支付',
      'FAILED' => '支付失败',
      'CANCELLED' || 'CANCELED' => '已取消',
      _ => status.isEmpty ? '-' : status,
    };
  }

  void _addLog({
    required String module,
    required String type,
    required String object,
    required String before,
    required String after,
    required String reason,
  }) {
    logs.insert(
      0,
      OperationLog(
        id: 'LOG${(logs.length + 1).toString().padLeft(3, '0')}',
        operator: operator,
        module: module,
        type: type,
        object: object,
        before: before,
        after: after,
        reason: reason,
        ip: '192.168.1.100',
        time: DateTime.now(),
      ),
    );
  }

  // ==================== 反馈管理 ====================

  /// 加载反馈列表
  Future<List<UserFeedback>> loadFeedbacks({
    String? type,
    String? status,
    String? keyword,
    String? phone,
    DateTime? createdFrom,
    DateTime? createdTo,
  }) async {
    if (demoMode) {
      _ensureFeedbackSeeded();
      return feedbacks;
    }
    return _loadRealFeedbacks(
      type: type,
      status: status,
      keyword: keyword,
      phone: phone,
      createdFrom: createdFrom,
      createdTo: createdTo,
    );
  }

  Future<List<UserFeedback>> _loadRealFeedbacks({
    String? type,
    String? status,
    String? keyword,
    String? phone,
    DateTime? createdFrom,
    DateTime? createdTo,
  }) async {
    feedbackDataLoading = true;
    feedbackDataError = null;
    notifyListeners();
    try {
      final page = await api.feedbacks(
        page: 1,
        pageSize: 100,
        type: type,
        status: status,
        keyword: keyword,
        phone: phone,
        createdFrom: createdFrom,
        createdTo: createdTo,
      );
      feedbacks = page.items;
      feedbackDataLoaded = true;
      feedbackDataError = null;
    } catch (error) {
      feedbacks = [];
      feedbackDataLoaded = true;
      feedbackDataError = readableError(error);
    } finally {
      feedbackDataLoading = false;
      notifyListeners();
    }
    return feedbacks;
  }

  ///更新反馈状态
  Future<bool> updateFeedback(UserFeedback feedback) async {
    try {
      final result = await api.updateFeedback(feedback);
      if (result > 0) {
        // 更新本地缓存
        final index = feedbacks.indexWhere((f) => f.id == feedback.id);
        if (index >= 0) {
          feedbacks[index] = feedback;
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (error) {
      feedbackDataError = readableError(error);
      notifyListeners();
      return false;
    }
  }

  ///删除反馈信息
  Future<bool> deleteFeedback(int id) async {
    try {
      final result = await api.deleteFeedback(id);
      if (result > 0) {
        // 从本地缓存中移除
        feedbacks.removeWhere((f) => f.id == id);
        notifyListeners();
        return true;
      }
      return false;
    } catch (error) {
      feedbackDataError = readableError(error);
      notifyListeners();
      return false;
    }
  }

  /// 获取反馈详情
  Future<UserFeedback?> loadFeedbackDetail(int id) async {
    if (demoMode) {
      _ensureFeedbackSeeded();
      return feedbacks.cast<UserFeedback?>().firstWhere(
        (f) => f?.id == id,
        orElse: () => null,
      );
    }
    try {
      final detail = await api.feedbackDetail(id);
      final index = feedbacks.indexWhere((f) => f.id == id);
      if (index >= 0) {
        feedbacks[index] = detail;
        notifyListeners();
      }
      return detail;
    } catch (error) {
      feedbackDataError = readableError(error);
      notifyListeners();
      return null;
    }
  }

  /// 演示模式：生成模拟反馈数据
  void _ensureFeedbackSeeded() {
    if (feedbackDataLoaded) return;
    final now = DateTime(2026, 5, 20, 10, 15, 32);
    feedbacks = [
      UserFeedback(
        id: 1,
        userId: 100001,
        appCode: 'narrate',
        type: FeedbackType.suggestion,
        content: '希望能增加批量导出功能，方便数据统计分析。',
        contact: '13812345678',
        status: FeedbackStatus.pending,
        createdAt: now.subtract(const Duration(hours: 2)).toIso8601String(),
        updatedAt: now.subtract(const Duration(hours: 2)).toIso8601String(),
      ),
      UserFeedback(
        id: 2,
        userId: 100002,
        appCode: 'narrate',
        type: FeedbackType.bug,
        content: '在iOS设备上，播放音频时偶尔会出现卡顿现象，版本号v2.3.1。',
        contact: 'user@example.com',
        status: FeedbackStatus.processing,
        createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        updatedAt: now.subtract(const Duration(hours: 5)).toIso8601String(),
      ),
      UserFeedback(
        id: 3,
        userId: 100003,
        appCode: 'narrate',
        type: FeedbackType.complaint,
        content: '会员权益说明不够清晰，导致我误购买了高级套餐，申请退款。',
        contact: '13956789012',
        status: FeedbackStatus.resolved,
        createdAt: now.subtract(const Duration(days: 3)).toIso8601String(),
        updatedAt: now.subtract(const Duration(days: 2)).toIso8601String(),
      ),
      UserFeedback(
        id: 4,
        userId: 100004,
        appCode: 'narrate',
        type: FeedbackType.other,
        content: '建议增加夜间模式，保护用户视力。',
        contact: null,
        status: FeedbackStatus.pending,
        createdAt: now.subtract(const Duration(hours: 5)).toIso8601String(),
        updatedAt: now.subtract(const Duration(hours: 5)).toIso8601String(),
      ),
      UserFeedback(
        id: 5,
        userId: 100005,
        appCode: 'narrate',
        type: FeedbackType.bug,
        content: '登录页面验证码发送失败，提示网络错误，但网络正常。',
        contact: '13712345678',
        status: FeedbackStatus.closed,
        createdAt: now.subtract(const Duration(days: 7)).toIso8601String(),
        updatedAt: now.subtract(const Duration(days: 6)).toIso8601String(),
      ),
    ];
    feedbackDataLoaded = true;
  }
}
