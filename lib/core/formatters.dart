import 'package:intl/intl.dart';

import '../models/admin_models.dart';

final _dateTimeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
final _shortDateFormat = DateFormat('yyyy-MM-dd');

String formatDate(Object? value) {
  if (value == null) {
    return '-';
  }
  if (value is DateTime) {
    return _dateTimeFormat.format(value);
  }
  final raw = value.toString();
  if (raw.isEmpty) {
    return '-';
  }
  final parsed = DateTime.tryParse(raw);
  return parsed == null ? raw : _dateTimeFormat.format(parsed.toLocal());
}

String formatShortDate(Object? value) {
  if (value == null) {
    return '-';
  }
  if (value is DateTime) {
    return _shortDateFormat.format(value);
  }
  final raw = value.toString();
  final parsed = DateTime.tryParse(raw);
  return parsed == null ? raw : _shortDateFormat.format(parsed);
}

/// 按原交易币种展示小鹿商店订单，不用内部商品快照补缺。
String formatStorePrice(OrderStorePrice? price) {
  if (price == null) return '—';
  final symbol = switch (price.currency) {
    'CNY' => '¥',
    'USD' => r'$',
    _ => null,
  };
  final amount = NumberFormat.currency(
    locale: 'zh_CN',
    name: price.currency,
    symbol: symbol,
  ).format(price.amountCents / 100);
  return price.historical ? '历史参考价 $amount' : amount;
}

String moneyFromCents(int cents) {
  final amount = cents / 100;
  return cents % 100 == 0
      ? '¥${amount.toStringAsFixed(0)}'
      : '¥${amount.toStringAsFixed(1)}';
}

String percent(double value) => '${(value * 100).toStringAsFixed(1)}%';

String maskPhone(String phone) {
  if (phone.length < 7) {
    return phone;
  }
  return '${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}';
}

DateTime? parseDate(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is DateTime) {
    return value;
  }
  return DateTime.tryParse(value.toString());
}

String userStatusLabel(UserAccountStatus status) {
  return switch (status) {
    UserAccountStatus.normal => '正常',
    UserAccountStatus.disabled => '禁用',
    UserAccountStatus.deleted => '已删除',
  };
}

String memberStatusLabel(MemberStatus status) {
  return switch (status) {
    MemberStatus.none => '未开通',
    MemberStatus.active => '生效中',
    MemberStatus.expiring => '即将到期',
    MemberStatus.expired => '已过期',
    MemberStatus.cancelled => '已取消',
    MemberStatus.paused => '已暂停',
  };
}

String backendUserStatusLabel(String? status) {
  return switch ((status ?? '').toUpperCase()) {
    'ACTIVE' => '正常',
    'DISABLED' => '禁用',
    'DELETED' => '已删除',
    'DELETE_REQUESTED' => '申请注销',
    _ => status?.isNotEmpty == true ? status! : '-',
  };
}

String smsStatusLabel(String status) {
  return switch (status.toUpperCase()) {
    'SENT' => '已发送',
    'VERIFIED' => '已验证',
    'EXPIRED' => '已过期',
    'FAILED' => '发送失败',
    _ => status.isNotEmpty ? status : '-',
  };
}

String smsProviderLabel(String provider) {
  return switch (provider.toUpperCase()) {
    'LOCAL_TEST' => '本地测试',
    'ALIYUN_SMS' => '阿里云',
    'ALIYUN' => '阿里云',
    'MOCK' => 'MOCK',
    _ => provider.isNotEmpty ? provider : '-',
  };
}

String smsSceneLabel(String scene) {
  return switch (scene.toUpperCase()) {
    'LOGIN' => '登录',
    _ => scene.isNotEmpty ? scene : '-',
  };
}

String pointStatusLabel(PointAccountStatus status) {
  return switch (status) {
    PointAccountStatus.normal => '正常',
    PointAccountStatus.frozen => '冻结',
    PointAccountStatus.cleared => '已清零',
  };
}

EnvironmentType environmentFromBaseUrl(String baseUrl) {
  final lower = baseUrl.toLowerCase();
  if (lower.contains('prod')) {
    return EnvironmentType.prod;
  }
  if (lower.contains('test') || lower.contains('stage')) {
    return EnvironmentType.test;
  }
  return EnvironmentType.dev;
}

String environmentLabel(EnvironmentType environment) {
  return switch (environment) {
    EnvironmentType.dev => 'DEV',
    EnvironmentType.test => 'TEST',
    EnvironmentType.prod => 'PROD',
  };
}

/// 把后端 UTC 时间（ISO 8601 字符串或 [DateTime]）按洛杉矶时间格式化为
/// `yyyy-MM-dd HH:mm`；空值或无法解析时返回 `-`。
///
/// 不引入时区库：美国夏令时从 3 月第二个周日 10:00 UTC（当地 02:00 PST）
/// 到 11 月第一个周日 09:00 UTC（当地 02:00 PDT），期间 UTC−7，其余 UTC−8。
String formatLosAngelesDateTime(Object? utc) {
  final parsed = utc is DateTime
      ? utc
      : (utc == null ? null : DateTime.tryParse(utc.toString()));
  if (parsed == null) return '-';
  final instant = parsed.toUtc();
  final offsetHours = _losAngelesDaylightTime(instant) ? -7 : -8;
  final local = instant.add(Duration(hours: offsetHours));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-'
      '${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

bool _losAngelesDaylightTime(DateTime utc) {
  final start = _nthSundayUtc(utc.year, 3, 2, 10);
  final end = _nthSundayUtc(utc.year, 11, 1, 9);
  return !utc.isBefore(start) && utc.isBefore(end);
}

/// 某年某月第 [nth] 个周日的指定 UTC 小时。
DateTime _nthSundayUtc(int year, int month, int nth, int hourUtc) {
  final first = DateTime.utc(year, month, 1);
  final firstSunday = 1 + (DateTime.sunday - first.weekday) % 7;
  return DateTime.utc(year, month, firstSunday + 7 * (nth - 1), hourUtc);
}

/// 把等待秒数格式化为后台展示文案：空为“—”，不到 60 秒为“不到 1 分钟”，
/// 不到 1 小时为“N 分钟”，否则“H 小时 M 分钟”。
String formatWaitDuration(int? seconds) {
  if (seconds == null) return '—';
  if (seconds < 60) return '不到 1 分钟';
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes 分钟';
  return '${minutes ~/ 60} 小时 ${minutes % 60} 分钟';
}

/// 客户端系统显示名：`IOS` → iOS、`ANDROID` → Android，其他和空都是“未知”。
String osTypeLabel(String? osType) => switch (osType?.toUpperCase()) {
  'IOS' => 'iOS',
  'ANDROID' => 'Android',
  _ => '未知',
};
