import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../models/admin_models.dart';
import '../models/mv_prompts.dart';
import '../models/piano_soundfont_models.dart';
import '../models/solfeggio_import_models.dart';
import '../models/solfeggio_overview_models.dart';

/// 管理端页面共享的真实数据仓储。
///
/// 仓储不生成本地业务数据；切换 App 时会清空所有 App 级缓存，后续请求
/// 统一由 [ApiClient] 携带新的 `X-App-Code` 重新加载。
class AdminRepository extends ChangeNotifier {
  AdminRepository({required this.api, required this.operator})
    : selectedAppCode = api.appCode;

  static const supportedAppCodes = <String>{
    'android_interview',
    'zhixingli',
    'solfeggio',
    'melodeer',
  };

  /// 读取小鹿写歌提示词管理页。
  Future<MvPromptSet> mvPrompts() => api.mvPrompts();

  /// 发布或恢复单个模板，返回最新版本。
  Future<MvPromptSet> publishMvPrompt(
    String key,
    String revision,
    String? template,
  ) => api.publishMvPrompt(key, revision, template);

  final ApiClient api;
  final String operator;
  String selectedAppCode;
  int _idempotencySequence = 0;
  final Map<String, String> _pendingIdempotencyKeys = {};

  bool get isSuperAdmin => operator == 'admin';

  Future<AdminReviewSandboxAccess> reviewSandboxAllUsers() =>
      api.reviewSandboxAllUsers();

  Future<AdminReviewSandboxAccess> changeReviewSandboxAllUsers({
    required bool enabled,
    required String reason,
  }) => api.changeReviewSandboxAllUsers(enabled: enabled, reason: reason);

  List<AdminAppOption> appOptions = [];
  String? appOptionsError;
  bool appOptionsLoading = false;

  List<AiModelProvider> aiModelProviders = [];
  List<AiModelConfig> aiModels = [];
  List<PointBillingItem> billingItems = [];
  List<PointBillingBinding> billingBindings = [];
  List<PointChargeOrderSummary> chargeOrders = [];

  List<SolfeggioAdminSong> solfeggioSongs = [];
  Map<int, List<SolfeggioAdminArrangement>> solfeggioArrangements = {};
  String? solfeggioCatalogError;
  bool solfeggioCatalogLoading = false;
  List<PianoSoundfontRelease> pianoSoundfonts = [];

  InviteRulesConfig inviteRules = InviteRulesConfig.defaults;
  List<InviteWithdrawalAdminItem> inviteWithdrawals = [];
  String? inviteDataError;
  bool inviteDataLoading = false;

  TaskCenterRulesConfig taskCenterRules = TaskCenterRulesConfig.defaults;
  String? taskCenterDataError;
  bool taskCenterDataLoading = false;

  VersionUpdatePolicy versionUpdatePolicy = VersionUpdatePolicy.defaults;
  String? versionUpdateDataError;
  bool versionUpdateDataLoading = false;

  List<RedeemCodeBatch> redeemCodeBatches = [];
  List<RedeemCodeRedemption> redeemCodeRedemptions = [];
  String? redeemCodeDataError;
  bool redeemCodeDataLoading = false;

  List<SmsRecord> smsRecords = [];
  String? smsDataError;
  bool smsDataLoading = false;

  List<UserFeedback> feedbacks = [];
  bool feedbackDataLoaded = false;
  bool feedbackDataLoading = false;
  String? feedbackDataError;

  String newIdempotencyKey(String action) {
    _idempotencySequence += 1;
    return '$action-$selectedAppCode-$operator-'
        '${DateTime.now().microsecondsSinceEpoch}-$_idempotencySequence';
  }

  /// 同一请求失败后重试时复用原幂等键；请求成功后由页面显式完成并清除。
  String idempotencyKeyFor(String requestSignature) {
    return _pendingIdempotencyKeys.putIfAbsent(
      requestSignature,
      () => newIdempotencyKey(requestSignature.split(':').first),
    );
  }

  void completeIdempotency(String requestSignature) {
    _pendingIdempotencyKeys.remove(requestSignature);
  }

