/// 钢琴视奏后台导入任务页（AD-01）的数据模型，对应后端接口 2.11.1、2.11.2。
///
/// 时间字段保留后端返回的 UTC 字符串，页面用 `formatLosAngelesDateTime` 显示。
library;

/// 导入任务列表的筛选项；[apiValue] 是 2.11.2 的 `filter` 取值。
enum SolfeggioImportFilter {
  all('ALL', '全部'),
  delayed('DELAYED', '卡住的'),
  failed('FAILED', '失败的'),
  waitingConfirm('WAITING_CONFIRM', '待用户检查');

  const SolfeggioImportFilter(this.apiValue, this.label);

  /// 传给后端的取值。
  final String apiValue;

  /// 页面筛选标签。
  final String label;
}

/// 导入状态条（2.11.1）：识别服务在线情况、排队 / 卡住数、最久等待、24 小时失败数。
class SolfeggioImportSummary {
  const SolfeggioImportSummary({
    required this.workerOnline,
    required this.queuedCount,
    required this.delayedCount,
    required this.failedLast24h,
    this.workerLastSeenAt,
    this.longestWaitSeconds,
    this.checkedAt,
  });

  /// 最近 5 分钟内有识别服务联系过。
  final bool workerOnline;

  /// 识别服务最后联系时间（UTC），从没联系过为空。
  final String? workerLastSeenAt;

  /// 排队中的任务数（不管等了多久）。
  final int queuedCount;

  /// 其中卡住的任务数。
  final int delayedCount;

  /// 排队中等得最久的已等秒数；没有排队为空。
  final int? longestWaitSeconds;

  /// 最近 24 小时失败数。
  final int failedLast24h;

  /// 这组数字的计算时间（UTC），页面显示为“更新于”。
  final String? checkedAt;

  factory SolfeggioImportSummary.fromJson(Map<String, dynamic> json) {
    return SolfeggioImportSummary(
      workerOnline: json['workerOnline'] == true,
      workerLastSeenAt: _text(json['workerLastSeenAt']),
      queuedCount: (json['queuedCount'] as num?)?.toInt() ?? 0,
      delayedCount: (json['delayedCount'] as num?)?.toInt() ?? 0,
      longestWaitSeconds: (json['longestWaitSeconds'] as num?)?.toInt(),
      failedLast24h: (json['failedLast24h'] as num?)?.toInt() ?? 0,
      checkedAt: _text(json['checkedAt']),
    );
  }
}

/// 导入任务列表的一行（2.11.2）。不含曲谱名、文件名、邮箱。
class SolfeggioImportTaskItem {
  const SolfeggioImportTaskItem({
    required this.id,
    required this.userId,
    required this.osType,
    required this.sourceType,
    required this.status,
    required this.queueDelayed,
    required this.retryCount,
    this.nickname,
    this.appVersion,
    this.createdAt,
    this.waitingSeconds,
    this.errorCode,
    this.errorMessage,
  });

  /// 任务号。
  final String id;

  /// 用户号，点击打开用户详情。
  final String userId;

  /// 昵称，可空。
  final String? nickname;

  /// 建任务时的系统：IOS / ANDROID / UNKNOWN。
  final String osType;

  /// 建任务时的 App 版本，可空。
  final String? appVersion;

  /// MIDI / IMAGE / PDF。
  final String sourceType;

  /// 任务状态（契约 §3.2）。
  final String status;

  /// 创建时间（UTC）。
  final String? createdAt;

  /// 是否卡住；页面在状态旁加红色“卡住”。
  final bool queueDelayed;

  /// 正在排队时已等秒数；不在排队为空。
  final int? waitingSeconds;

  /// 已处理次数。
  final int retryCount;

  /// 失败分类。
  final String? errorCode;

  /// 失败说明。
  final String? errorMessage;

  factory SolfeggioImportTaskItem.fromJson(Map<String, dynamic> json) {
    return SolfeggioImportTaskItem(
      id: '${json['id'] ?? ''}',
      userId: '${json['userId'] ?? ''}',
      nickname: _text(json['nickname']),
      osType: _text(json['osType']) ?? 'UNKNOWN',
      appVersion: _text(json['appVersion']),
      sourceType: '${json['sourceType'] ?? ''}',
      status: '${json['status'] ?? ''}',
      createdAt: _text(json['createdAt']),
      queueDelayed: json['queueDelayed'] == true,
      waitingSeconds: (json['waitingSeconds'] as num?)?.toInt(),
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
      errorCode: _text(json['errorCode']),
      errorMessage: _text(json['errorMessage']),
    );
  }

  /// 系统列文案；本版之前的任务没有记录，显示“未知”。
  String get osLabel => switch (osType.toUpperCase()) {
    'IOS' => 'iOS',
    'ANDROID' => 'Android',
    _ => '未知',
  };

  /// App 版本列文案；没记到显示“未知”。
  String get appVersionLabel => appVersion ?? '未知';

  /// 来源列文案。
  String get sourceLabel => switch (sourceType.toUpperCase()) {
    'MIDI' => 'MIDI',
    'IMAGE' => '图片',
    'PDF' => 'PDF',
    _ => sourceType.isEmpty ? '-' : sourceType,
  };

  /// 状态列文案。
  String get statusLabel => switch (status.toUpperCase()) {
    'UPLOADING' => '上传中',
    'PARSING' => '解析中',
    'RECOGNIZING' => '识别中',
    'ANALYZING' => '分析中',
    'GENERATING' => '生成中',
    'WAITING_CONFIRM' => '待用户检查',
    'READY' => '已完成',
    'FAILED' => '失败',
    'CANCELLED' => '已取消',
    _ => status.isEmpty ? '-' : status,
  };

  /// 失败原因列：失败说明 → 失败分类 → “—”。
  String get failureLabel => errorMessage ?? errorCode ?? '—';
}

String? _text(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}
