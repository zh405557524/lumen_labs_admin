/// 钢琴视奏后台数据概览（AD-02）的数据模型，对应后端接口 2.11.3。
///
/// 数字字段缺失按 0；`generatedAt` 保留后端 UTC 字符串，页面用
/// `formatLosAngelesDateTime` 显示；`fromDate` / `toDate` 已是洛杉矶日期。
library;

import 'admin_models.dart';

/// 概览区间；[apiValue] 是 2.11.3 的 `range` 取值。
enum SolfeggioOverviewRange {
  today('TODAY', '今天'),
  last7Days('LAST_7_DAYS', '近 7 天'),
  last30Days('LAST_30_DAYS', '近 30 天');

  const SolfeggioOverviewRange(this.apiValue, this.label);

  /// 传给后端的取值。
  final String apiValue;

  /// 页面切换标签。
  final String label;
}

/// 占比：[total] 为 0 时返回空（页面不显示占比），否则 0～1。
double? share(int part, int total) => total <= 0 ? null : part / total;

/// 用户数字。
class SolfeggioOverviewUsers {
  const SolfeggioOverviewUsers({
    this.total = 0,
    this.guests = 0,
    this.registered = 0,
    this.newUsers = 0,
    this.activeUsers = 0,
    this.osIos = 0,
    this.osAndroid = 0,
    this.osUnknown = 0,
  });

  /// 累计用户数（服务端账号，含游客，不含测试用户和已注销删除的）。
  final int total;

  /// 其中游客。
  final int guests;

  /// 其中正式账号。
  final int registered;

  /// 区间内新建的账号数。
  final int newUsers;

  /// 区间内打开过 App 的账号数。
  final int activeUsers;

  /// 累计用户中最近一次用 iOS 的。
  final int osIos;

  /// 累计用户中最近一次用 Android 的。
  final int osAndroid;

  /// 累计用户中系统未知的。
  final int osUnknown;

  factory SolfeggioOverviewUsers.fromJson(Map<String, dynamic> json) {
    return SolfeggioOverviewUsers(
      total: _int(json['total']),
      guests: _int(json['guests']),
      registered: _int(json['registered']),
      newUsers: _int(json['newUsers']),
      activeUsers: _int(json['activeUsers']),
      osIos: _int(json['osIos']),
      osAndroid: _int(json['osAndroid']),
      osUnknown: _int(json['osUnknown']),
    );
  }
}

/// 会员数字（不含金额）。
class SolfeggioOverviewMembers {
  const SolfeggioOverviewMembers({
    this.active = 0,
    this.monthly = 0,
    this.quarterly = 0,
    this.yearly = 0,
    this.paidTotal = 0,
    this.refunds = 0,
  });

  /// 现在有效的会员数。
  final int active;

  /// 区间内支付成功的月卡订单数。
  final int monthly;

  /// 区间内支付成功的季卡订单数。
  final int quarterly;

  /// 区间内支付成功的年卡订单数。
  final int yearly;

  /// 区间内支付成功的订单合计。
  final int paidTotal;

  /// 区间内收到的退款数。
  final int refunds;

  factory SolfeggioOverviewMembers.fromJson(Map<String, dynamic> json) {
    final paid = asMap(json['paidOrders']);
    return SolfeggioOverviewMembers(
      active: _int(json['active']),
      monthly: _int(paid['monthly']),
      quarterly: _int(paid['quarterly']),
      yearly: _int(paid['yearly']),
      paidTotal: _int(paid['total']),
      refunds: _int(json['refunds']),
    );
  }
}

/// 导入数字。
class SolfeggioOverviewImports {
  const SolfeggioOverviewImports({
    this.created = 0,
    this.succeeded = 0,
    this.failed = 0,
    this.waitingConfirm = 0,
  });

  /// 区间内新建的导入任务数。
  final int created;

  /// 区间内识别成功（进入待检查）的任务数。
  final int succeeded;

  /// 区间内失败的任务数。
  final int failed;

  /// 现在待用户检查的任务数（不随区间变）。
  final int waitingConfirm;

  factory SolfeggioOverviewImports.fromJson(Map<String, dynamic> json) {
    return SolfeggioOverviewImports(
      created: _int(json['created']),
      succeeded: _int(json['succeeded']),
      failed: _int(json['failed']),
      waitingConfirm: _int(json['waitingConfirm']),
    );
  }
}

/// 练习数字：区间内上传到服务端的完成练习记录。
class SolfeggioOverviewPractice {
  const SolfeggioOverviewPractice({
    this.note = 0,
    this.sightReading = 0,
    this.chord = 0,
    this.song = 0,
    this.total = 0,
  });

  /// 识音。
  final int note;

  /// 视奏。
  final int sightReading;

  /// 和弦。
  final int chord;

  /// 歌曲。
  final int song;

  /// 合计。
  final int total;

  factory SolfeggioOverviewPractice.fromJson(Map<String, dynamic> json) {
    return SolfeggioOverviewPractice(
      note: _int(json['note']),
      sightReading: _int(json['sightReading']),
      chord: _int(json['chord']),
      song: _int(json['song']),
      total: _int(json['total']),
    );
  }
}

/// 数据概览（2.11.3）：区间、四组数字和计算时间。
class SolfeggioOverview {
  const SolfeggioOverview({
    required this.range,
    required this.users,
    required this.members,
    required this.imports,
    required this.practice,
    this.fromDate,
    this.toDate,
    this.generatedAt,
  });

  /// 后端返回的区间，认不出时按请求的区间。
  final SolfeggioOverviewRange range;

  /// 区间起始洛杉矶日期（`YYYY-MM-DD`，含）。
  final String? fromDate;

  /// 区间结束洛杉矶日期（`YYYY-MM-DD`，含）。
  final String? toDate;

  /// 计算时间（UTC）。
  final String? generatedAt;

  final SolfeggioOverviewUsers users;
  final SolfeggioOverviewMembers members;
  final SolfeggioOverviewImports imports;
  final SolfeggioOverviewPractice practice;

  factory SolfeggioOverview.fromJson(
    Map<String, dynamic> json, {
    SolfeggioOverviewRange requested = SolfeggioOverviewRange.today,
  }) {
    final rangeValue = json['range']?.toString();
    return SolfeggioOverview(
      range: SolfeggioOverviewRange.values.firstWhere(
        (item) => item.apiValue == rangeValue,
        orElse: () => requested,
      ),
      fromDate: _text(json['fromDate']),
      toDate: _text(json['toDate']),
      generatedAt: _text(json['generatedAt']),
      users: SolfeggioOverviewUsers.fromJson(asMap(json['users'])),
      members: SolfeggioOverviewMembers.fromJson(asMap(json['members'])),
      imports: SolfeggioOverviewImports.fromJson(asMap(json['imports'])),
      practice: SolfeggioOverviewPractice.fromJson(asMap(json['practice'])),
    );
  }
}

int _int(Object? value) => value is num ? value.toInt() : 0;

String? _text(Object? value) {
  final text = value?.toString();
  return text == null || text.isEmpty ? null : text;
}