  Future<List<AdminAppOption>> loadAppOptions({bool force = false}) async {
    if (!force && appOptions.isNotEmpty && appOptionsError == null) {
      return appOptions;
    }
    appOptionsLoading = true;
    appOptionsError = null;
    notifyListeners();
    try {
      appOptions = (await api.adminApps())
          .where((item) => supportedAppCodes.contains(item.appCode))
          .toList();
      if (appOptions.isEmpty) {
        throw const ApiException('服务端未返回可管理的 App');
      }
      if (!appOptions.any((item) => item.appCode == selectedAppCode)) {
        final fallback = appOptions.firstWhere(
          (item) => item.defaultFlag,
          orElse: () => appOptions.first,
        );
        switchAppCode(fallback.appCode, notify: false);
      }
      return appOptions;
    } catch (error) {
      appOptionsError = readableError(error);
      rethrow;
    } finally {
      appOptionsLoading = false;
      notifyListeners();
    }
  }

  void switchAppCode(String appCode, {bool notify = true}) {
    final normalized = appCode.trim();
    if (normalized.isEmpty || normalized == selectedAppCode) return;
    if (!supportedAppCodes.contains(normalized)) {
      throw ArgumentError.value(appCode, 'appCode', '不支持的 App');
    }
    selectedAppCode = normalized;
    api.appCode = normalized;
    _clearAppScopedData();
    if (notify) notifyListeners();
  }

  void _clearAppScopedData() {
    _pendingIdempotencyKeys.clear();
    aiModelProviders = [];
    aiModels = [];
    billingItems = [];
    billingBindings = [];
    chargeOrders = [];
    solfeggioSongs = [];
    solfeggioArrangements = {};
    solfeggioCatalogError = null;
    inviteWithdrawals = [];
    inviteDataError = null;
    redeemCodeBatches = [];
    redeemCodeRedemptions = [];
    redeemCodeDataError = null;
    smsRecords = [];
    smsDataError = null;
    feedbacks = [];
    feedbackDataLoaded = false;
    feedbackDataError = null;
    taskCenterDataError = null;
    versionUpdateDataError = null;
  }

  Future<List<AiModelProvider>> loadAiModelProviders() async {
    aiModelProviders = await api.aiModelProviders();
    notifyListeners();
    return aiModelProviders;
  }

  Future<AiModelProvider> saveAiModelProvider(AiModelProvider item) async {
    final saved = await api.saveAiModelProvider(item: item);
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
    aiModels = await api.aiModels(capabilityType: capabilityType);
    notifyListeners();
    return aiModels;
  }

  /// AI 模型表单的业务场景选项：已加载的计费项编码 + 已有模型的场景编码，
  /// 再加上正在编辑的场景（保证回显），去重后按编码排序。
  List<AiModelSceneOption> aiModelSceneOptions({String current = ''}) {
    final names = <String, String>{};
    void add(String code, [String name = '']) {
      final key = code.trim();
      if (key.isEmpty) return;
      final existing = names[key];
      if (existing == null || existing.isEmpty) names[key] = name.trim();
    }

    for (final item in billingItems) {
      add(item.itemCode, item.itemName);
    }
    for (final model in aiModels) {
      add(model.sceneCode);
    }
    add(current);
    final codes = names.keys.toList()..sort();
    return [
      for (final code in codes)
        AiModelSceneOption(code: code, name: names[code] ?? ''),
    ];
  }

  Future<AiModelConfig> saveAiModel(AiModelConfig item) async {
    final saved = await api.saveAiModel(item: item);
    await loadAiModels();
    return saved;
  }

  Future<List<PointBillingItem>> loadBillingItems() async {
    billingItems = (await api.billingItems()).items;
    notifyListeners();
    return billingItems;
  }

  Future<PointBillingItem> saveBillingItem(PointBillingItem item) async {
    final saved = await api.saveBillingItem(item: item);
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
    billingBindings = (await api.billingBindings()).items;
    notifyListeners();
    return billingBindings;
  }

  Future<PointBillingBinding> saveBillingBinding(
    PointBillingBinding item,
  ) async {
    final saved = await api.saveBillingBinding(item: item);
    await loadBillingBindings();
    return saved;
  }

