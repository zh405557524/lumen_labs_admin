import '../models/admin_models.dart';

class AdminBuildConfig {
  static const _configuredApiBaseUrl = String.fromEnvironment(
    'ADMIN_API_BASE_URL',
  );

  static const environmentName = String.fromEnvironment('ADMIN_ENV');

  /// 后台接口默认地址。
  ///
  /// 正式构建优先使用 `ADMIN_API_BASE_URL`；未显式配置时，非本地域名部署
  /// 自动使用当前页面同源地址，本地开发仍回落到 `localhost:8081`。
  static String get defaultApiBaseUrl {
    final configured = _configuredApiBaseUrl.trim();
    if (configured.isNotEmpty) {
      return normalizeAdminApiBaseUrl(configured);
    }

    final pageUri = Uri.base;
    if ((pageUri.scheme == 'http' || pageUri.scheme == 'https') &&
        pageUri.host.isNotEmpty &&
        !isLoopbackAdminHost(pageUri.host)) {
      return pageUri.origin;
    }
    return 'http://localhost:8081';
  }

  static EnvironmentType? get environment {
    final value = environmentName.trim().toLowerCase();
    return switch (value) {
      'dev' => EnvironmentType.dev,
      'test' || 'stage' || 'staging' => EnvironmentType.test,
      'prod' || 'production' => EnvironmentType.prod,
      _ => null,
    };
  }

  /// 正式构建锁定服务端地址，避免管理员凭据被提交到其他站点。
  static bool get locksApiBaseUrl => environment == EnvironmentType.prod;
}

/// 校验并规范化后台服务地址，只允许 HTTP(S) 源地址。
String normalizeAdminApiBaseUrl(String value) {
  final trimmed = value.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw const FormatException('后端地址必须是有效的 HTTP(S) 根地址');
  }
  return uri.origin;
}

/// 判断是否为浏览器所在设备的回环地址。
bool isLoopbackAdminHost(String host) {
  final normalized = host.trim().toLowerCase();
  return normalized == 'localhost' ||
      normalized == '127.0.0.1' ||
      normalized == '::1';
}

/// 根据构建环境和历史缓存选择启动时使用的后台服务地址。
String resolveInitialAdminApiBaseUrl({
  required String defaultBaseUrl,
  required String? savedBaseUrl,
  required bool lockToDefault,
}) {
  final normalizedDefault = normalizeAdminApiBaseUrl(defaultBaseUrl);
  if (lockToDefault || savedBaseUrl == null || savedBaseUrl.trim().isEmpty) {
    return normalizedDefault;
  }

  late final String normalizedSaved;
  try {
    normalizedSaved = normalizeAdminApiBaseUrl(savedBaseUrl);
  } on FormatException {
    return normalizedDefault;
  }

  final savedUri = Uri.parse(normalizedSaved);
  final defaultUri = Uri.parse(normalizedDefault);
  if (!isLoopbackAdminHost(defaultUri.host) &&
      isLoopbackAdminHost(savedUri.host)) {
    return normalizedDefault;
  }

  final sameHostAsDefault = savedUri.host == defaultUri.host;
  final savedUsesDirectBackendPort = savedUri.hasPort && savedUri.port == 8080;
  final defaultUsesProxyPort = !defaultUri.hasPort || defaultUri.port != 8080;
  if (sameHostAsDefault && savedUsesDirectBackendPort && defaultUsesProxyPort) {
    return normalizedDefault;
  }
  return normalizedSaved;
}
