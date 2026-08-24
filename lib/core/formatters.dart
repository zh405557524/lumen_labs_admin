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