  Future<List<PointChargeOrderSummary>> loadChargeOrders() async {
    chargeOrders = (await api.chargeOrders()).items;
    notifyListeners();
    return chargeOrders;
  }

  Future<PointChargeOrderDetail> chargeOrderDetail(String orderNo) =>
      api.chargeOrderDetail(orderNo);

  Future<PointChargeOrderDetail> reconcileChargeBatch(String batchNo) =>
      api.reconcileChargeBatch(batchNo);

  /// 读取钢琴视奏导入状态条（2.11.1），不缓存，每次取最新。
  Future<SolfeggioImportSummary> loadSolfeggioImportSummary() =>
      api.solfeggioImportSummary();

  /// 读取钢琴视奏导入任务列表（2.11.2），不缓存。
  Future<PageResult<SolfeggioImportTaskItem>> loadSolfeggioImportTasks({
    SolfeggioImportFilter filter = SolfeggioImportFilter.all,
    String? userId,
    int page = 1,
    int pageSize = 20,
  }) => api.solfeggioImportTasks(
    filter: filter,
    userId: userId,
    page: page,
    pageSize: pageSize,
  );

  /// 读取钢琴视奏数据概览（2.11.3），不缓存，每次现查。
  Future<SolfeggioOverview> loadSolfeggioOverview(
    SolfeggioOverviewRange range,
  ) => api.solfeggioOverview(range);

