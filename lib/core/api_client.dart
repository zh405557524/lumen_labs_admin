import 'package:dio/dio.dart';

import '../models/admin_models.dart';
import '../models/mv_prompts.dart';
import '../models/piano_soundfont_models.dart';
import '../models/solfeggio_import_models.dart';
import '../models/solfeggio_overview_models.dart';
import '../models/melodeer_models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    this.token,
    this.appCode = 'android_interview',
    HttpClientAdapter? httpClientAdapter,
  }) {
    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
    }
  }

  String baseUrl;
  String? token;
  String appCode;
  void Function()? onUnauthorized;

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

  /// 查询当前 App 的真实首页统计、趋势和异常提醒。
  Future<AdminDashboardOverview> dashboardOverview({
    DateTime? from,
    DateTime? to,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/dashboard/overview',
      query: {
        if (from != null) 'from': _dateOnly(from),
        if (to != null) 'to': _dateOnly(to),
      },
    );
    return AdminDashboardOverview.fromJson(asMap(data));
  }

  Future<AdminUserSummary> userSummary() async {
    final data = await _request('GET', '/api/admin/users/summary');
    return AdminUserSummary.fromJson(asMap(data));
  }

  Future<PageResult<BackendUserListItem>> users({
    required int page,
    required int pageSize,
    String? keyword,
    String? status,
    String? createdFrom,
    String? createdTo,
    String? osType,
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
        // 系统筛选只对钢琴视奏生效（2.11.4）：IOS / ANDROID / UNKNOWN。
        if (osType != null && osType.isNotEmpty) 'osType': osType,
      },
    );
    return PageResult.fromJson(asMap(data), BackendUserListItem.fromJson);
  }

  Future<BackendUserDetail> userDetail(String userId) async {
    final data = await _request('GET', '/api/admin/users/$userId');
    return BackendUserDetail.fromJson(asMap(data));
  }

  /// 冻结或恢复真实用户账号。
  Future<void> changeUserStatus({
    required String userId,
    required String status,
    required String reason,
    required String idempotencyKey,
  }) async {
    await _request(
      'PATCH',
      '/api/admin/users/$userId/status',
      data: {'status': status, 'reason': reason},
      headers: {'Idempotency-Key': idempotencyKey},
    );
  }

  /// 将真实用户置为终态业务软删除。
  Future<void> deleteUser({
    required String userId,
    required String reason,
    required String idempotencyKey,
  }) async {
    await _request(
      'DELETE',
      '/api/admin/users/$userId',
      data: {'reason': reason},
      headers: {'Idempotency-Key': idempotencyKey},
    );
  }

  /// 撤销尚未到期的 Solfeggio 账号注销申请。
  Future<void> cancelUserDeletion({
    required String userId,
    required String reason,
    required String idempotencyKey,
  }) async {
    await _request(
      'POST',
      '/api/admin/users/$userId/delete-request/cancel',
      data: {'reason': reason},
      headers: {'Idempotency-Key': idempotencyKey},
    );
  }

  Future<AdminReviewAccount> reviewAccount() async {
    final data = await _request('GET', '/api/admin/review-account');
    return AdminReviewAccount.fromJson(asMap(data));
  }

  Future<AdminReviewSandboxAccess> reviewSandboxAllUsers() async {
    final data = await _request(
      'GET',
      '/api/admin/review-account/sandbox-all-users',
    );
    return AdminReviewSandboxAccess.fromJson(asMap(data));
  }

  Future<AdminReviewSandboxAccess> changeReviewSandboxAllUsers({
    required bool enabled,
    required String reason,
  }) async {
    final data = await _request(
      'PATCH',
      '/api/admin/review-account/sandbox-all-users',
      data: {'enabled': enabled, 'reason': reason},
    );
    return AdminReviewSandboxAccess.fromJson(asMap(data));
  }

  Future<AdminReviewAccount> changeReviewFrozen({
    required bool frozen,
    required String reason,
  }) async {
    final data = await _request(
      'PATCH',
      '/api/admin/review-account/frozen',
      data: {'frozen': frozen, 'reason': reason},
    );
    return AdminReviewAccount.fromJson(asMap(data));
  }

  Future<AdminReviewAccount> changeReviewSandbox({
    required bool enabled,
    required String reason,
  }) async {
    final data = await _request(
      'PATCH',
      '/api/admin/review-account/sandbox-mode',
      data: {'enabled': enabled, 'reason': reason},
    );
    return AdminReviewAccount.fromJson(asMap(data));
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

  Future<PageResult<AdminMembershipRecord>> memberships({
    int page = 1,
    int pageSize = 20,
    String? keyword,
    String? status,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/memberships',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return PageResult.fromJson(asMap(data), AdminMembershipRecord.fromJson);
  }

  Future<AdminMembershipRecord> adjustMembership({
    required String userId,
    required String action,
    required String reason,
    required String idempotencyKey,
    DateTime? endAt,
  }) async {
    final data = await _request(
      'PATCH',
      '/api/admin/memberships/$userId',
      data: {
        'action': action,
        'reason': reason,
        if (endAt != null) 'endAt': endAt.toIso8601String(),
      },
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return AdminMembershipRecord.fromJson(asMap(data));
  }

  Future<BackendPoints> adjustPoints({
    required String userId,
    required String mode,
    int? amount,
    required String reason,
    String? idempotencyKey,
  }) async {
    final payload = <String, Object?>{'mode': mode, 'reason': reason};
    if (amount != null) {
      payload['amount'] = amount;
    }
    final data = await _request(
      'POST',
      '/api/admin/points/accounts/$userId/adjust',
      data: payload,
      headers: {
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'Idempotency-Key': idempotencyKey,
      },
    );
    return BackendPoints.fromJson(asMap(data));
  }

  Future<PageResult<AdminPointAccountRecord>> pointAccounts({
    int page = 1,
    int pageSize = 20,
    String? userId,
    String? phone,
    String? status,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/points/accounts',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return PageResult.fromJson(asMap(data), AdminPointAccountRecord.fromJson);
  }

  Future<AdminPointAccountRecord> changePointAccountStatus({
    required String userId,
    required String status,
    required String reason,
    required String idempotencyKey,
  }) async {
    final data = await _request(
      'PATCH',
      '/api/admin/points/accounts/$userId/status',
      data: {'status': status, 'reason': reason},
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return AdminPointAccountRecord.fromJson(asMap(data));
  }

  Future<PageResult<AdminPaymentOrderRecord>> adminOrders({
    int page = 1,
    int pageSize = 20,
    String? keyword,
    String? userId,
    String? status,
    String? productType,
    String? channel,
    DateTime? createdFrom,
    DateTime? createdTo,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/orders',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (productType != null && productType.isNotEmpty)
          'productType': productType,
        if (channel != null && channel.isNotEmpty) 'channel': channel,
        if (createdFrom != null) 'createdFrom': createdFrom.toIso8601String(),
        if (createdTo != null) 'createdTo': createdTo.toIso8601String(),
      },
    );
    return PageResult.fromJson(asMap(data), AdminPaymentOrderRecord.fromJson);
  }

  Future<AdminPaymentOrderRecord> adminOrderDetail(String orderNo) async {
    final data = await _request('GET', '/api/admin/orders/$orderNo');
    return AdminPaymentOrderRecord.fromJson(asMap(data));
  }

  Future<PageResult<AdminProductRecord>> adminProducts({
    int page = 1,
    int pageSize = 20,
    String? productType,
    int? status,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/products',
      query: {
        'pageNo': page,
        'pageSize': pageSize,
        if (productType != null && productType.isNotEmpty)
          'productType': productType,
        'status': ?status,
      },
    );
    return PageResult.fromJson(asMap(data), AdminProductRecord.fromJson);
  }

  Future<AdminProductRecord> saveAdminProduct(
    AdminProductRecord product, {
    required bool creating,
  }) async {
    final data = await _request(
      creating ? 'POST' : 'PUT',
      creating ? '/api/admin/products' : '/api/admin/products/${product.id}',
      data: product.toPayload(),
    );
    return AdminProductRecord.fromJson(asMap(data));
  }

  Future<void> disableAdminProducts(List<String> ids) async {
    await _request('DELETE', '/api/admin/products', data: ids);
  }

  Future<void> deleteAdminProduct(String id) async {
    await _request('DELETE', '/api/admin/products/$id');
  }

  Future<PageResult<AdminResourceRecord>> adminResources({
    int page = 1,
    int pageSize = 20,
    String? status,
    String? resourceType,
    String? storageMode,
    String? sourceType,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/resources',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (status != null && status.isNotEmpty) 'status': status,
        if (resourceType != null && resourceType.isNotEmpty)
          'resourceType': resourceType,
        if (storageMode != null && storageMode.isNotEmpty)
          'storageMode': storageMode,
        if (sourceType != null && sourceType.isNotEmpty)
          'sourceType': sourceType,
      },
    );
    return PageResult.fromJson(asMap(data), AdminResourceRecord.fromJson);
  }

  Future<AdminResourceRecord> adminResourceDetail(String resourceId) async {
    final data = await _request('GET', '/api/admin/resources/$resourceId');
    return AdminResourceRecord.fromJson(asMap(data));
  }

  Future<AdminResourceRecord> retryResource(String resourceId) async {
    final data = await _request(
      'POST',
      '/api/admin/resources/$resourceId/retry-oss-upload',
    );
    return AdminResourceRecord.fromJson(asMap(data));
  }

  Future<AdminResourceRecord> deleteResourcePhysical({
    required String resourceId,
    required String password,
    required String reason,
    required String idempotencyKey,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/resources/$resourceId/delete-physical',
      data: {'password': password, 'reason': reason},
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return AdminResourceRecord.fromJson(asMap(data));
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

  /// 查询后台配置项详情。
  ///
  /// 百度 VOD 音色页通过该接口读取数据库中的 preset.voices，不直接请求百度。
  Future<AdminConfigItem> configDetail(String configKey) async {
    final data = await _request('GET', '/api/admin/configs/$configKey');
    return AdminConfigItem.fromJson(asMap(data));
  }

  Future<List<AdminConfigItem>> configs() async {
    final data = await _request('GET', '/api/admin/configs');
    return asList(
      data,
    ).map((item) => AdminConfigItem.fromJson(asMap(item))).toList();
  }

  Future<List<AdminRoleRecord>> roles() async {
    final data = await _request('GET', '/api/admin/roles');
    return asList(
      data,
    ).map((item) => AdminRoleRecord.fromJson(asMap(item))).toList();
  }

  Future<AdminRoleRecord> updateRolePermissions({
    required String roleId,
    required List<String> permissions,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/roles/$roleId/permissions',
      data: {'permissions': permissions},
    );
    return AdminRoleRecord.fromJson(asMap(data));
  }

  Future<PageResult<AdminAuditLogRecord>> auditLogs({
    int page = 1,
    int pageSize = 20,
    String? module,
    String? action,
    String? adminUsername,
    String? targetType,
    String? targetId,
    DateTime? createdFrom,
    DateTime? createdTo,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/audit-logs',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (module != null && module.isNotEmpty) 'module': module,
        if (action != null && action.isNotEmpty) 'action': action,
        if (adminUsername != null && adminUsername.isNotEmpty)
          'adminUsername': adminUsername,
        if (targetType != null && targetType.isNotEmpty)
          'targetType': targetType,
        if (targetId != null && targetId.isNotEmpty) 'targetId': targetId,
        if (createdFrom != null) 'createdFrom': createdFrom.toIso8601String(),
        if (createdTo != null) 'createdTo': createdTo.toIso8601String(),
      },
    );
    return PageResult.fromJson(asMap(data), AdminAuditLogRecord.fromJson);
  }

  Future<OfferHunterDashboard> offerHunterDashboard() async {
    final data = await _request('GET', '/api/admin/offer-hunter/dashboard');
    return OfferHunterDashboard.fromJson(asMap(data));
  }

  Future<List<OfferHunterCategory>> offerHunterCategories() async {
    final data = await _request(
      'GET',
      '/api/admin/offer-hunter/knowledge/categories',
    );
    return asList(
      data,
    ).map((item) => OfferHunterCategory.fromJson(asMap(item))).toList();
  }

  Future<List<OfferHunterPoint>> offerHunterPoints({String? categoryId}) async {
    final data = await _request(
      'GET',
      '/api/admin/offer-hunter/knowledge/points',
      query: {
        if (categoryId != null && categoryId.isNotEmpty)
          'categoryId': categoryId,
      },
    );
    return asList(
      data,
    ).map((item) => OfferHunterPoint.fromJson(asMap(item))).toList();
  }

  Future<OfferHunterPoint> offerHunterPointDetail(String pointId) async {
    final data = await _request(
      'GET',
      '/api/admin/offer-hunter/knowledge/points/$pointId',
    );
    return OfferHunterPoint.fromJson(asMap(data));
  }

  Future<OfferHunterPoint> saveOfferHunterPoint({
    required Map<String, Object?> payload,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/offer-hunter/knowledge/points',
      data: payload,
    );
    final saved = OfferHunterPoint.fromJson(asMap(data));
    return offerHunterPointDetail(saved.pointId);
  }

  Future<void> publishOfferHunterPoint({
    required String pointId,
    required bool published,
  }) async {
    await _request(
      'PUT',
      '/api/admin/offer-hunter/knowledge/points/$pointId/publish',
      query: {'published': published},
    );
  }

  Future<List<OfferHunterQuestion>> offerHunterQuestions({
    String? categoryId,
    String? pointId,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/offer-hunter/questions',
      query: {
        if (categoryId != null && categoryId.isNotEmpty)
          'categoryId': categoryId,
        if (pointId != null && pointId.isNotEmpty) 'pointId': pointId,
      },
    );
    return asList(
      data,
    ).map((item) => OfferHunterQuestion.fromJson(asMap(item))).toList();
  }

  Future<OfferHunterQuestion> saveOfferHunterQuestion({
    required Map<String, Object?> payload,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/offer-hunter/questions',
      data: payload,
    );
    return OfferHunterQuestion.fromJson(asMap(data));
  }

  Future<void> publishOfferHunterQuestion({
    required String questionId,
    required bool published,
  }) async {
    await _request(
      'PUT',
      '/api/admin/offer-hunter/questions/$questionId/publish',
      query: {'published': published},
    );
  }

  Future<void> seedOfferHunterDefaultContent() async {
    await _request('POST', '/api/admin/offer-hunter/seed/default-content');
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
    String? difficulty,
    int? level,
    String? onlineStatus,
    String? copyrightStatus,
  }) async {
    final query = <String, Object?>{
      'page': page,
      'pageSize': pageSize,
      if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      if (difficulty != null && difficulty.isNotEmpty) 'difficulty': difficulty,
      if (onlineStatus != null && onlineStatus.isNotEmpty)
        'onlineStatus': onlineStatus,
      if (copyrightStatus != null && copyrightStatus.isNotEmpty)
        'copyrightStatus': copyrightStatus,
    };
    if (level != null) query['level'] = level;
    final data = await _request(
      'GET',
      '/api/admin/solfeggio/songs',
      query: query,
    );
    return PageResult.fromJson(asMap(data), SolfeggioAdminSong.fromJson);
  }

  /// 导入状态条：`GET /api/admin/solfeggio/score-imports/summary`（2.11.1），
  /// AD-01 打开和每 60 秒刷新时调用。
  Future<SolfeggioImportSummary> solfeggioImportSummary() async {
    final data = await _request(
      'GET',
      '/api/admin/solfeggio/score-imports/summary',
    );
    return SolfeggioImportSummary.fromJson(asMap(data));
  }

  /// 导入任务列表：`GET /api/admin/solfeggio/score-imports`（2.11.2），
  /// 按创建时间倒序分页；`filter` 取值外或 `pageSize` 超范围返回 -400。
  Future<PageResult<SolfeggioImportTaskItem>> solfeggioImportTasks({
    SolfeggioImportFilter filter = SolfeggioImportFilter.all,
    String? userId,
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/solfeggio/score-imports',
      query: {
        'filter': filter.apiValue,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return PageResult.fromJson(asMap(data), SolfeggioImportTaskItem.fromJson);
  }

  /// 数据概览：`GET /api/admin/solfeggio/overview`（2.11.3），AD-02 进页和切换区间时调用；
  /// `range` 取值外返回 -400“区间无效”。
  Future<SolfeggioOverview> solfeggioOverview(
    SolfeggioOverviewRange range,
  ) async {
    final data = await _request(
      'GET',
      '/api/admin/solfeggio/overview',
      query: {'range': range.apiValue},
    );
    return SolfeggioOverview.fromJson(asMap(data), requested: range);
  }

  Future<SolfeggioCatalogSummary> solfeggioCatalogSummary() async {
    final data = await _request('GET', '/api/admin/solfeggio/summary');
    return SolfeggioCatalogSummary.fromJson(asMap(data));
  }

  Future<SolfeggioPublishCheck> solfeggioSongPublishCheck(int songId) async {
    final data = await _request(
      'GET',
      '/api/admin/solfeggio/songs/$songId/publish-check',
    );
    return SolfeggioPublishCheck.fromJson(asMap(data));
  }

  Future<SolfeggioPublishCheck> validateSolfeggioArrangement(
    SolfeggioAdminArrangement arrangement,
  ) async {
    final data = await _request(
      'POST',
      '/api/admin/solfeggio/arrangements/validate',
      data: arrangement.toPayload(),
    );
    return SolfeggioPublishCheck.fromJson(asMap(data));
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

  Future<PianoSoundfontUploadTicket> preparePianoSoundfontUpload({
    required String filename,
    required String contentType,
    required int sizeBytes,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/solfeggio/soundfonts/uploads/prepare',
      data: {
        'filename': filename,
        'contentType': contentType,
        'sizeBytes': sizeBytes,
      },
    );
    return PianoSoundfontUploadTicket.fromJson(asMap(data));
  }

  Future<PianoSoundfontRelease> completePianoSoundfontUpload(int id) async {
    final data = await _request(
      'POST',
      '/api/admin/solfeggio/soundfonts/$id/upload-complete',
    );
    return PianoSoundfontRelease.fromJson(asMap(data));
  }

  Future<PianoSoundfontRelease> failPianoSoundfontUpload({
    required int id,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/solfeggio/soundfonts/$id/upload-failed',
      data: {'reason': reason},
    );
    return PianoSoundfontRelease.fromJson(asMap(data));
  }

  Future<List<PianoSoundfontRelease>> pianoSoundfonts() async {
    final data = await _request('GET', '/api/admin/solfeggio/soundfonts');
    return asList(
      data,
    ).map((item) => PianoSoundfontRelease.fromJson(asMap(item))).toList();
  }

  Future<PianoSoundfontRelease> publishPianoSoundfont({
    required int id,
    required String reason,
    required String idempotencyKey,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/solfeggio/soundfonts/$id/publish',
      data: {'reason': reason},
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return PianoSoundfontRelease.fromJson(asMap(data));
  }

  // ---------- 小鹿写歌（/api/admin/song/**，只在当前 App 是 melodeer 时可用） ----------

  /// 小鹿写歌任务列表：`GET /api/admin/song/generations`。时间筛选传 UTC。
  Future<PageResult<MelodeerTaskItem>> melodeerTasks({
    required int page,
    required int pageSize,
    String? taskId,
    String? userId,
    String? status,
    String? mode,
    String? failureCategory,
    DateTime? createdFrom,
    DateTime? createdTo,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/song/generations',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (taskId != null && taskId.isNotEmpty) 'taskId': taskId,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (mode != null && mode.isNotEmpty) 'mode': mode,
        if (failureCategory != null && failureCategory.isNotEmpty)
          'failureCategory': failureCategory,
        if (createdFrom != null) 'createdFrom': _utcIso(createdFrom),
        if (createdTo != null) 'createdTo': _utcIso(createdTo),
      },
    );
    return PageResult.fromJson(asMap(data), MelodeerTaskItem.fromJson);
  }

  /// 小鹿写歌任务详情：`GET /api/admin/song/generations/{id}`。
  Future<MelodeerTaskDetail> melodeerTaskDetail(String id) async {
    final data = await _request('GET', '/api/admin/song/generations/$id');
    return MelodeerTaskDetail.fromJson(asMap(data));
  }

  /// 小鹿写歌任务诊断：`GET /api/admin/song/generations/{id}/workflow`。
  Future<MelodeerWorkflow> melodeerTaskWorkflow(String id) async {
    final data = await _request(
      'GET',
      '/api/admin/song/generations/$id/workflow',
    );
    return MelodeerWorkflow.fromJson(asMap(data));
  }

  /// 人工终止任务：`POST /api/admin/song/generations/{id}/terminate`，返回终止后的详情。
  Future<MelodeerTaskDetail> terminateMelodeerTask({
    required String id,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/song/generations/$id/terminate',
      data: {'reason': reason},
    );
    return MelodeerTaskDetail.fromJson(asMap(data));
  }

  /// 小鹿写歌作品列表：`GET /api/admin/song/works`（含用户已删除的）。
  Future<PageResult<MelodeerWorkItem>> melodeerWorks({
    required int page,
    required int pageSize,
    String? workId,
    String? userId,
    String? songType,
    String? reviewStatus,
    bool? disabled,
    DateTime? createdFrom,
    DateTime? createdTo,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/song/works',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (workId != null && workId.isNotEmpty) 'workId': workId,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (songType != null && songType.isNotEmpty) 'songType': songType,
        if (reviewStatus != null && reviewStatus.isNotEmpty)
          'reviewStatus': reviewStatus,
        'disabled': ?disabled,
        if (createdFrom != null) 'createdFrom': _utcIso(createdFrom),
        if (createdTo != null) 'createdTo': _utcIso(createdTo),
      },
    );
    return PageResult.fromJson(asMap(data), MelodeerWorkItem.fromJson);
  }

  /// 小鹿写歌作品详情：`GET /api/admin/song/works/{id}`。
  Future<MelodeerWorkDetail> melodeerWorkDetail(String id) async {
    final data = await _request('GET', '/api/admin/song/works/$id');
    return MelodeerWorkDetail.fromJson(asMap(data));
  }

  /// 整首审核：`POST /api/admin/song/works/{id}/review`，action 为 APPROVE / REJECT / RESTORE。
  Future<MelodeerReviewResult> reviewMelodeerWork({
    required String workId,
    required String action,
    String? reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/song/works/$workId/review',
      data: {'action': action, 'reason': ?reason},
    );
    return MelodeerReviewResult.fromJson(asMap(data));
  }

  /// 单个版本审核：`POST /api/admin/song/works/{id}/tracks/{trackId}/review`，action 为 REJECT / RESTORE。
  Future<MelodeerReviewResult> reviewMelodeerTrack({
    required String workId,
    required String trackId,
    required String action,
    String? reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/song/works/$workId/tracks/$trackId/review',
      data: {'action': action, 'reason': ?reason},
    );
    return MelodeerReviewResult.fromJson(asMap(data));
  }

  /// 后台试听地址（10 分钟有效）：`POST /api/admin/song/works/{id}/play-url`。
  Future<String> melodeerPlayUrl({
    required String workId,
    required String trackId,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/song/works/$workId/play-url',
      data: {'trackId': int.tryParse(trackId) ?? trackId},
    );
    return '${asMap(data)['url'] ?? ''}';
  }

  /// 读创作选项：`GET /api/admin/song/generation-options`。
  Future<MelodeerConfigValue> melodeerGenerationOptions() async {
    final data = await _request('GET', '/api/admin/song/generation-options');
    return MelodeerConfigValue.fromJson(asMap(data));
  }

  /// 保存创作选项：`PUT /api/admin/song/generation-options`，请求体是整份配置。
  Future<MelodeerConfigValue> saveMelodeerGenerationOptions(
    Map<String, dynamic> value,
  ) async {
    final data = await _request(
      'PUT',
      '/api/admin/song/generation-options',
      data: value,
    );
    return MelodeerConfigValue.fromJson(asMap(data));
  }

  /// 读灵感示例：`GET /api/admin/song/inspirations`。
  Future<MelodeerConfigValue> melodeerInspirations() async {
    final data = await _request('GET', '/api/admin/song/inspirations');
    return MelodeerConfigValue.fromJson(asMap(data));
  }

  /// 保存灵感示例：`POST /api/admin/song/inspirations`，按语言分的对象，可带 `batchSize`（每批几条，1～10）。
  /// 后端丢掉空白条目；某条超过灵感字数上限时报错并写明哪种语言第几条。
  Future<MelodeerConfigValue> saveMelodeerInspirations(
    Map<String, dynamic> value,
  ) async {
    final data = await _request(
      'POST',
      '/api/admin/song/inspirations',
      data: value,
    );
    return MelodeerConfigValue.fromJson(asMap(data));
  }

  /// 读情景写歌配置：`GET /api/admin/song/scenarios`（整份，没配时 value 为空）。
  Future<MelodeerConfigValue> melodeerScenarios() async {
    final data = await _request('GET', '/api/admin/song/scenarios');
    return MelodeerConfigValue.fromJson(asMap(data));
  }

  /// 整份保存情景写歌配置：`PUT /api/admin/song/scenarios`；不过时后端文案写明哪个场景、题、卡片、语言。
  Future<MelodeerConfigValue> saveMelodeerScenarios(
    Map<String, dynamic> value,
  ) async {
    final data = await _request(
      'PUT',
      '/api/admin/song/scenarios',
      data: value,
    );
    return MelodeerConfigValue.fromJson(asMap(data));
  }

  /// 读 MV 配置、提示词，以及当前 MV 价格、计费项当前价、出视频场景的模型（只读）：`GET /api/admin/song/mv-settings`。
  Future<MelodeerMvSettingsValue> melodeerMvSettings() async {
    final data = await _request('GET', '/api/admin/song/mv-settings');
    return MelodeerMvSettingsValue.fromJson(asMap(data));
  }

  /// PUT /api/admin/song/mv-settings/parameters 只保存配置页参数。
  Future<MelodeerMvSettingsValue> saveMelodeerMvSettings({
    required Map<String, dynamic> settings,
  }) async {
    final data = await _request(
      'PUT',
      '/api/admin/song/mv-settings/parameters',
      data: settings,
    );
    return MelodeerMvSettingsValue.fromJson(asMap(data));
  }

  /// GET /api/admin/song/mv-prompts 读取目录、已发布模板及历史版本。
  Future<MvPromptSet> mvPrompts() async => MvPromptSet.fromJson(
    asMap(await _request('GET', '/api/admin/song/mv-prompts')),
  );

  /// PUT /api/admin/song/mv-prompts 发布单个模板，传空值表示恢复默认。
  Future<MvPromptSet> publishMvPrompt(
    String key,
    String revision,
    String? template,
  ) async => MvPromptSet.fromJson(
    asMap(
      await _request(
        'PUT',
        '/api/admin/song/mv-prompts',
        data: {
          'key': key,
          'revision': revision,
          'template': template,
          'reset': template == null,
        },
      ),
    ),
  );

  /// MV 列表：`GET /api/admin/song/mvs`（含用户删了的，按创建时间倒序）。
  Future<PageResult<MelodeerMvItem>> melodeerMvs({
    required int page,
    required int pageSize,
    String? mvId,
    String? userId,
    String? workId,
    String? status,
  }) async {
    final data = await _request(
      'GET',
      '/api/admin/song/mvs',
      query: {
        'page': page,
        'pageSize': pageSize,
        if (mvId != null && mvId.isNotEmpty) 'mvId': mvId,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (workId != null && workId.isNotEmpty) 'workId': workId,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return PageResult.fromJson(asMap(data), MelodeerMvItem.fromJson);
  }

  /// MV 详情：`GET /api/admin/song/mvs/{id}`。
  Future<MelodeerMvDetail> melodeerMvDetail(String id) async {
    final data = await _request('GET', '/api/admin/song/mvs/$id');
    return MelodeerMvDetail.fromJson(asMap(data));
  }

  /// 试看某次出的图或视频（10 分钟有效）：`POST /api/admin/song/mvs/{id}/media-url`。
  Future<String> melodeerMvMediaUrl({
    required String id,
    required String generationId,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/song/mvs/$id/media-url',
      data: {'generationId': generationId},
    );
    return '${asMap(data)['url'] ?? ''}';
  }

  /// 判某段不通过（整条 MV 下架、所有积分退回）：`POST /api/admin/song/mvs/{id}/segments/{segmentNo}/reject`，返回判完后的详情。
  Future<MelodeerMvDetail> rejectMelodeerMvSegment({
    required String id,
    required int segmentNo,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/song/mvs/$id/segments/$segmentNo/reject',
      data: {'reason': reason},
    );
    return MelodeerMvDetail.fromJson(asMap(data));
  }

  /// 人工终止 MV（没完成的全额退回，后端算钱）：`POST /api/admin/song/mvs/{id}/terminate`。
  Future<MelodeerMvDetail> terminateMelodeerMv({
    required String id,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/song/mvs/$id/terminate',
      data: {'reason': reason},
    );
    return MelodeerMvDetail.fromJson(asMap(data));
  }

  /// 读参数设置：`GET /api/admin/song/settings`。
  Future<MelodeerSettings> melodeerSettings() async {
    final data = await _request('GET', '/api/admin/song/settings');
    return MelodeerSettings.fromJson(asMap(data));
  }

  /// 保存参数设置：`PUT /api/admin/song/settings`。
  Future<MelodeerSettings> saveMelodeerSettings(
    MelodeerSettings settings,
  ) async {
    final data = await _request(
      'PUT',
      '/api/admin/song/settings',
      data: settings.toJson(),
    );
    return MelodeerSettings.fromJson(asMap(data));
  }

  /// 读审核开关：`GET /api/admin/song/moderation-policy`。
  Future<MelodeerModerationPolicy> melodeerModerationPolicy() async {
    final data = await _request('GET', '/api/admin/song/moderation-policy');
    return MelodeerModerationPolicy.fromJson(asMap(data));
  }

  /// 保存审核开关：`PUT /api/admin/song/moderation-policy`，只影响之后新建的任务。
  Future<MelodeerModerationPolicy> saveMelodeerModerationPolicy(
    MelodeerModerationPolicy policy,
  ) async {
    final data = await _request(
      'PUT',
      '/api/admin/song/moderation-policy',
      data: policy.toJson(),
    );
    return MelodeerModerationPolicy.fromJson(asMap(data));
  }

  /// 本地时间转成后端要的 UTC ISO 字符串（不带时区后缀）。
  String _utcIso(DateTime value) {
    final utc = value.toUtc().toIso8601String();
    return utc.endsWith('Z') ? utc.substring(0, utc.length - 1) : utc;
  }

  Future<Object?> _request(
    String method,
    String path, {
    Object? data,
    Map<String, Object?>? query,
    bool authenticated = true,
    Duration? sendTimeout,
    Duration? receiveTimeout,
    Map<String, Object?>? headers,
  }) async {
    _dio.options.baseUrl = baseUrl.trim();
    _dio.options.headers = {
      'X-App-Code': appCode,
      if (authenticated && token != null && token!.isNotEmpty)
        'Authorization': 'Bearer $token',
      ...?headers,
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
      if (authenticated && statusCode == 401) {
        token = null;
        onUnauthorized?.call();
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

  String _dateOnly(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-${two(value.month)}-${two(value.day)}';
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
        'type': feedback.type.code,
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
