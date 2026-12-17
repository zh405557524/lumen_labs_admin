import 'admin_models.dart';

/// 小鹿写歌后台用到的模型（后端 `/api/admin/song/**`）。
///
/// 后端小鹿写歌的时间字段都是 UTC 且不带时区后缀，用 [parseMelodeerUtc] 解析后再转本地显示。

/// 把后端 UTC 时间（如 `2026-12-17T08:00:00`）解析成 UTC [DateTime]；空或解析失败返回 null。
DateTime? parseMelodeerUtc(Object? value) {
  final raw = value?.toString().trim() ?? '';
  if (raw.isEmpty) return null;
  final hasZone =
      raw.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(raw);
  return DateTime.tryParse(hasZone ? raw : '${raw}Z')?.toUtc();
}

String? _text(Object? value) {
  final text = value?.toString();
  return text == null || text.isEmpty || text == 'null' ? null : text;
}

int? _int(Object? value) => (value as num?)?.toInt();

/// 后台任务列表的一行。
class MelodeerTaskItem {
  const MelodeerTaskItem({
    required this.id,
    required this.userId,
    required this.mode,
    required this.title,
    required this.status,
    required this.currentStep,
    required this.provider,
    required this.model,
    required this.pricePoints,
    required this.settlementStatus,
    required this.failureCategory,
    required this.workId,
    required this.terminatedByAdminId,
    required this.createdAt,
    required this.finishedAt,
  });

  /// 任务号。
  final String id;

  /// 用户编号。
  final String userId;

  /// 写法：simple / custom / cover。
  final String mode;

  /// 歌名。
  final String? title;

  /// 任务状态：CREATED / POINTS_FROZEN / GENERATING / SUCCEEDED / FAILED。
  final String status;

  /// 当前步骤编码。
  final String? currentStep;

  /// 渠道。
  final String? provider;

  /// 模型。
  final String? model;

  /// 价格（积分）。
  final int? pricePoints;

  /// 结算状态：NONE / FROZEN / SETTLED / REFUNDED。
  final String settlementStatus;

  /// 失败分类：CONTENT / TIMEOUT / PROVIDER / SYSTEM。
  final String? failureCategory;

  /// 作品编号。
  final String? workId;

  /// 人工终止的管理员编号。
  final String? terminatedByAdminId;

  /// 创建时间（UTC）。
  final DateTime? createdAt;

  /// 结束时间（UTC）。
  final DateTime? finishedAt;

  /// 还没到终态，可以人工终止。
  bool get running =>
      status == 'CREATED' ||
      status == 'POINTS_FROZEN' ||
      status == 'GENERATING';

  factory MelodeerTaskItem.fromJson(Map<String, dynamic> json) {
    return MelodeerTaskItem(
      id: '${json['id'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      mode: '${json['mode'] ?? ''}',
      title: _text(json['title']),
      status: '${json['status'] ?? ''}',
      currentStep: _text(json['currentStep']),
      provider: _text(json['provider']),
      model: _text(json['model']),
      pricePoints: _int(json['pricePoints']),
      settlementStatus: '${json['settlementStatus'] ?? 'NONE'}',
      failureCategory: _text(json['failureCategory']),
      workId: _text(json['workId']),
      terminatedByAdminId: _text(json['terminatedByAdminId']),
      createdAt: parseMelodeerUtc(json['createdAt']),
      finishedAt: parseMelodeerUtc(json['finishedAt']),
    );
  }
}

/// 作品的一个版本（音轨）。
class MelodeerTrack {
  const MelodeerTrack({
    required this.id,
    required this.order,
    required this.storageStatus,
    required this.durationMs,
    required this.title,
    required this.lyricsStatus,
    required this.lyrics,
    required this.reviewStatus,
    required this.reviewReason,
    required this.failureReason,
    required this.audioAvailable,
  });

  /// 版本编号。
  final String id;

  /// 版本序号，从 1 开始。
  final int order;

  /// 转存状态：PENDING / STORED / FAILED。
  final String storageStatus;

  /// 时长（毫秒）。
  final int? durationMs;

  /// 渠道返回的歌名。
  final String? title;

  /// 歌词状态：AVAILABLE / MISSING。
  final String? lyricsStatus;

