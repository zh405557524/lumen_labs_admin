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
    this.scenario,
  });

  /// 后端返回的全部字段（输入快照、渠道结果等原样展示）。
  final Map<String, dynamic> raw;

  /// 和列表一致的主要字段。
  final MelodeerTaskItem item;

  /// 作品和各版本；没有占位作品时为空。
  final MelodeerTaskWork? work;

  /// 情景写歌的内容；不是情景写歌为空。
  final MelodeerScenarioInput? scenario;

  String? field(String key) => _text(raw[key]);

  factory MelodeerTaskDetail.fromJson(Map<String, dynamic> json) {
    final work = json['work'];
    return MelodeerTaskDetail(
      raw: json,
      item: MelodeerTaskItem.fromJson(json),
      work: work == null ? null : MelodeerTaskWork.fromJson(asMap(work)),
      scenario: json['scenario'] is Map
          ? MelodeerScenarioInput.fromJson(asMap(json['scenario']))
          : null,
    );
  }
}

/// 情景写歌任务的一道题的答案（提交时的快照）。
class MelodeerScenarioAnswer {
  const MelodeerScenarioAnswer({
    required this.questionCode,
    required this.questionTitle,
    required this.optionLabels,
  });

  /// 题目编号。
  final String? questionCode;

  /// 题目。
  final String? questionTitle;

  /// 选的卡片文字。
  final List<String> optionLabels;
}

/// 情景写歌任务的内容：场景、每题答案、补充的话、拼出的话（任务详情“情景写歌”一块显示）。
class MelodeerScenarioInput {
  const MelodeerScenarioInput({
    required this.scenarioCode,
    required this.scenarioName,
    required this.answers,
    required this.supplement,
    required this.sentence,
  });

  final String? scenarioCode;
  final String? scenarioName;
  final List<MelodeerScenarioAnswer> answers;
  final String? supplement;
  final String? sentence;