  Future<List<SolfeggioAdminSong>> loadSolfeggioSongs({
    String? keyword,
    bool force = false,
  }) async {
    if (!force && solfeggioSongs.isNotEmpty && solfeggioCatalogError == null) {
      return solfeggioSongs;
    }
    solfeggioCatalogLoading = true;
    solfeggioCatalogError = null;
    notifyListeners();
    try {
      solfeggioSongs = (await api.solfeggioSongs(
        page: 1,
        pageSize: 100,
        keyword: keyword?.trim(),
      )).items;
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
    final saved = await api.saveSolfeggioSong(song);
    solfeggioSongs = _replaceByNullableIntId(
      solfeggioSongs,
      saved,
      (item) => item.id,
    );
    notifyListeners();
    return saved;
  }

  Future<SolfeggioAdminSong> publishSolfeggioSong(
    SolfeggioAdminSong song, {
    required bool published,
  }) async {
    final result = await api.publishSolfeggioSong(
      songId: song.id!,
      published: published,
    );
    final updated = song.copyWith(onlineStatus: result.status);
    solfeggioSongs = _replaceByNullableIntId(
      solfeggioSongs,
      updated,
      (item) => item.id,
    );
    notifyListeners();
    return updated;
  }

  Future<List<SolfeggioAdminArrangement>> loadSolfeggioArrangements(
    int songId, {
    bool force = false,
  }) async {
    if (!force && solfeggioArrangements[songId] != null) {
      return solfeggioArrangements[songId]!;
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
    final saved = await api.saveSolfeggioArrangement(arrangement);
    final current = solfeggioArrangements[saved.songId] ?? const [];
    solfeggioArrangements[saved.songId] = _replaceByNullableIntId(
      current,
      saved,
      (item) => item.id,
    );
    notifyListeners();
    return saved;
  }

  Future<SolfeggioAdminArrangement> publishSolfeggioArrangement(
    SolfeggioAdminArrangement arrangement, {
    required bool published,
  }) async {
    final result = await api.publishSolfeggioArrangement(
      arrangementId: arrangement.id!,
      published: published,
    );
    final updated = arrangement.copyWith(status: result.status);
    final current = solfeggioArrangements[updated.songId] ?? const [];
    solfeggioArrangements[updated.songId] = _replaceByNullableIntId(
      current,
      updated,
      (item) => item.id,
    );
    notifyListeners();
    return updated;
  }

  Future<Map<String, dynamic>> seedSolfeggioDefaultCatalog() async {
    final result = await api.seedSolfeggioDefaultCatalog();
    await loadSolfeggioSongs(force: true);
    return result;
  }

  Future<List<PianoSoundfontRelease>> loadPianoSoundfonts() async {
    pianoSoundfonts = await api.pianoSoundfonts();
    notifyListeners();
    return pianoSoundfonts;
  }

  Future<PianoSoundfontUploadTicket> preparePianoSoundfontUpload({
    required String filename,
    required String contentType,
    required int sizeBytes,
  }) => api.preparePianoSoundfontUpload(
    filename: filename,
    contentType: contentType,
    sizeBytes: sizeBytes,
  );

  Future<PianoSoundfontRelease> completePianoSoundfontUpload(int id) async {
    final result = await api.completePianoSoundfontUpload(id);
    await loadPianoSoundfonts();
    return result;
  }

  Future<PianoSoundfontRelease> failPianoSoundfontUpload({
    required int id,
    required String reason,
  }) async {
    final result = await api.failPianoSoundfontUpload(id: id, reason: reason);
    pianoSoundfonts = [
      result,
      ...pianoSoundfonts.where((item) => item.id != result.id),
    ];
    notifyListeners();
    return result;
  }

  Future<PianoSoundfontRelease> publishPianoSoundfont(
    PianoSoundfontRelease release, {
    required String reason,
  }) async {
    final signature = 'publish-soundfont:${release.id}';
    final result = await api.publishPianoSoundfont(
      id: release.id,
      reason: reason,
      idempotencyKey: idempotencyKeyFor(signature),
    );
    completeIdempotency(signature);
    await loadPianoSoundfonts();
    return result;
  }

  Future<InviteRulesConfig> loadInviteRules() async {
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
    inviteRules = await api.updateInviteRules(rules);
    notifyListeners();
    return inviteRules;
  }

  Future<InviteAgentConfig> loadInviteAgent(String phone) =>
      api.inviteAgentByPhone(phone.trim());

  Future<InviteAgentConfig> saveInviteAgent({
    required String userId,
    required int agentLevel,
    required bool indirectCommissionEnabled,
    required String remark,
  }) => api.updateInviteAgent(
    userId: userId,
    agentLevel: agentLevel,
    indirectCommissionEnabled: indirectCommissionEnabled,
    remark: remark,
  );

  Future<List<InviteWithdrawalAdminItem>> loadInviteWithdrawals({
    String? status,
    String? userId,
  }) async {
    inviteDataLoading = true;
    inviteDataError = null;
    notifyListeners();
    try {
      inviteWithdrawals = (await api.inviteWithdrawals(
        status: status?.trim(),
        userId: userId?.trim(),
      )).items;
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
    final updated = await api.inviteWithdrawalAction(
      id: item.id,
      action: action,
      remark: remark,
    );
    _replaceInviteWithdrawal(updated);
    notifyListeners();
    return updated;
  }

  Future<TaskCenterRulesConfig> loadTaskCenterRules() async {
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

  Future<TaskCenterRulesConfig> saveTaskCenterRules(
    TaskCenterRulesConfig rules,
  ) async {
    taskCenterRules = await api.updateTaskCenterRules(rules);
    notifyListeners();
    return taskCenterRules;
  }

  Future<VersionUpdatePolicy> loadVersionUpdatePolicy() async {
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

  Future<VersionUpdatePolicy> saveVersionUpdatePolicy(
    VersionUpdatePolicy policy,
  ) async {
    final config = await api.upsertConfig(
      configKey: 'app.version_policy',
      configValueJson: policy.toConfigJson(),
    );
    versionUpdatePolicy = VersionUpdatePolicy.fromConfigItem(config);
    notifyListeners();
    return versionUpdatePolicy;
  }

  Future<List<RedeemCodeBatch>> loadRedeemCodeBatches({
    String? status,
    String? productType,
  }) async {
    redeemCodeDataLoading = true;
    redeemCodeDataError = null;
    notifyListeners();
    try {
      redeemCodeBatches = (await api.redeemCodeBatches(
        status: status?.trim(),
        productType: productType?.trim(),
      )).items;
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
    final created = await api.createRedeemCodeBatch(
      payload: <String, Object?>{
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
      },
    );
    redeemCodeBatches.insert(0, created);
    notifyListeners();
    return created;
  }

  Future<RedeemCodeBatch> updateRedeemCodeBatchStatus({
    required RedeemCodeBatch batch,
    required String action,
    required String remark,
  }) async {
    final updated = await api.redeemCodeBatchAction(
      id: batch.id,
      action: action,
      remark: remark,
    );
    final index = redeemCodeBatches.indexWhere((item) => item.id == updated.id);
    if (index >= 0) redeemCodeBatches[index] = updated;
    notifyListeners();
    return updated;
  }

  Future<List<RedeemCodeRedemption>> loadRedeemCodeRedemptions({
    String? userId,
    String? code,
    String? productType,
  }) async {
    redeemCodeDataLoading = true;
    redeemCodeDataError = null;
    notifyListeners();
    try {
      redeemCodeRedemptions = (await api.redeemCodeRedemptions(
        userId: userId?.trim(),
        code: code?.trim(),
        productType: productType?.trim(),
      )).items;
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

  Future<List<SmsRecord>> loadSmsRecords({String? phone}) async {
    smsDataLoading = true;
    smsDataError = null;
    notifyListeners();
    try {
      smsRecords = (await api.smsCodes(
        phone: phone?.trim(),
      )).items.map(_fromBackendSmsCode).toList();
      return smsRecords;
    } catch (error) {
      smsRecords = [];
      smsDataError = readableError(error);
      return smsRecords;
    } finally {
      smsDataLoading = false;
      notifyListeners();
    }
  }

  SmsRecord? latestSms(String phone, String scene) {
    final matches = smsRecords.where(
      (item) => item.phone == phone.trim() && item.scene == scene,
    );
    if (matches.isEmpty) return null;
    return matches.reduce(
      (left, right) => left.createdAt.isAfter(right.createdAt) ? left : right,
    );
  }

  Future<List<UserFeedback>> loadFeedbacks({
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
      feedbacks = (await api.feedbacks(
        page: 1,
        pageSize: 100,
        type: type,
        status: status,
        keyword: keyword,
        phone: phone,
        createdFrom: createdFrom,
        createdTo: createdTo,
      )).items;
      feedbackDataLoaded = true;
      return feedbacks;
    } catch (error) {
      feedbacks = [];
      feedbackDataLoaded = true;
      feedbackDataError = readableError(error);
      return feedbacks;
    } finally {
      feedbackDataLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateFeedback(UserFeedback feedback) async {
    try {
      final updated = await api.updateFeedback(feedback);
      if (updated <= 0) return false;
      final index = feedbacks.indexWhere((item) => item.id == feedback.id);
      if (index >= 0) feedbacks[index] = feedback;
      notifyListeners();
      return true;
    } catch (error) {
      feedbackDataError = readableError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteFeedback(int id) async {
    try {
      final deleted = await api.deleteFeedback(id);
      if (deleted <= 0) return false;
      feedbacks.removeWhere((item) => item.id == id);
      notifyListeners();
      return true;
    } catch (error) {
      feedbackDataError = readableError(error);
      notifyListeners();
      return false;
    }
  }

  Future<UserFeedback?> loadFeedbackDetail(int id) async {
    try {
      final detail = await api.feedbackDetail(id);
      final index = feedbacks.indexWhere((item) => item.id == id);
      if (index >= 0) feedbacks[index] = detail;
      notifyListeners();
      return detail;
    } catch (error) {
      feedbackDataError = readableError(error);
      notifyListeners();
      return null;
    }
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

  void _replaceInviteWithdrawal(InviteWithdrawalAdminItem updated) {
    final index = inviteWithdrawals.indexWhere((item) => item.id == updated.id);
    if (index < 0) {
      inviteWithdrawals.insert(0, updated);
    } else {
      inviteWithdrawals[index] = updated;
    }
  }

  List<T> _replaceByNullableIntId<T>(
    List<T> current,
    T saved,
    int? Function(T item) idOf,
  ) {
    final id = idOf(saved);
    if (id == null) return [...current, saved];
    final index = current.indexWhere((item) => idOf(item) == id);
    if (index < 0) return [...current, saved];
    final result = [...current];
    result[index] = saved;
    return result;
  }
}