  /// 歌词。
  final String? lyrics;

  /// 审核状态。
  final String? reviewStatus;

  /// 不通过原因编码。
  final String? reviewReason;

  /// 转存或审核失败原因。
  final String? failureReason;

  /// 文件还在，可以生成后台试听地址。
  final bool audioAvailable;

  factory MelodeerTrack.fromJson(Map<String, dynamic> json) {
    return MelodeerTrack(
      id: '${json['id'] ?? ''}',
      order: _int(json['order']) ?? 0,
      storageStatus: '${json['storageStatus'] ?? ''}',
      durationMs: _int(json['durationMs']),
      title: _text(json['title']),
      lyricsStatus: _text(json['lyricsStatus']),
      lyrics: _text(json['lyrics']),
      reviewStatus: _text(json['reviewStatus']),
      reviewReason: _text(json['reviewReason']),
      failureReason: _text(json['failureReason']),
      audioAvailable: json['audioAvailable'] == true,
    );
  }
}

/// 任务详情里的作品摘要。
class MelodeerTaskWork {
  const MelodeerTaskWork({
    required this.id,
    required this.status,
    required this.displayStatus,
    required this.reviewStatus,
    required this.disabled,
    required this.purged,
    required this.tracks,
  });

  final String id;
  final String status;

  /// 用户看到的状态：GENERATING / IN_REVIEW / READY / REJECTED / FAILED。
  final String displayStatus;
  final String? reviewStatus;
  final bool disabled;
  final bool purged;
  final List<MelodeerTrack> tracks;

  factory MelodeerTaskWork.fromJson(Map<String, dynamic> json) {
    return MelodeerTaskWork(
      id: '${json['id'] ?? ''}',
      status: '${json['status'] ?? ''}',
      displayStatus: '${json['displayStatus'] ?? ''}',
      reviewStatus: _text(json['reviewStatus']),
      disabled: json['disabled'] == true,
      purged: json['purged'] == true,
      tracks: asList(
        json['tracks'],
      ).map((item) => MelodeerTrack.fromJson(asMap(item))).toList(),
    );
  }
}

/// 后台任务详情。
class MelodeerTaskDetail {
  const MelodeerTaskDetail({
    required this.raw,
    required this.item,
    required this.work,
  });

  /// 后端返回的全部字段（输入快照、渠道结果等原样展示）。
  final Map<String, dynamic> raw;

  /// 和列表一致的主要字段。
  final MelodeerTaskItem item;

  /// 作品和各版本；没有占位作品时为空。
  final MelodeerTaskWork? work;

  String? field(String key) => _text(raw[key]);

  factory MelodeerTaskDetail.fromJson(Map<String, dynamic> json) {
    final work = json['work'];
    return MelodeerTaskDetail(
      raw: json,
      item: MelodeerTaskItem.fromJson(json),
      work: work == null ? null : MelodeerTaskWork.fromJson(asMap(work)),
    );
  }
}

/// 任务诊断：步骤、补偿、事件三个列表（每行原样保留后端字段）。
class MelodeerWorkflow {
  const MelodeerWorkflow({
    required this.steps,
    required this.compensations,
    required this.events,
  });

  final List<Map<String, dynamic>> steps;
  final List<Map<String, dynamic>> compensations;
  final List<Map<String, dynamic>> events;

  factory MelodeerWorkflow.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> rows(Object? value) =>
        asList(value).map((item) => asMap(item)).toList();
    return MelodeerWorkflow(
      steps: rows(json['steps']),
      compensations: rows(json['compensations']),
      events: rows(json['events']),
    );
  }
}

