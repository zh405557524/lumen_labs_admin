import 'package:dio/dio.dart';

import '../models/admin_models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required this.baseUrl, this.token, this.appCode = 'solfeggio'});

  String baseUrl;
  String? token;
  String appCode;

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      responseType: ResponseType.json,
      contentType: Headers.jsonContentType,
    ),
  );

  Future<LoginResult> login({
    required String username,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/auth/login',
      data: {'username': username, 'password': password},
      authenticated: false,
    );
    return LoginResult.fromJson(asMap(data));
  }

  Future<AdminInfo> me() async {
    final data = await _request('GET', '/api/admin/auth/me');
    return AdminInfo.fromJson(asMap(data));
  }

  Future<AdminInfo> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/auth/change-password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
    return AdminInfo.fromJson(asMap(data));
  }

  Future<void> logout() async {
    await _request('POST', '/api/admin/auth/logout');
  }

  Future<PageResult<BackendUserListItem>> users({
    required int page,
    required int pageSize,
    String? keyword,
    String? status,
    String? createdFrom,
    String? createdTo,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/users',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        if (status != null && status.isNotEmpty) 'status': status,
        if (createdFrom != null && createdFrom.isNotEmpty)
          'createdFrom': createdFrom,
        if (createdTo != null && createdTo.isNotEmpty) 'createdTo': createdTo,
      },
    );
    return PageResult.fromJson(asMap(data), BackendUserListItem.fromJson);
  }

  Future<BackendUserDetail> userDetail(String userId) async {
    final data = await _request('GET', '/api/admin/users/$userId');
    return BackendUserDetail.fromJson(asMap(data));
  }

  Future<PageResult<BackendTestUserItem>> testUsers({
    int page = 1,
    int pageSize = 100,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/test-users',
      query: {'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(asMap(data), BackendTestUserItem.fromJson);
  }

  Future<BackendTestUserItem> createTestUser() async {
    final data = await _request('POST', '/api/admin/test-users');
    return BackendTestUserItem.fromJson(asMap(data));
  }

  Future<BackendTestUserItem> deleteTestUser(String userId) async {
    final data = await _request('DELETE', '/api/admin/test-users/$userId');
    return BackendTestUserItem.fromJson(asMap(data));
  }

  Future<BackendTestUserBatchDeleteResult> batchDeleteTestUsers(
    List<String> userIds,
  ) async {
    final data = await _request(
      'POST',
      '/api/admin/test-users/batch-delete',
      data: {'userIds': userIds},
    );
    return BackendTestUserBatchDeleteResult.fromJson(asMap(data));
  }

  Future<PageResult<BackendSmsCodeItem>> smsCodes({
    String? phone,
    int page = 1,
    int pageSize = 100,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/sms-codes',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );
    return PageResult.fromJson(asMap(data), BackendSmsCodeItem.fromJson);
  }

  Future<List<BackendMembershipPlan>> membershipPlans() async {
    final data = await _request(
      'GET',
      '/api/membership/plans',
      authenticated: false,
    );
    return asList(
      data,
    ).map((item) => BackendMembershipPlan.fromJson(asMap(item))).toList();
  }

  Future<BackendPoints> adjustPoints({
    required String userId,
    required String mode,
    int? amount,
    required String reason,
  }) async {
    final payload = <String, Object?>{'mode': mode, 'reason': reason};
    if (amount != null) {
      payload['amount'] = amount;
    }
    final data = await _request(
      'POST',
      '/api/admin/points/accounts/$userId/adjust',
      data: payload,
    );
    return BackendPoints.fromJson(asMap(data));
  }

  Future<PageResult<BackendPointLedgerItem>> pointLedgers({
    String? userId,
    String? phone,
    int page = 1,
    int pageSize = 100,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/points/ledgers',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );
    return PageResult.fromJson(asMap(data), BackendPointLedgerItem.fromJson);
  }

  Future<List<AiModelProvider>> aiModelProviders() async {
    final data = await _request('GET', '/api/admin/model-providers');
    return asList(
      data,
    ).map((item) => AiModelProvider.fromJson(asMap(item))).toList();
  }

  Future<AiModelProvider> saveAiModelProvider({
    required AiModelProvider item,
  }) async {
    final data = await _request(
      item.id.isEmpty ? 'POST' : 'PUT',
      item.id.isEmpty
          ? '/api/admin/model-providers'
          : '/api/admin/model-providers/${item.providerCode}',
      data: item.toPayload(),
    );
    return AiModelProvider.fromJson(asMap(data));
  }

  Future<AiModelProvider> uploadAiModelProviderLogo({
    required String providerCode,
    required List<int> bytes,
    required String filename,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/model-providers/$providerCode/logo',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      }),
    );
    return AiModelProvider.fromJson(asMap(data));
  }

  Future<List<AiModelConfig>> aiModels({String? capabilityType}) async {
    final data = await _request(
      'GET',
      '/api/admin/ai-models',
      query: {
        if (capabilityType != null && capabilityType.isNotEmpty)
          'capabilityType': capabilityType,
      },
    );
    return asList(
      data,
    ).map((item) => AiModelConfig.fromJson(asMap(item))).toList();
  }

  Future<AiModelConfig> saveAiModel({required AiModelConfig item}) async {
    final data = await _request(
      item.id.isEmpty ? 'POST' : 'PUT',
      item.id.isEmpty
          ? '/api/admin/ai-models'
          : '/api/admin/ai-models/${item.id}',
      data: item.toPayload(),
    );
    return AiModelConfig.fromJson(asMap(data));
  }

  Future<PageResult<PointBillingItem>> billingItems({
    int page = 1,
    int pageSize = 100,
    String? keyword,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/points/billing-items',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      },
    );
    return PageResult.fromJson(asMap(data), PointBillingItem.fromJson);
  }

  Future<PointBillingItem> saveBillingItem({
    required PointBillingItem item,
  }) async {
    final data = await _request(
      item.id.isEmpty ? 'POST' : 'PUT',
      item.id.isEmpty
          ? '/api/admin/points/billing-items'
          : '/api/admin/points/billing-items/${item.id}',
      data: item.toPayload(),
    );
    return PointBillingItem.fromJson(asMap(data));
  }

  Future<PointBillingItem> changeBillingItemPrice({
    required PointBillingItem item,
    required int unitPoints,
    required String reason,
  }) async {
    final data = await _request(
      'PATCH',
      '/api/admin/points/billing-items/${item.id}/price',
      data: {
        'unitPoints': unitPoints,
        'expectedPricingVersion': item.pricingVersion,
        'reason': reason,
      },
    );
    return PointBillingItem.fromJson(asMap(data));
  }

  Future<PointBillingItem> changeBillingItemStatus({
    required PointBillingItem item,
    required int status,
  }) async {
    final data = await _request(
      'PATCH',
      '/api/admin/points/billing-items/${item.id}/status',
      data: {'status': status},
    );
    return PointBillingItem.fromJson(asMap(data));
  }

  Future<PageResult<PointBillingBinding>> billingBindings({
    int page = 1,
    int pageSize = 100,
    String? keyword,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/points/billing-bindings',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      },
    );
    return PageResult.fromJson(asMap(data), PointBillingBinding.fromJson);
  }

  Future<PointBillingBinding> saveBillingBinding({
    required PointBillingBinding item,
  }) async {
    final data = await _request(
      item.id.isEmpty ? 'POST' : 'PUT',
      item.id.isEmpty
          ? '/api/admin/points/billing-bindings'
          : '/api/admin/points/billing-bindings/${item.id}',
      data: item.toPayload(),
    );
    return PointBillingBinding.fromJson(asMap(data));
  }

  Future<PageResult<PointChargeOrderSummary>> chargeOrders({
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/points/charge-orders',
      query: {'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(asMap(data), PointChargeOrderSummary.fromJson);
  }

  Future<PointChargeOrderDetail> chargeOrderDetail(String orderNo) async {
    final data = await _request(
      'GET',
      '/api/admin/points/charge-orders/$orderNo',
    );
    return PointChargeOrderDetail.fromJson(asMap(data));
  }

  Future<PointChargeOrderDetail> reconcileChargeBatch(String batchNo) async {
    final data = await _request(
      'POST',
      '/api/admin/points/batches/$batchNo/reconcile',
    );
    return PointChargeOrderDetail.fromJson(asMap(data));
  }

  Future<BackendWorkOverview> workOverview() async {
    final data = await _request('GET', '/api/admin/works/overview');
    return BackendWorkOverview.fromJson(asMap(data));
  }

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
    final query = <String, Object?>{
      'page': page,
      'pageSize': pageSize,
      if (userId != null && userId.isNotEmpty) 'userId': userId,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (nickname != null && nickname.isNotEmpty) 'nickname': nickname,
      if (workId != null && workId.isNotEmpty) 'workId': workId,
      if (title != null && title.isNotEmpty) 'title': title,
      if (workType != null && workType.isNotEmpty) 'workType': workType,
      if (status != null && status.isNotEmpty) 'status': status,
      if (createdFrom != null && createdFrom.isNotEmpty)
        'createdFrom': createdFrom,
      if (createdTo != null && createdTo.isNotEmpty) 'createdTo': createdTo,
    };
    if (memberWork != null) {
      query['memberWork'] = memberWork;
    }
    final data = await _request('GET', '/api/admin/works', query: query);
    return PageResult.fromJson(asMap(data), BackendWorkListItem.fromJson);
  }

  Future<BackendWorkDetail> workDetail(String workId) async {
    final data = await _request('GET', '/api/admin/works/$workId');
    return BackendWorkDetail.fromJson(asMap(data));
  }

  Future<BackendWorkUserOverview> workUserOverview(String userId) async {
    final data = await _request(
      'GET',
      '/api/admin/works/users/$userId/overview',
    );
    return BackendWorkUserOverview.fromJson(asMap(data));
  }

  Future<BackendWorkListItem> workAction({
    required String workId,
    required String action,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/works/$workId/$action',
      data: {'reason': reason},
    );
    return BackendWorkListItem.fromJson(asMap(data));
  }

  Future<HotCaseOverview> hotCaseOverview() async {
    final data = await _request('GET', '/api/admin/home-cases/overview');
    return HotCaseOverview.fromJson(asMap(data));
  }

  Future<List<HotCaseCategory>> hotCaseCategories() async {
    final data = await _request('GET', '/api/admin/home-case-categories');
    return asList(
      data,
    ).map((item) => HotCaseCategory.fromJson(asMap(item))).toList();
  }

  Future<HotCaseCategory> createHotCaseCategory({
    required String name,
    String? code,
    int? sortOrder,
    required String status,
    required bool hotTab,
  }) async {
    final payload = <String, Object?>{
      'categoryName': name,
      'status': status,
      'hotTab': hotTab,
    };
    if (code != null && code.isNotEmpty) {
      payload['categoryCode'] = code;
    }
    if (sortOrder != null) {
      payload['sortOrder'] = sortOrder;
    }
    final data = await _request(
      'POST',
      '/api/admin/home-case-categories',
      data: payload,
    );
    return HotCaseCategory.fromJson(asMap(data));
  }

  Future<HotCaseCategory> updateHotCaseCategory({
    required int id,
    required String name,
    required int sortOrder,
    required String status,
    required bool hotTab,
  }) async {
    final data = await _request(
      'PUT',
      '/api/admin/home-case-categories/$id',
      data: {
        'categoryName': name,
        'sortOrder': sortOrder,
        'status': status,
        'hotTab': hotTab,
      },
    );
    return HotCaseCategory.fromJson(asMap(data));
  }

  Future<PageResult<HotCaseItem>> hotCases({
    String? caseId,
    String? title,
    int? categoryId,
    String? categoryCode,
    String? status,
    bool? homeRecommended,
    String? createdFrom,
    String? createdTo,
    String? updatedFrom,
    String? updatedTo,
    int page = 1,
    int pageSize = 100,
  }) async {
    final query = <String, Object?>{'page': page, 'pageSize': pageSize};
    if (caseId != null && caseId.isNotEmpty) {
      query['caseId'] = caseId;
    }
    if (title != null && title.isNotEmpty) {
      query['title'] = title;
    }
    if (categoryId != null && categoryId > 0) {
      query['categoryId'] = categoryId;
    }
    if (categoryCode != null && categoryCode.isNotEmpty) {
      query['categoryCode'] = categoryCode;
    }
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    if (homeRecommended != null) {
      query['homeRecommended'] = homeRecommended;
    }
    if (createdFrom != null && createdFrom.isNotEmpty) {
      query['createdFrom'] = createdFrom;
    }
    if (createdTo != null && createdTo.isNotEmpty) {
      query['createdTo'] = createdTo;
    }
    if (updatedFrom != null && updatedFrom.isNotEmpty) {
      query['updatedFrom'] = updatedFrom;
    }
    if (updatedTo != null && updatedTo.isNotEmpty) {
      query['updatedTo'] = updatedTo;
    }
    final data = await _request('GET', '/api/admin/home-cases', query: query);
    return PageResult.fromJson(asMap(data), HotCaseItem.fromJson);
  }

  Future<HotCaseItem> saveHotCase({
    int? id,
    required Map<String, Object?> payload,
  }) async {
    final data = await _request(
      id == null ? 'POST' : 'PUT',
      id == null ? '/api/admin/home-cases' : '/api/admin/home-cases/$id',
      data: payload,
    );
    return HotCaseItem.fromJson(asMap(data));
  }

  Future<HotCaseItem> hotCaseAction({
    required int id,
    required String action,
    String? reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/home-cases/$id/$action',
      data: reason == null ? null : {'reason': reason},
    );
    return HotCaseItem.fromJson(asMap(data));
  }

  Future<HotCaseUploadResult> uploadHotCaseCover({
    required List<int> bytes,
    required String filename,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/home-cases/covers',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      }),
    );
    return HotCaseUploadResult.fromJson(asMap(data));
  }

  Future<HotCaseUploadResult> uploadHotCaseVideo({
    required List<int> bytes,
    required String filename,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/home-cases/videos',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      }),
      sendTimeout: const Duration(minutes: 10),
      receiveTimeout: const Duration(minutes: 10),
    );
    return HotCaseUploadResult.fromJson(asMap(data));
  }

  /// 查询后台配置项详情。
  ///
  /// 百度 VOD 音色页通过该接口读取数据库中的 preset.voices，不直接请求百度。
  Future<AdminConfigItem> configDetail(String configKey) async {
    final data = await _request('GET', '/api/admin/configs/$configKey');
    return AdminConfigItem.fromJson(asMap(data));
  }

  /// 保存后台配置项。
  ///
  /// 接口：`PUT /api/admin/configs/{configKey}`；版本更新配置页保存 `app.version_policy` 时调用。
  Future<AdminConfigItem> upsertConfig({
    required String configKey,
    required String configValueJson,
    String status = 'ACTIVE',
  }) async {
    final data = await _request(
      'PUT',
      '/api/admin/configs/$configKey',
      data: {'configValueJson': configValueJson, 'status': status},
    );
    return AdminConfigItem.fromJson(asMap(data));
  }

  /// 手动触发后端从百度获取音色列表。
  ///
  /// 后端会调用百度 /v2/tts/voices 并刷新当前 App schema 的 preset.voices。
  Future<BaiduVodVoiceRefreshSummary> refreshBaiduVodVoices() async {
    final data = await _request(
      'POST',
      '/api/admin/configs/baidu-vod-voices/refresh',
    );
    return BaiduVodVoiceRefreshSummary.fromJson(asMap(data));
  }

  Future<InviteRulesConfig> inviteRules() async {
    final data = await _request('GET', '/api/admin/invite/rules');
    return InviteRulesConfig.fromJson(asMap(data));
  }

  Future<InviteRulesConfig> updateInviteRules(InviteRulesConfig rules) async {
    final data = await _request(
      'PUT',
      '/api/admin/invite/rules',
      data: rules.toPayload(),
    );
    return InviteRulesConfig.fromJson(asMap(data));
  }

  /// 查询后台任务中心规则配置。
  ///
  /// 接口：`GET /api/admin/task-center/rules`；进入任务中心配置页时调用。
  /// 返回任务中心开关、7 天签到奖励和邀请任务展示文案。
  Future<TaskCenterRulesConfig> taskCenterRules() async {
    final data = await _request('GET', '/api/admin/task-center/rules');
    return TaskCenterRulesConfig.fromJson(asMap(data));
  }

  /// 保存后台任务中心规则配置。
  ///
  /// 接口：`PUT /api/admin/task-center/rules`；点击配置页保存按钮时调用。
  /// 返回后端归一化后的最新规则，用于回填页面表单。
  Future<TaskCenterRulesConfig> updateTaskCenterRules(
    TaskCenterRulesConfig rules,
  ) async {
    final data = await _request(
      'PUT',
      '/api/admin/task-center/rules',
      data: rules.toPayload(),
    );
    return TaskCenterRulesConfig.fromJson(asMap(data));
  }

  Future<InviteAgentConfig> inviteAgent(String userId) async {
    final data = await _request('GET', '/api/admin/invite/agents/$userId');
    return InviteAgentConfig.fromJson(asMap(data));
  }

  Future<InviteAgentConfig> inviteAgentByPhone(String phone) async {
    final data = await _request(
      'GET',
      '/api/admin/invite/agents/lookup',
      query: {'phone': phone},
    );
    return InviteAgentConfig.fromJson(asMap(data));
  }

  Future<InviteAgentConfig> updateInviteAgent({
    required String userId,
    required int agentLevel,
    required bool indirectCommissionEnabled,
    required String remark,
  }) async {
    final data = await _request(
      'PUT',
      '/api/admin/invite/agents/$userId',
      data: <String, Object?>{
        'agentLevel': agentLevel,
        'indirectCommissionEnabled': indirectCommissionEnabled,
        'remark': remark,
      },
    );
    return InviteAgentConfig.fromJson(asMap(data));
  }

  Future<PageResult<InviteWithdrawalAdminItem>> inviteWithdrawals({
    String? status,
    String? userId,
    int page = 1,
    int pageSize = 100,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/invite/withdrawals',
      query: <String, Object?>{
        'page': page,
        'pageSize': pageSize,
        if (status != null && status.isNotEmpty) 'status': status,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      },
    );
    return PageResult.fromJson(asMap(data), InviteWithdrawalAdminItem.fromJson);
  }

  Future<InviteWithdrawalAdminItem> inviteWithdrawalAction({
    required String id,
    required String action,
    required String remark,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/invite/withdrawals/$id/$action',
      data: <String, Object?>{'remark': remark},
    );
    return InviteWithdrawalAdminItem.fromJson(asMap(data));
  }

  Future<PageResult<RedeemCodeBatch>> redeemCodeBatches({
    String? status,
    String? productType,
    int page = 1,
    int pageSize = 100,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/redeem-codes',
      query: <String, Object?>{
        'page': page,
        'pageSize': pageSize,
        if (status != null && status.isNotEmpty) 'status': status,
        if (productType != null && productType.isNotEmpty)
          'productType': productType,
      },
    );
    return PageResult.fromJson(asMap(data), RedeemCodeBatch.fromJson);
  }

  Future<RedeemCodeBatch> createRedeemCodeBatch({
    required Map<String, Object?> payload,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/redeem-codes/batches',
      data: payload,
    );
    return RedeemCodeBatch.fromJson(asMap(data));
  }

  Future<RedeemCodeBatch> redeemCodeBatchAction({
    required String id,
    required String action,
    required String remark,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/redeem-codes/batches/$id/$action',
      data: <String, Object?>{'remark': remark},
    );
    return RedeemCodeBatch.fromJson(asMap(data));
  }

  Future<PageResult<RedeemCodeRedemption>> redeemCodeRedemptions({
    String? userId,
    String? code,
    String? productType,
    int page = 1,
    int pageSize = 100,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/redeem-codes/redemptions',
      query: <String, Object?>{
        'page': page,
        'pageSize': pageSize,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (code != null && code.isNotEmpty) 'code': code,
        if (productType != null && productType.isNotEmpty)
          'productType': productType,
      },
    );
    return PageResult.fromJson(asMap(data), RedeemCodeRedemption.fromJson);
  }

  Future<List<AdminAppOption>> adminApps() async {
    final data = await _request('GET', '/api/admin/apps');
    return asList(
      data,
    ).map((item) => AdminAppOption.fromJson(asMap(item))).toList();
  }

  Future<PageResult<SolfeggioAdminSong>> solfeggioSongs({
    int page = 1,
    int pageSize = 20,
    String? keyword,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/solfeggio/songs',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      },
    );
    return PageResult.fromJson(asMap(data), SolfeggioAdminSong.fromJson);
  }

  Future<SolfeggioAdminSong> saveSolfeggioSong(SolfeggioAdminSong song) async {
    final creating = song.id == null;
    final data = await _request(
      creating ? 'POST' : 'PUT',
      creating
          ? '/api/admin/solfeggio/songs'
          : '/api/admin/solfeggio/songs/${song.id}',
      data: song.toPayload(),
    );
    return SolfeggioAdminSong.fromJson(asMap(data));
  }

  Future<SolfeggioPublishResult> publishSolfeggioSong({
    required int songId,
    required bool published,
  }) async {
    final data = await _request(
      'PUT',
      '/api/admin/solfeggio/songs/$songId/publish',
      data: {'published': published},
    );
    return SolfeggioPublishResult.fromJson(asMap(data));
  }

  Future<List<SolfeggioAdminArrangement>> solfeggioArrangements(
    int songId,
  ) async {
    final data = await _request(
      'GET',
      '/api/admin/solfeggio/songs/$songId/arrangements',
    );
    return asList(
      data,
    ).map((item) => SolfeggioAdminArrangement.fromJson(asMap(item))).toList();
  }

  Future<SolfeggioAdminArrangement> saveSolfeggioArrangement(
    SolfeggioAdminArrangement arrangement,
  ) async {
    final creating = arrangement.id == null;
    final data = await _request(
      creating ? 'POST' : 'PUT',
      creating
          ? '/api/admin/solfeggio/arrangements'
          : '/api/admin/solfeggio/arrangements/${arrangement.id}',
      data: arrangement.toPayload(),
    );
    return SolfeggioAdminArrangement.fromJson(asMap(data));
  }

  Future<SolfeggioPublishResult> publishSolfeggioArrangement({
    required int arrangementId,
    required bool published,
  }) async {
    final data = await _request(
      'PUT',
      '/api/admin/solfeggio/arrangements/$arrangementId/publish',
      data: {'published': published},
    );
    return SolfeggioPublishResult.fromJson(asMap(data));
  }

  Future<Map<String, dynamic>> seedSolfeggioDefaultCatalog() async {
    final data = await _request(
      'POST',
      '/api/admin/solfeggio/seed/default-catalog',
    );
    return asMap(data);
  }

  Future<List<AdminSongModelConfig>> songModels() async {
    final data = await _request('GET', '/api/admin/song/models');
    return asList(
      data,
    ).map((item) => AdminSongModelConfig.fromJson(asMap(item))).toList();
  }

  Future<AdminSongModelConfig> saveSongModel(AdminSongModelConfig item) async {
    final creating = item.id.isEmpty;
    final data = await _request(
      creating ? 'POST' : 'PUT',
      creating ? '/api/admin/song/models' : '/api/admin/song/models/${item.id}',
      data: item.toPayload(),
    );
    return AdminSongModelConfig.fromJson(asMap(data));
  }

  Future<List<AdminSongScenarioConfig>> songScenarios() async {
    final data = await _request('GET', '/api/admin/song/scenarios');
    return asList(
      data,
    ).map((item) => AdminSongScenarioConfig.fromJson(asMap(item))).toList();
  }

  Future<AdminSongScenarioConfig> saveSongScenario(
    AdminSongScenarioConfig item,
  ) async {
    final creating = item.id.isEmpty;
    final data = await _request(
      creating ? 'POST' : 'PUT',
      creating
          ? '/api/admin/song/scenarios'
          : '/api/admin/song/scenarios/${item.id}',
      data: item.toPayload(),
    );
    return AdminSongScenarioConfig.fromJson(asMap(data));
  }

  Future<List<AdminSongExampleConfig>> songExamples() async {
    final data = await _request('GET', '/api/admin/song/examples');
    return asList(
      data,
    ).map((item) => AdminSongExampleConfig.fromJson(asMap(item))).toList();
  }

  Future<AdminSongExampleConfig> saveSongExample(
    AdminSongExampleConfig item,
  ) async {
    final creating = item.id.isEmpty;
    final data = await _request(
      creating ? 'POST' : 'PUT',
      creating
          ? '/api/admin/song/examples'
          : '/api/admin/song/examples/${item.id}',
      data: item.toPayload(),
    );
    return AdminSongExampleConfig.fromJson(asMap(data));
  }

  Future<Object?> _request(
    String method,
    String path, {
    Object? data,
    Map<String, Object?>? query,
    bool authenticated = true,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) async {
    _dio.options.baseUrl = baseUrl.trim();
    _dio.options.headers = {
      'X-App-Code': appCode,
      if (authenticated && token != null && token!.isNotEmpty)
        'Authorization': 'Bearer $token',
    };
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: query,
        options: Options(
          method: method,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
        ),
      );
      final body = asMap(response.data);
      final code = body['code'];
      if (!isSuccessApiCode(code)) {
        throw ApiException(
          body['message']?.toString() ?? '请求失败',
          code: code?.toString(),
          statusCode: response.statusCode,
        );
      }
      return body['data'];
    } on ApiException {
      rethrow;
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 413) {
        throw const ApiException(
          '上传文件过大，服务器当前上传大小限制不足。请刷新 Nginx 配置后重试',
          statusCode: 413,
        );
      }
      final body = asMap(error.response?.data);
      throw ApiException(
        body['message']?.toString() ?? error.message ?? '网络异常',
        code: body['code']?.toString(),
        statusCode: statusCode,
      );
    } catch (_) {
      throw const ApiException('请求失败');
    }
  }

  /// 获取用户反馈列表
  Future<PageResult<UserFeedback>> feedbacks({
    required int page,
    required int pageSize,
    String? type,
    String? status,
    String? keyword,
    String? phone,
    DateTime? createdFrom,
    DateTime? createdTo,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/users/feedbackList',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (type != null && type.isNotEmpty) 'type': type,
        if (status != null && status.isNotEmpty) 'status': status,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (createdFrom != null) 'createdFrom': createdFrom.toIso8601String(),
        if (createdTo != null) 'createdTo': createdTo.toIso8601String(),
      },
    );
    return PageResult.fromJson(asMap(data), UserFeedback.fromJson);
  }

  /// 获取反馈详情
  Future<UserFeedback> feedbackDetail(int id) async {
    final data = await _request(
      'GET',
      '/api/admin/users/feedBackOne',
      query: {'id': id},
    );
    return UserFeedback.fromJson(asMap(data));
  }

  /// 更新反馈状态
  Future<int> updateFeedback(UserFeedback feedback) async {
    final data = await _request(
      'POST',
      '/api/admin/users/upFeedBack',
      data: {
        'id': feedback.id,
        'userId': feedback.userId,
        'appCode': feedback.appCode,
        'type': feedback.type.name.toUpperCase(),
        'content': feedback.content,
        'contact': feedback.contact,
        'status': feedback.status.name.toUpperCase(),
        'createdAt': feedback.createdAt,
        'updatedAt': feedback.updatedAt,
      },
    );
    return (data as num?)?.toInt() ?? 0;
  }

  /// 删除反馈
  Future<int> deleteFeedback(int id) async {
    final data = await _request(
      'POST',
      '/api/admin/users/delFeedBack',
      data: {'id': id},
    );
    return (data as num?)?.toInt() ?? 0;
  }
}

bool isSuccessApiCode(Object? code) => code?.toString() == '200';

String readableError(Object error) {
  return error is ApiException ? error.message : '请求失败';
}
