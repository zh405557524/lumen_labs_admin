import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/app_config.dart';

void main() {
  group('后台服务地址', () {
    test('规范化根地址并移除尾部斜杠', () {
      expect(
        normalizeAdminApiBaseUrl(' https://www.lumentrain.com/ '),
        'https://www.lumentrain.com',
      );
    });

    test('拒绝带路径、查询参数或非 HTTP 协议的地址', () {
      expect(
        () => normalizeAdminApiBaseUrl('https://www.lumentrain.com/admin/'),
        throwsFormatException,
      );
      expect(
        () => normalizeAdminApiBaseUrl('https://www.lumentrain.com?from=x'),
        throwsFormatException,
      );
      expect(
        () => normalizeAdminApiBaseUrl('file:///tmp/admin'),
        throwsFormatException,
      );
    });

    test('正式环境忽略历史缓存并锁定发布地址', () {
      expect(
        resolveInitialAdminApiBaseUrl(
          defaultBaseUrl: 'https://www.lumentrain.com',
          savedBaseUrl: 'http://localhost:8080',
          lockToDefault: true,
        ),
        'https://www.lumentrain.com',
      );
    });

    test('本地开发默认使用 8081 并忽略旧的 localhost:8080 缓存', () {
      final localDefault = AdminBuildConfig.defaultApiBaseUrl;
      expect(localDefault, 'http://localhost:8081');
      expect(
        resolveInitialAdminApiBaseUrl(
          defaultBaseUrl: localDefault,
          savedBaseUrl: 'http://localhost:8080',
          lockToDefault: false,
        ),
        localDefault,
      );
    });

    test('非正式环境保留合法的调试服务地址', () {
      expect(
        resolveInitialAdminApiBaseUrl(
          defaultBaseUrl: 'http://localhost:8081',
          savedBaseUrl: 'http://192.168.1.20:8080',
          lockToDefault: false,
        ),
        'http://192.168.1.20:8080',
      );
    });
  });
}