/// 后台作品列表的一行。
class MelodeerWorkItem {
  const MelodeerWorkItem({
    required this.id,
    required this.userId,
    required this.generationTaskId,
    required this.title,
    required this.songType,
    required this.status,
    required this.displayStatus,
    required this.reviewStatus,
    required this.trackCount,
    required this.pricePoints,
    required this.refundedPoints,
    required this.isCompensation,
    required this.disabled,
    required this.expired,
    required this.purged,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String generationTaskId;
  final String? title;

  /// 类型：SONG / INSTRUMENTAL / COVER。
  final String songType;
  final String status;

  /// 用户看到的状态。
  final String displayStatus;
  final String? reviewStatus;

  /// 已存下的版本数。
  final int trackCount;
  final int pricePoints;

  /// 人工不通过退回的积分。
  final int refundedPoints;
  final bool isCompensation;

  /// 用户已删除。
  final bool disabled;

  /// 已过保留期。
  final bool expired;

  /// 文件已清理。
  final bool purged;
  final DateTime? createdAt;

  factory MelodeerWorkItem.fromJson(Map<String, dynamic> json) {
    return MelodeerWorkItem(
      id: '${json['id'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      generationTaskId: '${json['generationTaskId'] ?? ''}',
      title: _text(json['title']),
      songType: '${json['songType'] ?? ''}',
      status: '${json['status'] ?? ''}',
      displayStatus: '${json['displayStatus'] ?? ''}',
      reviewStatus: _text(json['reviewStatus']),
      trackCount: _int(json['trackCount']) ?? 0,
      pricePoints: _int(json['pricePoints']) ?? 0,
      refundedPoints: _int(json['refundedPoints']) ?? 0,
      isCompensation: json['isCompensation'] == true,
      disabled: json['disabled'] == true,
      expired: json['expired'] == true,
      purged: json['purged'] == true,
      createdAt: parseMelodeerUtc(json['createdAt']),
    );
  }
}

/// 后台作品详情。
class MelodeerWorkDetail {
  const MelodeerWorkDetail({
    required this.raw,
    required this.item,
    required this.tracks,
  });

  /// 后端返回的全部字段（创作输入等原样展示）。
  final Map<String, dynamic> raw;
  final MelodeerWorkItem item;
  final List<MelodeerTrack> tracks;

  String? field(String key) => _text(raw[key]);

  factory MelodeerWorkDetail.fromJson(Map<String, dynamic> json) {
    return MelodeerWorkDetail(
      raw: json,
      item: MelodeerWorkItem.fromJson(json),
      tracks: asList(
        json['tracks'],
      ).map((item) => MelodeerTrack.fromJson(asMap(item))).toList(),
    );
  }
}

/// 审核操作的结果。
class MelodeerReviewResult {
  const MelodeerReviewResult({
    required this.reviewStatus,
    required this.displayStatus,
    required this.refundedPoints,
    required this.alreadyApplied,
    required this.playableTrackCount,
    required this.message,
  });

  final String reviewStatus;
  final String displayStatus;

  /// 这首作品累计退回的积分。
  final int refundedPoints;

  /// 之前已是这个结果，本次没有改动。
  final bool alreadyApplied;
  final int playableTrackCount;

  /// 给操作人的说明。
  final String message;

  factory MelodeerReviewResult.fromJson(Map<String, dynamic> json) {
    return MelodeerReviewResult(
      reviewStatus: '${json['reviewStatus'] ?? ''}',
      displayStatus: '${json['displayStatus'] ?? ''}',
      refundedPoints: _int(json['refundedPoints']) ?? 0,
      alreadyApplied: json['alreadyApplied'] == true,
      playableTrackCount: _int(json['playableTrackCount']) ?? 0,
      message: '${json['message'] ?? ''}',
    );
  }
}

/// 一项 JSON 配置（创作选项、灵感示例）。
class MelodeerConfigValue {
  const MelodeerConfigValue({
    required this.value,
    required this.status,
    required this.updatedAt,
  });

  /// 配置内容；没配时为空。
  final Map<String, dynamic>? value;
  final String? status;
  final DateTime? updatedAt;

  factory MelodeerConfigValue.fromJson(Map<String, dynamic> json) {
    final value = json['value'];
    return MelodeerConfigValue(
      value: value is Map ? asMap(value) : null,
      status: _text(json['status']),
      updatedAt: parseMelodeerUtc(json['updatedAt']),
    );
  }
}

/// 小鹿写歌参数设置。
class MelodeerSettings {
  const MelodeerSettings({
    required this.timeoutMinutes,
    required this.maxRunning,
    required this.lyricDailyLimit,
    required this.retainDays,
    required this.purgeAfterDays,
    required this.alertReceivers,
    required this.stuckGraceMinutes,
    required this.failureRatePercent,
    required this.failureMinCount,
  });

  final int timeoutMinutes;
  final int maxRunning;
  final int lyricDailyLimit;
  final int retainDays;
  final int purgeAfterDays;
  final List<String> alertReceivers;
  final int stuckGraceMinutes;
  final int failureRatePercent;
  final int failureMinCount;

  factory MelodeerSettings.fromJson(Map<String, dynamic> json) {
    final thresholds = asMap(json['alertThresholds']);
    return MelodeerSettings(
      timeoutMinutes: _int(json['timeoutMinutes']) ?? 30,
      maxRunning: _int(json['maxRunning']) ?? 2,
      lyricDailyLimit: _int(json['lyricDailyLimit']) ?? 20,
      retainDays: _int(json['retainDays']) ?? 15,
      purgeAfterDays: _int(json['purgeAfterDays']) ?? 15,
      alertReceivers: asList(
        json['alertReceivers'],
      ).map((item) => '$item').toList(),
      stuckGraceMinutes: _int(thresholds['stuckGraceMinutes']) ?? 10,
      failureRatePercent: _int(thresholds['failureRatePercent']) ?? 50,
      failureMinCount: _int(thresholds['failureMinCount']) ?? 5,
    );
  }

  Map<String, dynamic> toJson() => {
    'timeoutMinutes': timeoutMinutes,
    'maxRunning': maxRunning,
    'lyricDailyLimit': lyricDailyLimit,
    'retainDays': retainDays,
    'purgeAfterDays': purgeAfterDays,
    'alertReceivers': alertReceivers,
    'alertThresholds': {
      'stuckGraceMinutes': stuckGraceMinutes,
      'failureRatePercent': failureRatePercent,
      'failureMinCount': failureMinCount,
    },
  };
}

/// 小鹿写歌审核开关（共用审核策略里小鹿写歌用到的部分）。
class MelodeerModerationPolicy {
  const MelodeerModerationPolicy({
    required this.configured,
    required this.thirdPartyReviewEnabled,
    required this.manualReviewEnabled,
    required this.failClosed,
    required this.provider,
    required this.reviewSteps,
  });

  /// 库里是否已保存过；没保存时显示的是兜底值。
  final bool configured;
  final bool thirdPartyReviewEnabled;
  final bool manualReviewEnabled;

  /// 自动审核出错时是否拦下。
  final bool failClosed;

  /// 自动审核提供方（只读）。
  final String provider;

  /// 各环节开关。
  final Map<String, bool> reviewSteps;

  bool stepEnabled(String key) => reviewSteps[key] == true;

  MelodeerModerationPolicy copyWith({
    bool? thirdPartyReviewEnabled,
    bool? manualReviewEnabled,
    bool? failClosed,
    String? stepKey,
    bool? stepEnabled,
  }) {
    final steps = Map<String, bool>.from(reviewSteps);
    if (stepKey != null && stepEnabled != null) steps[stepKey] = stepEnabled;
    return MelodeerModerationPolicy(
      configured: configured,
      thirdPartyReviewEnabled:
          thirdPartyReviewEnabled ?? this.thirdPartyReviewEnabled,
      manualReviewEnabled: manualReviewEnabled ?? this.manualReviewEnabled,
      failClosed: failClosed ?? this.failClosed,
      provider: provider,
      reviewSteps: steps,
    );
  }

  factory MelodeerModerationPolicy.fromJson(Map<String, dynamic> json) {
    return MelodeerModerationPolicy(
      configured: json['configured'] == true,
      thirdPartyReviewEnabled: json['thirdPartyReviewEnabled'] == true,
      manualReviewEnabled: json['manualReviewEnabled'] == true,
      failClosed: json['failClosed'] == true,
      provider: '${json['provider'] ?? ''}',
      reviewSteps: {
        for (final entry in asMap(json['reviewSteps']).entries)
          entry.key: entry.value == true,
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'thirdPartyReviewEnabled': thirdPartyReviewEnabled,
    'manualReviewEnabled': manualReviewEnabled,
    'failClosed': failClosed,
    'reviewSteps': reviewSteps,
  };
}