  factory MelodeerScenarioInput.fromJson(Map<String, dynamic> json) {
    return MelodeerScenarioInput(
      scenarioCode: _text(json['scenarioCode']),
      scenarioName: _text(json['scenarioName']),
      answers: [
        for (final item in asList(json['answers']).whereType<Map>())
          MelodeerScenarioAnswer(
            questionCode: _text(item['questionCode']),
            questionTitle: _text(item['questionTitle']),
            optionLabels: asList(
              item['optionLabels'],
            ).map((label) => '$label').toList(),
          ),
      ],
      supplement: _text(json['supplement']),
      sentence: _text(json['sentence']),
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
    this.lyricTimelineEnabled = true,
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

  /// 生成后取逐句歌词时间轴；没配为开。
  final bool lyricTimelineEnabled;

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
      lyricTimelineEnabled: json['lyricTimelineEnabled'] != false,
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
    'lyricTimelineEnabled': lyricTimelineEnabled,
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

// ---------- 情景写歌配置（data-model 3.5 melodeer.song.scenarios） ----------

/// 三种语言。
const melodeerLanguages = ['zh-Hans', 'zh-Hant', 'en'];

Map<String, String> _localized(Object? value) {
  final map = value is Map ? value : const {};
  return {
    for (final language in melodeerLanguages)
      language: '${map[language] ?? ''}',
  };
}

Map<String, String> _localizedJson(Map<String, String> value) => {
  for (final language in melodeerLanguages)
    if ((value[language] ?? '').trim().isNotEmpty)
      language: value[language]!.trim(),
};

Map<String, dynamic> _extra(Map<String, dynamic> json, List<String> known) =>
    Map.of(json)..removeWhere((key, _) => known.contains(key));

String? _blankToNull(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// 一张卡片（选项）。
class MelodeerScenarioOption {
  MelodeerScenarioOption({
    this.code = '',
    this.enabled = true,
    this.icon = '',
    this.styleValue = '',
    Map<String, String>? label,
    Map<String, dynamic>? extra,
  }) : label = label ?? _localized(null),
       extra = extra ?? {};

  static const _known = [
    'code',
    'enabled',
    'sortOrder',
    'icon',
    'styleValue',
    'label',
  ];

  String code;
  bool enabled;

  /// emoji 图标。
  String icon;

  /// 风格题的卡片对应的歌曲风格。
  String styleValue;

  /// 三种语言的文字。
  final Map<String, String> label;

  /// 不认识的字段，原样带回去。
  final Map<String, dynamic> extra;

  factory MelodeerScenarioOption.fromJson(Map<String, dynamic> json) {
    return MelodeerScenarioOption(
      code: '${json['code'] ?? ''}',
      enabled: json['enabled'] != false,
      icon: '${json['icon'] ?? ''}',
      styleValue: _text(json['styleValue']) ?? '',
      label: _localized(json['label']),
      extra: _extra(json, _known),
    );
  }

  Map<String, dynamic> toJson(int sortOrder) => {
    ...extra,
    'code': code.trim(),
    'enabled': enabled,
    'sortOrder': sortOrder,
    'icon': _blankToNull(icon),
    'styleValue': _blankToNull(styleValue),
    'label': _localizedJson(label),
  };
}

/// 一道题。
class MelodeerScenarioQuestion {
  MelodeerScenarioQuestion({
    this.code = '',
    this.enabled = true,
    this.selectMode = 'SINGLE',
    this.maxSelect = 1,
    this.isStyle = false,
    Map<String, String>? title,
    List<MelodeerScenarioOption>? options,
    Map<String, dynamic>? extra,
  }) : title = title ?? _localized(null),
       options = options ?? [],
       extra = extra ?? {};

  static const _known = [
    'code',
    'enabled',
    'sortOrder',
    'selectMode',
    'maxSelect',
    'isStyle',
    'title',
    'options',
  ];

  String code;
  bool enabled;

  /// SINGLE 单选 / MULTIPLE 多选。
  String selectMode;

  /// 最多选几项。
  int maxSelect;

  /// 是否风格题（选中卡片的 styleValue 作为歌曲风格）。
  bool isStyle;
  final Map<String, String> title;
  final List<MelodeerScenarioOption> options;
  final Map<String, dynamic> extra;

  factory MelodeerScenarioQuestion.fromJson(Map<String, dynamic> json) {
    return MelodeerScenarioQuestion(
      code: '${json['code'] ?? ''}',
      enabled: json['enabled'] != false,
      selectMode: '${json['selectMode'] ?? 'SINGLE'}',
      maxSelect: _int(json['maxSelect']) ?? 1,
      isStyle: json['isStyle'] == true,
      title: _localized(json['title']),
      options: [
        for (final item in asList(json['options']).whereType<Map>())
          MelodeerScenarioOption.fromJson(asMap(item)),
      ],
      extra: _extra(json, _known),
    );
  }

  Map<String, dynamic> toJson(int sortOrder) => {
    ...extra,
    'code': code.trim(),
    'enabled': enabled,
    'sortOrder': sortOrder,
    'selectMode': selectMode,
    'maxSelect': selectMode == 'SINGLE' ? 1 : maxSelect,
    'isStyle': isStyle,
    'title': _localizedJson(title),
    'options': [
      for (var i = 0; i < options.length; i++) options[i].toJson(i + 1),
    ],
  };
}

/// 一个场景。
class MelodeerScenario {
  MelodeerScenario({
    this.code = '',
    this.enabled = true,
    this.icon = '',
    Map<String, String>? name,
    Map<String, String>? description,
    Map<String, String>? template,
    List<MelodeerScenarioQuestion>? questions,
    Map<String, dynamic>? extra,
  }) : name = name ?? _localized(null),
       description = description ?? _localized(null),
       template = template ?? _localized(null),
       questions = questions ?? [],
       extra = extra ?? {};

  static const _known = [
    'code',
    'enabled',
    'sortOrder',
    'icon',
    'name',
    'description',
    'template',
    'questions',
  ];

  String code;
  bool enabled;
  String icon;
  final Map<String, String> name;
  final Map<String, String> description;

  /// 句式：`{题目编号}` 是答案的位置，`[ ]` 里是可省的一段。
  final Map<String, String> template;
  final List<MelodeerScenarioQuestion> questions;
  final Map<String, dynamic> extra;

  factory MelodeerScenario.fromJson(Map<String, dynamic> json) {
    return MelodeerScenario(
      code: '${json['code'] ?? ''}',
      enabled: json['enabled'] != false,
      icon: '${json['icon'] ?? ''}',
      name: _localized(json['name']),
      description: _localized(json['description']),
      template: _localized(json['template']),
      questions: [
        for (final item in asList(json['questions']).whereType<Map>())
          MelodeerScenarioQuestion.fromJson(asMap(item)),
      ],
      extra: _extra(json, _known),
    );
  }

  Map<String, dynamic> toJson(int sortOrder) => {
    ...extra,
    'code': code.trim(),
    'enabled': enabled,
    'sortOrder': sortOrder,
    'icon': _blankToNull(icon),
    'name': _localizedJson(name),
    'description': _localizedJson(description),
    'template': _localizedJson(template),
    'questions': [
      for (var i = 0; i < questions.length; i++) questions[i].toJson(i + 1),
    ],
  };
}

/// 情景写歌整份配置；后台整份读写，列表顺序就是排序（保存时 sortOrder 重排成 1、2、3…）。
class MelodeerScenarioConfig {
  MelodeerScenarioConfig({
    List<MelodeerScenario>? scenarios,
    Map<String, dynamic>? extra,
  }) : scenarios = scenarios ?? [],
       extra = extra ?? {};

  final List<MelodeerScenario> scenarios;
  final Map<String, dynamic> extra;

  /// 后端没配时 [json] 为空。配置里的场景、题、卡片按 sortOrder 排好再编辑。
  factory MelodeerScenarioConfig.fromJson(Map<String, dynamic>? json) {
    final root = json ?? const <String, dynamic>{};
    int order(Object? item) => _int(asMap(item)['sortOrder']) ?? 0;
    List<Map<String, dynamic>> sorted(Object? list) {
      final items = asList(list).whereType<Map>().map(asMap).toList();
      // 稳定排序：sortOrder 相同的保持原顺序。
      final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
      indexed.sort((a, b) {
        final byOrder = order(a.$2).compareTo(order(b.$2));
        return byOrder != 0 ? byOrder : a.$1.compareTo(b.$1);
      });
      return [for (final item in indexed) item.$2];
    }

    return MelodeerScenarioConfig(
      scenarios: [
        for (final scenario in sorted(root['scenarios']))
          MelodeerScenario.fromJson({
            ...scenario,
            'questions': [
              for (final question in sorted(scenario['questions']))
                {...question, 'options': sorted(question['options'])},
            ],
          }),
      ],
      extra: _extra(root, const ['scenarios']),
    );
  }

  Map<String, dynamic> toJson() => {
    ...extra,
    'scenarios': [
      for (var i = 0; i < scenarios.length; i++) scenarios[i].toJson(i + 1),
    ],
  };

  /// 前端基本检查（以后端为准）：编号为空、同级编号重复、多选上限小于 1、风格题卡片缺对应风格。通过返回 null。
  String? localProblem() {
    final scenarioCodes = <String>{};
    for (var i = 0; i < scenarios.length; i++) {
      final scenario = scenarios[i];
      final where = '第 ${i + 1} 个场景';
      final code = scenario.code.trim();
      if (code.isEmpty) return '$where的编号不能为空';
      if (!scenarioCodes.add(code)) return '$where的编号 $code 重复';
      final questionCodes = <String>{};
      for (var q = 0; q < scenario.questions.length; q++) {
        final question = scenario.questions[q];
        final questionWhere = '场景 $code 第 ${q + 1} 题';
        final questionCode = question.code.trim();
        if (questionCode.isEmpty) return '$questionWhere的编号不能为空';
        if (!questionCodes.add(questionCode)) {
          return '$questionWhere的编号 $questionCode 重复';
        }
        if (question.selectMode == 'MULTIPLE' && question.maxSelect < 1) {
          return '$questionWhere是多选，最多选几项至少是 1';
        }
        final optionCodes = <String>{};
        for (var o = 0; o < question.options.length; o++) {
          final option = question.options[o];
          final optionWhere = '场景 $code 题 $questionCode 第 ${o + 1} 张卡片';
          final optionCode = option.code.trim();
          if (optionCode.isEmpty) return '$optionWhere的编号不能为空';
          if (!optionCodes.add(optionCode)) {
            return '$optionWhere的编号 $optionCode 重复';
          }
          if (question.isStyle && option.styleValue.trim().isEmpty) {
            return '$optionWhere是风格题的卡片，要填对应风格';
          }
        }
      }
    }
    return null;
  }
}

// ---------- MV 配置（data-model 3.6 melodeer.mv.settings、3.4 melodeer.mv.prompts） ----------

/// 一个画面风格。
class MelodeerMvStyle {
  MelodeerMvStyle({
    this.code = '',
    this.enabled = true,
    Map<String, String>? name,
    this.sampleImageUrl = '',
    this.visualHint = '',
  }) : name = name ?? _localized(null);

  String code;
  bool enabled;

  /// 三种语言的名称，至少一种有字。
  final Map<String, String> name;

  /// 示例图地址（https://）。
  String sampleImageUrl;

  /// 给模型的画面要求。
  String visualHint;

  factory MelodeerMvStyle.fromJson(Map<String, dynamic> json) {
    return MelodeerMvStyle(
      code: '${json['code'] ?? ''}',
      enabled: json['enabled'] != false,
      name: _localized(json['name']),
      sampleImageUrl: '${json['sampleImageUrl'] ?? ''}',
      visualHint: '${json['visualHint'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson(int sortOrder) => {
    'code': code.trim(),
    'enabled': enabled,
    'sortOrder': sortOrder,
    'name': _localizedJson(name),
    'sampleImageUrl': sampleImageUrl.trim(),
    'visualHint': visualHint.trim(),
  };
}

/// MV 配置；列表顺序就是风格顺序（保存时 sortOrder 重排成 1、2、3…）。
class MelodeerMvSettings {
  MelodeerMvSettings({
    required this.enabled,
    required this.saveToAlbumEnabled,
    required this.numbers,
    required this.styles,
  });

  bool enabled;
  bool saveToAlbumEnabled;

  /// 8 个数字项：key 见 [melodeerMvNumberFields]。
  final Map<String, int?> numbers;
  final List<MelodeerMvStyle> styles;

  factory MelodeerMvSettings.fromJson(Map<String, dynamic> json) {
    final styles = asList(json['styles']).whereType<Map>().map(asMap).toList()
      ..sort(
        (a, b) =>
            (_int(a['sortOrder']) ?? 0).compareTo(_int(b['sortOrder']) ?? 0),
      );
    return MelodeerMvSettings(
      enabled: json['enabled'] == true,
      saveToAlbumEnabled: json['saveToAlbumEnabled'] != false,
      numbers: {
        for (final field in melodeerMvNumberFields)
          field.key: _int(json[field.key]),
      },
      styles: [for (final style in styles) MelodeerMvStyle.fromJson(style)],
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'saveToAlbumEnabled': saveToAlbumEnabled,
    for (final field in melodeerMvNumberFields) field.key: numbers[field.key],
    'styles': [for (var i = 0; i < styles.length; i++) styles[i].toJson(i + 1)],
  };

  /// 前端基本检查（取值范围同后端 B-04，以后端为准）；通过返回 null。
  String? localProblem() {
    for (final field in melodeerMvNumberFields) {
      final value = numbers[field.key];
      if (value == null || value < field.min || value > field.max) {
        return '${field.label}要填 ${field.min}～${field.max} 的整数';
      }
    }
    if (numbers['segmentSeconds']! > numbers['maxSeconds']!) {
      return '每段秒数不能大于最长秒数';
    }
    if (styles.length > 30) return '画面风格最多 30 个';
    final codes = <String>{};
    final codePattern = RegExp(r'^[a-z0-9_-]{1,32}$');
    for (var i = 0; i < styles.length; i++) {
      final style = styles[i];
      final where = '第 ${i + 1} 个画面风格';
      final code = style.code.trim();
      if (!codePattern.hasMatch(code)) {
        return '$where的编号只能用小写字母、数字、_、-，1～32 个字';
      }
      if (!codes.add(code)) return '$where的编号 $code 重复';
      if (melodeerLanguages.every((l) => style.name[l]!.trim().isEmpty)) {
        return '$where的名称至少要写一种语言';
      }
      if (!style.sampleImageUrl.trim().startsWith('https://')) {
        return '$where的示例图地址要以 https:// 开头';
      }
      final hint = style.visualHint.trim();
      if (hint.isEmpty || hint.runes.length > 500) {
        return '$where的画面要求要写 1～500 个字';
      }
    }
    return null;
  }
}

/// MV 配置里的一个数字项：key、标题、说明、取值范围。
class MelodeerMvNumberField {
  const MelodeerMvNumberField(
    this.key,
    this.label,
    this.helper,
    this.min,
    this.max,
  );

  final String key;
  final String label;
  final String helper;
  final int min;
  final int max;
}

/// MV 配置的 8 个数字项（取值范围同后端）。
const melodeerMvNumberFields = [
  MelodeerMvNumberField('maxSeconds', '最长秒数', '一条 MV 最长取歌的几秒', 5, 60),
  MelodeerMvNumberField('segmentSeconds', '每段秒数', '不能大于最长秒数', 1, 15),
  MelodeerMvNumberField(
    'storyboardFeePoints',
    '分镜费（积分）',
    '不能大于当前 MV 价格',
    0,
    10000,
  ),
  MelodeerMvNumberField('freeRedraws', '免费换图次数', '一条 MV 能免费换几次图', 0, 50),
  MelodeerMvNumberField(
    'freeRetriesPerSegment',
    '每段免费重做上限',
    '失败片段免费重做几次，0 = 不限',
    0,
    20,
  ),
  MelodeerMvNumberField('maxRunning', '同时在做的上限', '每个用户同时在做的 MV', 1, 10),
  MelodeerMvNumberField('segmentTimeoutMinutes', '一段最长等几分钟', '超时按失败处理', 5, 240),
  MelodeerMvNumberField(
    'maxParallelSegments',
    '同时出几段',
    '一条 MV 同时出视频的段数',
    1,
    12,
  ),
];

/// MV 配置页的数据：当前生效的配置和提示词、存过没有、当前价格（只读）。
class MelodeerMvSettingsValue {
  const MelodeerMvSettingsValue({
    required this.settings,
    required this.prompts,
    required this.settingsConfigured,
    required this.promptsConfigured,
    required this.chargeItemCode,
    required this.pricePoints,
    required this.updatedAt,
  });

  final MelodeerMvSettings settings;

  /// 三段提示词：storyboard / image / video。
  final Map<String, String> prompts;
  final bool settingsConfigured;
  final bool promptsConfigured;
  final String chargeItemCode;

  /// 当前一条 MV 的价格；没配为空（MV 不开放）。
  final int? pricePoints;
  final DateTime? updatedAt;

  factory MelodeerMvSettingsValue.fromJson(Map<String, dynamic> json) {
    final prompts = asMap(json['prompts']);
    return MelodeerMvSettingsValue(
      settings: MelodeerMvSettings.fromJson(asMap(json['settings'])),
      prompts: {
        for (final key in const ['storyboard', 'image', 'video'])
          key: '${prompts[key] ?? ''}',
      },
      settingsConfigured: json['settingsConfigured'] == true,
      promptsConfigured: json['promptsConfigured'] == true,
      chargeItemCode: '${json['chargeItemCode'] ?? 'melodeer.mv'}',
      pricePoints: _int(json['pricePoints']),
      updatedAt: parseMelodeerUtc(json['updatedAt']),
    );
  }
}

// ---------- MV 任务（后台 /api/admin/song/mvs） ----------

/// MV 列表的一行；详情里的 MV 也用它（多余字段在 [MelodeerMvDetail.raw]）。
class MelodeerMvItem {
  const MelodeerMvItem({
    required this.id,
    required this.userId,
    required this.workId,
    required this.trackId,
    required this.trackOrder,
    required this.songTitle,
    required this.status,
    required this.styleCode,
    required this.segmentCount,
    required this.pricePoints,
    required this.settleStatus,
    required this.settledPoints,
    required this.refundedPoints,
    required this.deleted,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String workId;
  final String trackId;
  final int? trackOrder;
  final String? songTitle;

  /// MV 状态（data-model 3.7）。
  final String status;
  final String? styleCode;
  final int? segmentCount;

  /// 冻结的积分。
  final int? pricePoints;

  /// NONE / SETTLED / REFUNDED。
  final String settleStatus;
  final int settledPoints;
  final int refundedPoints;

  /// 用户已删除。
  final bool deleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory MelodeerMvItem.fromJson(Map<String, dynamic> json) {
    return MelodeerMvItem(
      id: '${json['id'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      workId: '${json['workId'] ?? ''}',
      trackId: '${json['trackId'] ?? ''}',
      trackOrder: _int(json['trackOrder']),
      songTitle: _text(json['songTitle']),
      status: '${json['status'] ?? ''}',
      styleCode: _text(json['styleCode']),
      segmentCount: _int(json['segmentCount']),
      pricePoints: _int(json['pricePoints']),
      settleStatus: '${json['settleStatus'] ?? 'NONE'}',
      settledPoints: _int(json['settledPoints']) ?? 0,
      refundedPoints: _int(json['refundedPoints']) ?? 0,
      deleted: json['deleted'] == true,
      createdAt: parseMelodeerUtc(json['createdAt']),
      updatedAt: parseMelodeerUtc(json['updatedAt']),
    );
  }
}

/// MV 的一段。
class MelodeerMvSegment {
  const MelodeerMvSegment({
    required this.segmentNo,
    required this.startMs,
    required this.endMs,
    required this.lyricText,
    required this.imageStatus,
    required this.videoStatus,
    required this.failureReason,
    required this.rejectedByAdminId,
  });

  final int segmentNo;
  final int? startMs;
  final int? endMs;
  final String? lyricText;

  /// PENDING / GENERATING / READY / FAILED。
  final String imageStatus;

  /// WAITING / GENERATING / READY / FAILED / REJECTED / USE_IMAGE。
  final String videoStatus;
  final String? failureReason;

  /// 判不通过的管理员。
  final String? rejectedByAdminId;

  factory MelodeerMvSegment.fromJson(Map<String, dynamic> json) {
    return MelodeerMvSegment(
      segmentNo: _int(json['segmentNo']) ?? 0,
      startMs: _int(json['startMs']),
      endMs: _int(json['endMs']),
      lyricText: _text(json['lyricText']),
      imageStatus: '${json['imageStatus'] ?? ''}',
      videoStatus: '${json['videoStatus'] ?? ''}',
      failureReason: _text(json['failureReason']),
      rejectedByAdminId: _text(json['rejectedByAdminId']),
    );
  }
}

/// 一次出图或出视频。
class MelodeerMvGeneration {
  const MelodeerMvGeneration({
    required this.id,
    required this.segmentNo,
    required this.kind,
    required this.triggerType,
    required this.status,
    required this.provider,
    required this.model,
    required this.hasMedia,
    required this.pricePoints,
    required this.chargeOrderNo,
    required this.failureReason,
    required this.elapsedMs,
  });

  final String id;
  final int? segmentNo;

  /// IMAGE / VIDEO。
  final String kind;

  /// INITIAL / REDRAW / REPLACE_FAILED / RETRY_FAILED / PAID_REDO。
  final String triggerType;

  /// SUBMITTED / SUCCEEDED / FAILED。
  final String status;
  final String? provider;
  final String? model;

  /// 文件存下了，能试看。
  final bool hasMedia;

  /// 付费重做的价格和扣费单。
  final int? pricePoints;
  final String? chargeOrderNo;
  final String? failureReason;

  /// 耗时（毫秒）；没结束为空。
  final int? elapsedMs;

  bool get isImage => kind == 'IMAGE';

  factory MelodeerMvGeneration.fromJson(Map<String, dynamic> json) {
    return MelodeerMvGeneration(
      id: '${json['id'] ?? ''}',
      segmentNo: _int(json['segmentNo']),
      kind: '${json['kind'] ?? ''}',
      triggerType: '${json['triggerType'] ?? ''}',
      status: '${json['status'] ?? ''}',
      provider: _text(json['provider']),
      model: _text(json['model']),
      hasMedia: json['hasMedia'] == true,
      pricePoints: _int(json['pricePoints']),
      chargeOrderNo: _text(json['chargeOrderNo']),
      failureReason: _text(json['failureReason']),
      elapsedMs: _int(json['elapsedMs']),
    );
  }
}

/// MV 详情：MV、每段、每次出图出视频。
class MelodeerMvDetail {
  const MelodeerMvDetail({
    required this.raw,
    required this.mv,
    required this.segments,
    required this.generations,
    this.outcome,
  });

  /// 后端返回的 MV 全部字段（渠道、模型、结算原因等直接显示）。
  final Map<String, dynamic> raw;
  final MelodeerMvItem mv;
  final List<MelodeerMvSegment> segments;
  final List<MelodeerMvGeneration> generations;

  /// 刚做完的终止、判不通过的实际结果；查详情时为空。
  final MelodeerMvOutcome? outcome;

  String? field(String key) => _text(raw[key]);

  factory MelodeerMvDetail.fromJson(Map<String, dynamic> json) {
    final mv = asMap(json['mv']);
    return MelodeerMvDetail(
      raw: mv,
      mv: MelodeerMvItem.fromJson(mv),
      segments: [
        for (final item in asList(json['segments']).whereType<Map>())
          MelodeerMvSegment.fromJson(asMap(item)),
      ],
      generations: [
        for (final item in asList(json['generations']).whereType<Map>())
          MelodeerMvGeneration.fromJson(asMap(item)),
      ],
      outcome: json['outcome'] is Map
          ? MelodeerMvOutcome.fromJson(asMap(json['outcome']))
          : null,
    );
  }
}

/// 终止、判不通过的实际结果（后端按调用前后的积分快照算）。
class MelodeerMvOutcome {
  const MelodeerMvOutcome({required this.action, required this.refundedPoints});

  /// `TERMINATED` 真正终止；`REDO_CANCELLED` 已结算又在重做的只取消了重做；`REJECTED` 判了某段不通过。
  final String action;

  /// 这次实际退回的积分。
  final int refundedPoints;

  factory MelodeerMvOutcome.fromJson(Map<String, dynamic> json) =>
      MelodeerMvOutcome(
        action: _text(json['action']) ?? '',
        refundedPoints: (json['refundedPoints'] as num?)?.toInt() ?? 0,
      );
}

/// 人工终止成功后的提示：真正终止写“已终止：结算 X、退回 Y”（MV 的结算数）；
/// 已结算又在重做的写“已取消正在进行的重做，退回 N 积分；MV 仍是已完成”。
String melodeerMvTerminateMessage(MelodeerMvDetail detail) {
  final outcome = detail.outcome;
  if (outcome?.action == 'REDO_CANCELLED') {
    return '已取消正在进行的重做，退回 ${outcome!.refundedPoints} 积分；MV 仍是已完成';
  }
  return '已终止：结算 ${detail.mv.settledPoints}、退回 ${detail.mv.refundedPoints}';
}

/// 判不通过成功后的提示：退了积分写“已判不通过，退回 N 积分”，没退写“已判不通过，积分没变”。
String melodeerMvRejectMessage(MelodeerMvDetail detail) {
  final refunded = detail.outcome?.refundedPoints ?? 0;
  return refunded > 0 ? '已判不通过，退回 $refunded 积分' : '已判不通过，积分没变';
}

/// MV 能不能人工终止：分镜中、等你确认、生成中、待合成（已完成和已结束的不能）。
bool canTerminateMelodeerMv(String status) => const {
  'STORYBOARDING',
  'AWAITING_CONFIRM',
  'GENERATING',
  'READY_TO_COMPOSE',
}.contains(status);

/// 这一段能不能判不通过（和后端 M05 一致）：MV 在生成中 / 待合成 / 已完成；
/// 没结算（`settleStatus` 是 NONE）时段是排队、生成中、失败、已出视频都能判，已结算时只有已出视频（READY）的段能判。
bool canRejectMelodeerMvSegment(
  String mvStatus,
  String videoStatus,
  String settleStatus,
) {
  if (!const {
    'GENERATING',
    'READY_TO_COMPOSE',
    'COMPLETED',
  }.contains(mvStatus)) {
    return false;
  }
  if (settleStatus == 'NONE') {
    return const {
      'WAITING',
      'GENERATING',
      'FAILED',
      'READY',
    }.contains(videoStatus);
  }
  return videoStatus == 'READY';
}
