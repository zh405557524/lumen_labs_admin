import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/core/app_config.dart';
import 'package:lumen_labs_admin/core/formatters.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/pages/shell_page.dart';

void main() {
  test('delete user changes status and writes operation log', () {
    final repository = AdminRepository(
      api: ApiClient(baseUrl: 'http://localhost:8080'),
      operator: 'tester',
    )..ensureSeeded();
    final user = repository.users.first;
    final before = repository.logs.length;

    repository.deleteUser(user, '测试删除');

    expect(user.status, UserAccountStatus.deleted);
    expect(repository.logs.length, before + 1);
    expect(repository.logs.first.type, '删除用户');
    expect(repository.logs.first.reason, '测试删除');
  });

  test('adjust points updates balance and ledger', () async {
    final repository = AdminRepository(
      api: ApiClient(baseUrl: 'http://localhost:8080'),
      operator: 'tester',
      demoMode: true,
    )..ensureSeeded();
    final account = repository.pointAccounts.first;
    final before = account.points;

    await repository.adjustPoints(
      account: account,
      mode: '增加积分',
      amount: 50,
      reason: '测试补发',
    );

    expect(account.points, before + 50);
    expect(repository.pointLedgers.first.reason, '测试补发');
    expect(repository.logs.first.type, '调整积分');
  });

  test('real adjust points calls backend and refreshes ledger', () async {
    final api = _FakeApiClient(
      usersPage: PageResult(
        items: const [
          BackendUserListItem(
            id: '42',
            availablePoints: 88,
            frozenPoints: 0,
            vipStatus: 'NONE',
            orderCount: 0,
            phone: '18888888888',
            nickname: '真实用户',
            status: 'ACTIVE',
            createdAt: '2026-05-20T13:56:55',
          ),
        ],
        page: 1,
        pageSize: 20,
        total: 1,
        hasMore: false,
      ),
      adjustResult: const BackendPoints(
        userId: '42',
        availablePoints: 138,
        frozenPoints: 0,
        updatedAt: '2026-05-25T17:20:00',
      ),
      ledgersPage: const PageResult(
        items: [
          BackendPointLedgerItem(
            id: '1',
            userId: '42',
            phone: '18888888888',
            operation: 'ADJUST_INCREASE',
            direction: 'IN',
            amount: 50,
            reason: '后台补发',
            balanceAfter: 138,
            frozenAfter: 0,
            createdAt: '2026-05-25T17:20:00',
          ),
        ],
        page: 1,
        pageSize: 100,
        total: 1,
        hasMore: false,
      ),
    );
    final repository = AdminRepository(api: api, operator: 'tester');
    await repository.loadUsers();
    final account = repository.pointAccounts.single;

    await repository.adjustPoints(
      account: account,
      mode: '增加积分',
      amount: 50,
      reason: '后台补发',
    );

    expect(api.lastAdjustMode, 'INCREASE');
    expect(account.points, 138);
    expect(repository.users.single.points, 138);
    expect(repository.pointLedgers.single.reason, '后台补发');
  });

  test(
    'real works are loaded from backend and mapped for admin page',
    () async {
      final repository = AdminRepository(
        api: _FakeApiClient(
          usersPage: const PageResult(
            items: [],
            page: 1,
            pageSize: 20,
            total: 0,
            hasMore: false,
          ),
          workOverviewResult: const BackendWorkOverview(
            todayNewWorks: 3,
            todayCreatorCount: 2,
            pendingReviewWorks: 1,
            abnormalWorks: 1,
          ),
          worksPage: PageResult(
            items: [
              BackendWorkListItem(
                id: '88',
                title: '真实作品',
                workType: 'VIDEO',
                status: 'ACTIVE',
                statusLabel: '正常',
                visible: true,
                memberWork: true,
                phone: '18888888888',
                memberStatus: 'ACTIVE',
                user: const BackendWorkUserInfo(
                  userId: '42',
                  phone: '18888888888',
                  nickname: '创作者',
                  memberStatus: 'ACTIVE',
                  accountStatus: 'ACTIVE',
                ),
                createdAt: '2026-05-25T09:12:33',
                updatedAt: '2026-05-25T09:15:00',
              ),
            ],
            page: 1,
            pageSize: 100,
            total: 1,
            hasMore: false,
          ),
        ),
        operator: 'tester',
      );

      final works = await repository.loadWorks(title: '真实');

      expect(repository.workOverview.todayNewWorks, 3);
      expect(works.single.id, '88');
      expect(works.single.title, '真实作品');
      expect(works.single.memberStatus, MemberStatus.active);
      expect(works.single.statusLabel, '正常');
    },
  );

  test('work status action calls backend and writes operation log', () async {
    final api = _FakeApiClient(
      usersPage: const PageResult(
        items: [],
        page: 1,
        pageSize: 20,
        total: 0,
        hasMore: false,
      ),
      actionResult: BackendWorkListItem(
        id: '88',
        title: '真实作品',
        workType: 'VIDEO',
        status: 'HIDDEN',
        statusLabel: '已隐藏',
        visible: false,
        memberWork: false,
        user: const BackendWorkUserInfo(
          userId: '42',
          phone: '18888888888',
          nickname: '创作者',
        ),
      ),
    );
    final repository = AdminRepository(api: api, operator: 'tester');
    final work = WorkItem(
      id: '88',
      coverUrl: null,
      title: '真实作品',
      workType: 'VIDEO',
      user: WorkUserInfo(
        userId: '42',
        phone: '18888888888',
        nickname: '创作者',
        avatarText: '创',
        memberStatus: MemberStatus.none,
        registeredAt: null,
        lastLoginAt: null,
        accountStatus: UserAccountStatus.normal,
      ),
      phone: '18888888888',
      memberStatus: MemberStatus.none,
      memberWork: false,
      status: 'ACTIVE',
      statusLabel: '正常',
      visible: true,
      createdAt: null,
      updatedAt: null,
    );
    repository.works = [work];

    await repository.updateWorkStatus(
      work: work,
      action: 'hide',
      reason: '测试隐藏',
    );

    expect(api.lastWorkAction, 'hide');
    expect(repository.works.single.status, 'HIDDEN');
    expect(repository.logs.first.type, '隐藏作品');
    expect(repository.logs.first.reason, '测试隐藏');
  });

  test('environment is inferred from base url', () {
    expect(
      environmentFromBaseUrl('https://api-prod.example.com'),
      EnvironmentType.prod,
    );
    expect(
      environmentFromBaseUrl('https://test-api.example.com'),
      EnvironmentType.test,
    );
    expect(
      environmentFromBaseUrl('http://localhost:8080'),
      EnvironmentType.dev,
    );
  });

  test('build config keeps localhost as default backend', () {
    expect(AdminBuildConfig.defaultApiBaseUrl, 'http://localhost:8080');
    expect(AdminBuildConfig.environment, isNull);
  });

  test('api success code follows backend contract', () {
    expect(isSuccessApiCode(200), isTrue);
    expect(isSuccessApiCode('200'), isTrue);
    expect(isSuccessApiCode('OK'), isFalse);
    expect(isSuccessApiCode(1), isFalse);
  });

  test('admin sections show common and narrate-specific modules', () {
    final sections = visibleAdminSectionsForAppCode('narrate');

    expect(sections, contains(AdminSection.dashboard));
    expect(sections, contains(AdminSection.users));
    expect(sections, contains(AdminSection.works));
    expect(sections, contains(AdminSection.hotCases));
    expect(sections, isNot(contains(AdminSection.songConfig)));
  });

  test('admin sections show catsinger-specific modules only for catsinger', () {
    final sections = visibleAdminSectionsForAppCode('catsinger');

    expect(sections, contains(AdminSection.dashboard));
    expect(sections, contains(AdminSection.works));
    expect(sections, contains(AdminSection.songConfig));
    expect(sections, isNot(contains(AdminSection.hotCases)));
  });

  test(
    'admin sections hide app-specific modules for catcomic and unknown apps',
    () {
      for (final appCode in ['catcomic', 'unknown']) {
        final sections = visibleAdminSectionsForAppCode(appCode);

        expect(sections, contains(AdminSection.dashboard));
        expect(sections, contains(AdminSection.system));
        expect(sections, isNot(contains(AdminSection.works)));
        expect(sections, isNot(contains(AdminSection.hotCases)));
        expect(sections, isNot(contains(AdminSection.songConfig)));
      }
    },
  );

  test('admin sections show solfeggio catalog and hide old AI modules', () {
    final sections = visibleAdminSectionsForAppCode('solfeggio');

    expect(sections, contains(AdminSection.dashboard));
    expect(sections, contains(AdminSection.users));
    expect(sections, contains(AdminSection.solfeggioCatalog));
    expect(sections, isNot(contains(AdminSection.works)));
    expect(sections, isNot(contains(AdminSection.hotCases)));
    expect(sections, isNot(contains(AdminSection.songConfig)));
    expect(sections, isNot(contains(AdminSection.modelProviders)));
    expect(sections, isNot(contains(AdminSection.aiModels)));
    expect(sections, isNot(contains(AdminSection.pointBilling)));
  });

  test('solfeggio app option label is localized', () {
    const option = AdminAppOption(appCode: 'solfeggio', schema: 'solfeggio');

    expect(option.label, '钢琴视奏');
  });

  test('solfeggio admin models parse and build payloads', () {
    final song = SolfeggioAdminSong.fromJson(const {
      'id': 8,
      'songKey': 'twinkle',
      'title': '小星星',
      'composer': 'Traditional',
      'difficulty': 'EASY',
      'level': 1,
      'requiredLevel': 0,
      'coverUrl': '',
      'copyrightStatus': 'PUBLIC_DOMAIN',
      'copyrightSource': 'Public domain',
      'onlineStatus': 'DRAFT',
      'sortOrder': 2,
    });
    final arrangement = SolfeggioAdminArrangement.fromJson(const {
      'id': 12,
      'songId': 8,
      'arrangementKey': 'twinkle_phone',
      'title': '手机谱',
      'mode': 'PHONE',
      'staffType': 'TREBLE',
      'keySignature': 'C',
      'timeSignature': '4/4',
      'bpm': 80,
      'phoneModeAvailable': true,
      'pianoModeAvailable': false,
      'status': 'PUBLISHED',
      'sheetJson': {'bars': []},
    });

    expect(song.published, isFalse);
    expect(song.toPayload()['title'], '小星星');
    expect(song.toPayload()['copyrightStatus'], 'PUBLIC_DOMAIN');
    expect(arrangement.published, isTrue);
    expect(arrangement.toPayload()['songId'], 8);
    expect(arrangement.toPayload()['sheetJson'], {'bars': []});
  });

  test('hot case models parse editable categories and case fields', () {
    final category = HotCaseCategory.fromJson(const {
      'id': 3,
      'categoryCode': 'comic_drama',
      'categoryName': '漫剧解说',
      'sortOrder': 3,
      'status': 'ACTIVE',
      'hotTab': false,
    });
    final item = HotCaseItem.fromJson(const {
      'id': '12',
      'numericId': 12,
      'categoryId': 3,
      'categoryCode': 'comic_drama',
      'categoryName': '漫剧解说',
      'title': '夜晚的城市街道',
      'description': 'App 首页案例描述',
      'displayLabel': '15:16',
      'coverUrl': '/uploads/home-cases/cover.png',
      'videoUrl': '/uploads/home-cases/videos/demo.mp4',
      'styleName': '快剪快讲',
      'styleApplicableText': '快速抓住好奇心防止划走的视频。',
      'styleExplanationText': '开场密集抛出多个看点与悬念。',
      'relatedWorkId': 88,
      'relatedTemplateId': 'tpl_001',
      'homeRecommended': true,
      'sortOrder': 10,
      'status': 'PUBLISHED',
      'statusLabel': '已上架',
      'usageCount': 7,
      'remark': '运营推荐',
      'createdAt': '2026-05-29T10:00:00',
      'updatedAt': '2026-05-29T10:20:00',
    });

    expect(category.categoryName, '漫剧解说');
    expect(category.enabled, isTrue);
    expect(item.categoryCode, 'comic_drama');
    expect(item.displayLabel, '15:16');
    expect(item.videoUrl, '/uploads/home-cases/videos/demo.mp4');
    expect(item.styleName, '快剪快讲');
    expect(item.published, isTrue);
    expect(item.homeRecommended, isTrue);
    expect(item.usageCount, 7);
  });

  test('hot case api facade supports save action and cover upload', () async {
    final api = _FakeApiClient(
      usersPage: const PageResult(
        items: [],
        page: 1,
        pageSize: 20,
        total: 0,
        hasMore: false,
      ),
      hotCategoriesResult: const [
        HotCaseCategory(
          id: 1,
          categoryCode: 'hot',
          categoryName: '热门',
          sortOrder: 1,
          status: 'ACTIVE',
          hotTab: true,
        ),
      ],
      hotSaveResult: const HotCaseItem(
        id: '12',
        numericId: 12,
        categoryId: 1,
        categoryCode: 'hot',
        categoryName: '热门',
        title: '新案例',
        description: '',
        displayLabel: '15:16',
        coverUrl: '/uploads/home-cases/cover.png',
        videoUrl: '/uploads/home-cases/videos/demo.mp4',
        styleName: '快剪快讲',
        styleApplicableText: '',
        styleExplanationText: '',
        relatedTemplateId: '',
        homeRecommended: true,
        sortOrder: 1,
        status: 'DRAFT',
        statusLabel: '草稿',
        usageCount: 0,
        remark: '',
      ),
      hotUploadResult: const HotCaseUploadResult(
        coverUrl: '/uploads/home-cases/cover.png',
        videoUrl: '/uploads/home-cases/videos/demo.mp4',
        fileName: 'cover.png',
        fileSize: 3,
        contentType: 'image/png',
      ),
    );

    final categories = await api.hotCaseCategories();
    final saved = await api.saveHotCase(
      payload: const {'title': '新案例', 'categoryId': 1, 'status': 'DRAFT'},
    );
    final action = await api.hotCaseAction(id: 12, action: 'publish');
    final uploaded = await api.uploadHotCaseCover(
      bytes: const [1, 2, 3],
      filename: 'cover.png',
    );
    final uploadedVideo = await api.uploadHotCaseVideo(
      bytes: const [1, 2, 3],
      filename: 'demo.mp4',
    );

    expect(categories.single.categoryName, '热门');
    expect(saved.title, '新案例');
    expect(action.id, '12');
    expect(api.lastHotAction, 'publish');
    expect(api.lastHotPayload?['title'], '新案例');
    expect(api.lastUploadFilename, 'cover.png');
    expect(uploaded.coverUrl, '/uploads/home-cases/cover.png');
    expect(api.lastVideoUploadFilename, 'demo.mp4');
    expect(uploadedVideo.videoUrl, '/uploads/home-cases/videos/demo.mp4');
  });

  test('demo redeem code batch creates points-only batch', () async {
    final repository = AdminRepository(
      api: ApiClient(baseUrl: 'http://localhost:8080'),
      operator: 'tester',
      demoMode: true,
    )..ensureSeeded();

    final created = await repository.createRedeemCodeBatch(
      batchName: '测试积分批次',
      productType: 'POINTS',
      rewardPoints: 120,
      membershipDays: null,
      codeCount: 2,
      codePrefix: 'PT',
      perUserLimit: 1,
      totalLimit: 2,
      remark: '测试创建',
    );

    expect(created.productType, 'POINTS');
    expect(created.rewardPoints, 120);
    expect(created.membershipDays, isNull);
    expect(created.generatedCodes, hasLength(2));
    expect(repository.logs.first.type, '创建兑换码批次');
  });

  test('real redeem code batch calls backend facade', () async {
    final api = _FakeApiClient(
      usersPage: const PageResult(
        items: [],
        page: 1,
        pageSize: 20,
        total: 0,
        hasMore: false,
      ),
      redeemBatchResult: const RedeemCodeBatch(
        id: 'R1',
        batchName: '会员体验',
        productType: 'MEMBERSHIP',
        membershipDays: 30,
        codeCount: 1,
        perUserLimit: 1,
        totalLimit: 1,
        redeemedCount: 0,
        status: 'ACTIVE',
        generatedCodes: ['VIPTEST001'],
      ),
    );
    final repository = AdminRepository(api: api, operator: 'tester');

    final created = await repository.createRedeemCodeBatch(
      batchName: '会员体验',
      productType: 'MEMBERSHIP',
      rewardPoints: null,
      membershipDays: 30,
      codeCount: 1,
      codePrefix: 'VIP',
      perUserLimit: 1,
      totalLimit: 1,
      remark: '测试',
    );

    expect(api.lastRedeemPayload?['productType'], 'MEMBERSHIP');
    expect(api.lastRedeemPayload?['membershipDays'], 30);
    expect(api.lastRedeemPayload?.containsKey('rewardPoints'), isFalse);
    expect(created.generatedCodes.single, 'VIPTEST001');
  });

  test('task center rules save through backend facade', () async {
    const rules = TaskCenterRulesConfig(
      enabled: true,
      checkInRewards: [1, 2, 3, 4, 5, 6, 7],
      inviteTaskTitle: '今日邀新',
      inviteTaskDescription: '邀请 2 位好友注册',
      inviteTaskTarget: 2,
      inviteTaskRewardText: '+10/人',
      inviteTaskActionText: '去邀请',
    );
    final api = _FakeApiClient(
      usersPage: const PageResult(
        items: [],
        page: 1,
        pageSize: 20,
        total: 0,
        hasMore: false,
      ),
      taskCenterRulesResult: rules,
    );
    final repository = AdminRepository(api: api, operator: 'tester');

    final loaded = await repository.loadTaskCenterRules();
    final saved = await repository.saveTaskCenterRules(
      loaded.copyWith(enabled: false),
    );

    expect(loaded.inviteTaskTitle, '今日邀新');
    expect(api.lastTaskCenterPayload?['enabled'], isFalse);
    expect(saved.checkInRewards.last, 7);
    expect(repository.logs.first.module, '任务中心');
    expect(repository.logs.first.type, '保存任务规则');
  });

  test('version update policy loads and saves app config', () async {
    const officePolicy = VersionChannelPolicy(
      latestVersionName: '1.2.0',
      latestVersionCode: 120,
      minSupportedVersionCode: 110,
      forceUpdate: false,
      actionType: 'DOWNLOAD_APK',
      downloadUrl: 'https://download.example.com/narrate.apk',
      storeUrl: '',
      title: '发现新版本',
      message: '请下载安装包升级',
      releaseNotes: ['修复问题'],
    );
    final policy = VersionUpdatePolicy.defaults.copyWith(
      enabled: true,
      androidOffice: officePolicy,
    );
    final api = _FakeApiClient(
      usersPage: const PageResult(
        items: [],
        page: 1,
        pageSize: 20,
        total: 0,
        hasMore: false,
      ),
      versionConfigItem: AdminConfigItem(
        configKey: 'app.version_policy',
        configValueJson: policy.toConfigJson(),
        status: 'ACTIVE',
      ),
    );
    final repository = AdminRepository(api: api, operator: 'tester');

    final loaded = await repository.loadVersionUpdatePolicy();
    final saved = await repository.saveVersionUpdatePolicy(
      loaded.copyWith(enabled: false),
    );

    expect(loaded.androidOffice.actionType, 'DOWNLOAD_APK');
    expect(loaded.androidOffice.releaseNotes.single, '修复问题');
    expect(api.lastConfigKey, 'app.version_policy');
    expect(api.lastConfigValueJson, contains('"enabled":false'));
    expect(saved.enabled, isFalse);
    expect(repository.logs.first.module, '版本更新');
  });

  test('real empty user response does not fall back to demo users', () async {
    final repository = AdminRepository(
      api: _FakeApiClient(
        usersPage: const PageResult(
          items: [],
          page: 1,
          pageSize: 20,
          total: 0,
          hasMore: false,
        ),
      ),
      operator: 'tester',
    );

    final users = await repository.loadUsers();

    expect(users, isEmpty);
    expect(repository.members, isEmpty);
    expect(repository.pointAccounts, isEmpty);
  });

  test(
    'real test users and sms debug records are mapped from backend',
    () async {
      const localSms = BackendSmsCodeItem(
        id: 'sms-local',
        phone: '19912345678',
        debugCode: '654321',
        scene: 'LOGIN',
        provider: 'LOCAL_TEST',
        status: 'SENT',
        expiresAt: '2026-06-03T10:05:00',
        requestIp: '127.0.0.1',
        deviceId: 'web-test',
        createdAt: '2026-06-03T10:00:00',
      );
      const hiddenSms = BackendSmsCodeItem(
        id: 'sms-aliyun',
        phone: '18888888888',
        scene: 'LOGIN',
        provider: 'ALIYUN_SMS',
        status: 'SENT',
        createdAt: '2026-06-03T10:01:00',
      );
      const createdUser = BackendTestUserItem(
        id: '9001',
        phone: '19912345678',
        nickname: '测试用户5678',
        status: 'ACTIVE',
        inviteCode: 'ABCD12',
        availablePoints: 0,
        vipStatus: 'NONE',
        createdAt: '2026-06-03T09:59:00',
        latestSms: localSms,
      );
      const deletedUser = BackendTestUserItem(
        id: '9001',
        phone: '19912345678',
        nickname: '测试用户5678',
        status: 'DELETED',
        inviteCode: 'ABCD12',
        availablePoints: 0,
        vipStatus: 'NONE',
        createdAt: '2026-06-03T09:59:00',
        latestSms: localSms,
      );
      const batchDeleteResult = BackendTestUserBatchDeleteResult(
        requestedCount: 1,
        deletedCount: 1,
        deletedUserIds: ['9001'],
      );
      final api = _FakeApiClient(
        usersPage: const PageResult(
          items: [],
          page: 1,
          pageSize: 20,
          total: 0,
          hasMore: false,
        ),
        testUsersPage: const PageResult(
          items: [createdUser],
          page: 1,
          pageSize: 100,
          total: 1,
          hasMore: false,
        ),
        createTestUserResult: createdUser,
        deleteTestUserResult: deletedUser,
        batchDeleteTestUsersResult: batchDeleteResult,
        smsCodesPage: const PageResult(
          items: [localSms, hiddenSms],
          page: 1,
          pageSize: 100,
          total: 2,
          hasMore: false,
        ),
      );
      final repository = AdminRepository(api: api, operator: 'tester');

      final testUsers = await repository.loadTestUsers(force: true);
      expect(testUsers.single.phone, '19912345678');
      expect(testUsers.single.latestSms?.debugCode, '654321');

      final created = await repository.createTestUser();
      expect(created.inviteCode, 'ABCD12');
      expect(repository.testUsers.first.id, '9001');

      final deleted = await repository.deleteTestUser(created);
      expect(deleted.status, 'DELETED');
      expect(repository.testUsers.first.status, 'DELETED');

      final batchDeleted = await repository.batchDeleteTestUsers([deleted]);
      expect(api.lastBatchDeleteUserIds, ['9001']);
      expect(batchDeleted.deletedCount, 1);
      expect(repository.testUsers, isEmpty);

      final records = await repository.loadSmsRecords(phone: '19912345678');
      expect(api.lastSmsPhone, '19912345678');
      expect(records.first.codeVisible, isTrue);
      expect(records.first.code, '654321');
      expect(records.first.channel, '本地测试');
      expect(records.first.status, '已发送');
      expect(records.last.codeVisible, isFalse);
      expect(records.last.code, '******');
      expect(records.last.channel, '阿里云');
    },
  );

  test(
    'real invite agent lookup uses phone and maps invite relations',
    () async {
      final api = _FakeApiClient(
        usersPage: const PageResult(
          items: [],
          page: 1,
          pageSize: 20,
          total: 0,
          hasMore: false,
        ),
        inviteAgentResult: InviteAgentConfig.fromJson(const {
          'userId': '9001',
          'agentLevel': 2,
          'directInviteCount': 1,
          'indirectCommissionEnabled': true,
          'remark': '测试代理',
          'user': {
            'userId': '9001',
            'phone': '19912345678',
            'nickname': '测试用户5678',
            'inviteCode': 'ABCD12',
            'agentLevel': 2,
            'secondLevelEnabled': true,
          },
          'directInvitees': [
            {
              'userId': '9002',
              'phone': '19912345679',
              'nickname': '直邀用户',
              'bindSource': 'APP',
              'boundAt': '2026-06-03T10:00:00',
            },
          ],
          'indirectInvitees': [
            {
              'userId': '9003',
              'phone': '19912345680',
              'nickname': '间邀用户',
              'bindSource': 'APP',
              'boundAt': '2026-06-03T10:05:00',
            },
          ],
        }),
      );
      final repository = AdminRepository(api: api, operator: 'tester');

      final agent = await repository.loadInviteAgent('19912345678');

      expect(api.lastInviteAgentPhone, '19912345678');
      expect(agent.user?.phone, '19912345678');
      expect(agent.indirectCommissionEnabled, isTrue);
      expect(agent.directInvitees.single.userId, '9002');
      expect(agent.indirectInvitees.single.userId, '9003');
    },
  );

  test('members and point accounts are derived from backend users', () async {
    final expiresAt = DateTime.now()
        .add(const Duration(days: 30))
        .toIso8601String();
    final repository = AdminRepository(
      api: _FakeApiClient(
        usersPage: PageResult(
          items: const [
            BackendUserListItem(
              id: '42',
              availablePoints: 88,
              frozenPoints: 0,
              vipStatus: 'ACTIVE',
              orderCount: 2,
              phone: '18888888888',
              nickname: '真实用户',
              status: 'ACTIVE',
              createdAt: '2026-05-20T13:56:55',
            ),
          ],
          page: 1,
          pageSize: 20,
          total: 1,
          hasMore: false,
        ),
        details: {
          '42': BackendUserDetail(
            account: const BackendAccount(
              id: '42',
              phone: '18888888888',
              nickname: '真实用户',
              status: 'ACTIVE',
              createdAt: '2026-05-20T13:56:55',
            ),
            points: const BackendPoints(
              availablePoints: 88,
              frozenPoints: 0,
              updatedAt: '2026-05-20T14:17:04',
            ),
            membership: BackendMembership(
              status: 'ACTIVE',
              entitlementCode: 'VIP',
              startAt: '2026-05-20T13:56:55',
              endAt: expiresAt,
            ),
            stats: const BackendStats(
              orderCount: 2,
              generationCount: 0,
              workCount: 0,
              feedbackCount: 0,
            ),
            recentOrders: const [],
          ),
        },
      ),
      operator: 'tester',
    );

    await repository.loadUsers();

    expect(repository.users.single.id, '42');
    expect(repository.members.single.userId, '42');
    expect(repository.members.single.status, MemberStatus.active);
    expect(repository.pointAccounts.single.userId, '42');
    expect(repository.pointAccounts.single.points, 88);
    expect(repository.pointLedgers, isEmpty);
  });
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient({
    required this.usersPage,
    this.details = const {},
    this.adjustResult,
    this.ledgersPage,
    this.workOverviewResult,
    this.worksPage,
    this.actionResult,
    this.hotCategoriesResult = const [],
    this.hotSaveResult,
    this.hotUploadResult,
    this.redeemBatchResult,
    this.taskCenterRulesResult,
    this.testUsersPage = const PageResult<BackendTestUserItem>(
      items: [],
      page: 1,
      pageSize: 100,
      total: 0,
      hasMore: false,
    ),
    this.createTestUserResult,
    this.deleteTestUserResult,
    this.batchDeleteTestUsersResult,
    this.smsCodesPage = const PageResult<BackendSmsCodeItem>(
      items: [],
      page: 1,
      pageSize: 100,
      total: 0,
      hasMore: false,
    ),
    this.inviteAgentResult,
    this.versionConfigItem,
  }) : super(baseUrl: 'http://localhost:8080');

  final PageResult<BackendUserListItem> usersPage;
  final Map<String, BackendUserDetail> details;
  final BackendPoints? adjustResult;
  final PageResult<BackendPointLedgerItem>? ledgersPage;
  final BackendWorkOverview? workOverviewResult;
  final PageResult<BackendWorkListItem>? worksPage;
  final BackendWorkListItem? actionResult;
  final List<HotCaseCategory> hotCategoriesResult;
  final HotCaseItem? hotSaveResult;
  final HotCaseUploadResult? hotUploadResult;
  final RedeemCodeBatch? redeemBatchResult;
  final TaskCenterRulesConfig? taskCenterRulesResult;
  final PageResult<BackendTestUserItem> testUsersPage;
  final BackendTestUserItem? createTestUserResult;
  final BackendTestUserItem? deleteTestUserResult;
  final BackendTestUserBatchDeleteResult? batchDeleteTestUsersResult;
  final PageResult<BackendSmsCodeItem> smsCodesPage;
  final InviteAgentConfig? inviteAgentResult;
  final AdminConfigItem? versionConfigItem;
  String? lastAdjustMode;
  String? lastWorkAction;
  String? lastHotAction;
  Map<String, Object?>? lastHotPayload;
  String? lastUploadFilename;
  String? lastVideoUploadFilename;
  Map<String, Object?>? lastRedeemPayload;
  Map<String, Object?>? lastTaskCenterPayload;
  String? lastRedeemAction;
  String? lastSmsPhone;
  String? lastInviteAgentPhone;
  List<String>? lastBatchDeleteUserIds;
  String? lastConfigKey;
  String? lastConfigValueJson;

  @override
  Future<PageResult<BackendUserListItem>> users({
    required int page,
    required int pageSize,
    String? keyword,
    String? status,
    String? createdFrom,
    String? createdTo,
  }) async {
    return usersPage;
  }

  @override
  Future<BackendUserDetail> userDetail(String userId) async {
    final detail = details[userId];
    if (detail == null) {
      throw const ApiException('用户详情不存在');
    }
    return detail;
  }

  @override
  Future<PageResult<BackendTestUserItem>> testUsers({
    int page = 1,
    int pageSize = 100,
  }) async {
    return testUsersPage;
  }

  @override
  Future<BackendTestUserItem> createTestUser() async {
    final result = createTestUserResult;
    if (result == null) {
      throw const ApiException('测试用户创建失败');
    }
    return result;
  }

  @override
  Future<BackendTestUserItem> deleteTestUser(String userId) async {
    final result = deleteTestUserResult;
    if (result == null) {
      throw const ApiException('测试用户删除失败');
    }
    return result;
  }

  @override
  Future<BackendTestUserBatchDeleteResult> batchDeleteTestUsers(
    List<String> userIds,
  ) async {
    lastBatchDeleteUserIds = userIds;
    final result = batchDeleteTestUsersResult;
    if (result == null) {
      throw const ApiException('测试用户批量删除失败');
    }
    return result;
  }

  @override
  Future<PageResult<BackendSmsCodeItem>> smsCodes({
    String? phone,
    int page = 1,
    int pageSize = 100,
  }) async {
    lastSmsPhone = phone;
    return smsCodesPage;
  }

  @override
  Future<InviteAgentConfig> inviteAgentByPhone(String phone) async {
    lastInviteAgentPhone = phone;
    final result = inviteAgentResult;
    if (result == null) {
      throw const ApiException('代理配置不存在');
    }
    return result;
  }

  @override
  Future<AdminConfigItem> configDetail(String configKey) async {
    if (configKey == 'app.version_policy') {
      return versionConfigItem ??
          AdminConfigItem(
            configKey: configKey,
            configValueJson: VersionUpdatePolicy.defaults.toConfigJson(),
            status: 'ACTIVE',
          );
    }
    throw ApiException('配置不存在: $configKey');
  }

  @override
  Future<AdminConfigItem> upsertConfig({
    required String configKey,
    required String configValueJson,
    String status = 'ACTIVE',
  }) async {
    lastConfigKey = configKey;
    lastConfigValueJson = configValueJson;
    return AdminConfigItem(
      configKey: configKey,
      configValueJson: configValueJson,
      status: status,
    );
  }

  @override
  Future<TaskCenterRulesConfig> taskCenterRules() async {
    return taskCenterRulesResult ?? TaskCenterRulesConfig.defaults;
  }

  @override
  Future<TaskCenterRulesConfig> updateTaskCenterRules(
    TaskCenterRulesConfig rules,
  ) async {
    lastTaskCenterPayload = rules.toPayload();
    return rules;
  }

  @override
  Future<List<BackendMembershipPlan>> membershipPlans() async {
    return const [];
  }

  @override
  Future<BackendPoints> adjustPoints({
    required String userId,
    required String mode,
    int? amount,
    required String reason,
  }) async {
    lastAdjustMode = mode;
    final result = adjustResult;
    if (result == null) {
      throw const ApiException('调整失败');
    }
    return result;
  }

  @override
  Future<PageResult<BackendPointLedgerItem>> pointLedgers({
    String? userId,
    String? phone,
    int page = 1,
    int pageSize = 100,
  }) async {
    return ledgersPage ??
        const PageResult(
          items: [],
          page: 1,
          pageSize: 100,
          total: 0,
          hasMore: false,
        );
  }

  @override
  Future<BackendWorkOverview> workOverview() async {
    return workOverviewResult ??
        const BackendWorkOverview(
          todayNewWorks: 0,
          todayCreatorCount: 0,
          pendingReviewWorks: 0,
          abnormalWorks: 0,
        );
  }

  @override
  Future<PageResult<BackendWorkListItem>> works({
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
    int page = 1,
    int pageSize = 100,
  }) async {
    return worksPage ??
        const PageResult(
          items: [],
          page: 1,
          pageSize: 100,
          total: 0,
          hasMore: false,
        );
  }

  @override
  Future<BackendWorkDetail> workDetail(String workId) async {
    throw const ApiException('作品详情不存在');
  }

  @override
  Future<BackendWorkUserOverview> workUserOverview(String userId) async {
    throw const ApiException('用户作品概览不存在');
  }

  @override
  Future<BackendWorkListItem> workAction({
    required String workId,
    required String action,
    required String reason,
  }) async {
    lastWorkAction = action;
    final result = actionResult;
    if (result == null) {
      throw const ApiException('作品操作失败');
    }
    return result;
  }

  @override
  Future<List<HotCaseCategory>> hotCaseCategories() async {
    return hotCategoriesResult;
  }

  @override
  Future<HotCaseItem> saveHotCase({
    int? id,
    required Map<String, Object?> payload,
  }) async {
    lastHotPayload = payload;
    final result = hotSaveResult;
    if (result == null) {
      throw const ApiException('热门案例保存失败');
    }
    return result;
  }

  @override
  Future<HotCaseItem> hotCaseAction({
    required int id,
    required String action,
    String? reason,
  }) async {
    lastHotAction = action;
    final result = hotSaveResult;
    if (result == null) {
      throw const ApiException('热门案例操作失败');
    }
    return result;
  }

  @override
  Future<HotCaseUploadResult> uploadHotCaseCover({
    required List<int> bytes,
    required String filename,
  }) async {
    lastUploadFilename = filename;
    final result = hotUploadResult;
    if (result == null) {
      throw const ApiException('封面上传失败');
    }
    return result;
  }

  @override
  Future<HotCaseUploadResult> uploadHotCaseVideo({
    required List<int> bytes,
    required String filename,
  }) async {
    lastVideoUploadFilename = filename;
    final result = hotUploadResult;
    if (result == null) {
      throw const ApiException('视频上传失败');
    }
    return result;
  }

  @override
  Future<PageResult<RedeemCodeBatch>> redeemCodeBatches({
    String? status,
    String? productType,
    int page = 1,
    int pageSize = 100,
  }) async {
    return const PageResult(
      items: [],
      page: 1,
      pageSize: 100,
      total: 0,
      hasMore: false,
    );
  }

  @override
  Future<RedeemCodeBatch> createRedeemCodeBatch({
    required Map<String, Object?> payload,
  }) async {
    lastRedeemPayload = payload;
    final result = redeemBatchResult;
    if (result == null) {
      throw const ApiException('兑换码批次创建失败');
    }
    return result;
  }

  @override
  Future<RedeemCodeBatch> redeemCodeBatchAction({
    required String id,
    required String action,
    required String remark,
  }) async {
    lastRedeemAction = action;
    final result = redeemBatchResult;
    if (result == null) {
      throw const ApiException('兑换码批次操作失败');
    }
    return result;
  }

  @override
  Future<PageResult<RedeemCodeRedemption>> redeemCodeRedemptions({
    String? userId,
    String? code,
    String? productType,
    int page = 1,
    int pageSize = 100,
  }) async {
    return const PageResult(
      items: [],
      page: 1,
      pageSize: 100,
      total: 0,
      hasMore: false,
    );
  }
}
