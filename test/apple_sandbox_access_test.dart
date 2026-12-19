import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/pages/common/apple_sandbox_access_panel.dart';

void main() {
  test(
    'repository requests use current App, admin token and independent route',
    () async {
      final requests = <RequestOptions>[];
      final api = ApiClient(
        baseUrl: 'http://localhost',
        appCode: 'solfeggio',
        token: 'test-admin',
        httpClientAdapter: _Adapter((request) {
          requests.add(request);
          final enabled = (request.data as Map?)?['enabled'] == true;
          return ResponseBody.fromString(
            jsonEncode({
              'code': 200,
              'data': {
                'supported': true,
                'enabled': enabled,
                'sandboxPayAllowed': enabled,
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }),
      );
      final repository = AdminRepository(api: api, operator: 'admin');
      expect((await repository.reviewSandboxAllUsers()).enabled, isFalse);
      expect(
        (await repository.changeReviewSandboxAllUsers(
          enabled: true,
          reason: '联调确认',
        )).sandboxPayAllowed,
        isTrue,
      );
      expect(
        (await repository.changeReviewSandboxAllUsers(
          enabled: false,
          reason: '恢复限制',
        )).enabled,
        isFalse,
      );
      expect(requests.map((r) => r.method), ['GET', 'PATCH', 'PATCH']);
      for (final r in requests) {
        expect(r.path, '/api/admin/review-account/sandbox-all-users');
        expect(r.headers['X-App-Code'], 'solfeggio');
        expect(r.headers['Authorization'], 'Bearer test-admin');
      }
      expect(requests[1].data, {'enabled': true, 'reason': '联调确认'});
      expect(requests[2].data, {'enabled': false, 'reason': '恢复限制'});
    },
  );

  testWidgets(
    'cancel preserves switch; confirm waits for server and avoids duplicate writes',
    (tester) async {
      final api = _FakeApi();
      await _mount(tester, api);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(api.writeCount, 0);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), ' 普通账号测试 ');
      await tester.tap(find.text('确认开启'));
      await tester.pump();
      expect(api.writeCount, 1);
      expect(api.lastReason, '普通账号测试');
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      api.pending.complete(
        const AdminReviewSandboxAccess(
          supported: true,
          enabled: true,
          sandboxPayAllowed: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      expect(find.text('已保存：请开启沙盒总开关后生效'), findsOneWidget);
    },
  );

  testWidgets(
    'failed save does not report enabled or overwrite previous server state',
    (tester) async {
      final api = _FakeApi();
      await _mount(tester, api);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), '沙盒测试');
      await tester.tap(find.text('确认开启'));
      await tester.pump();
      api.pending.completeError(const ApiException('服务器拒绝修改'));
      await tester.pumpAndSettle();
      expect(find.text('服务器拒绝修改'), findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
    },
  );

  testWidgets('ordinary admin can inspect but cannot change the policy', (
    tester,
  ) async {
    await _mount(tester, _FakeApi(), operator: 'operator');
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
    expect(find.text('仅超级管理员可修改此配置。'), findsOneWidget);
  });

  testWidgets(
    'changing App while confirmation is open never writes another App',
    (tester) async {
      final api = _FakeApi();
      final repository = await _mount(tester, api);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      repository.selectedAppCode = 'android_interview';
      api.appCode = 'android_interview';
      await tester.enterText(find.byType(TextField), '切换期间测试');
      await tester.tap(find.text('确认开启'));
      await tester.pumpAndSettle();
      expect(api.writeCount, 0);
    },
  );
}

Future<AdminRepository> _mount(
  WidgetTester tester,
  _FakeApi api, {
  String operator = 'admin',
}) async {
  final repository = AdminRepository(api: api, operator: operator);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: AppleSandboxAccessPanel(
            repository: repository,
            sandboxMasterEnabled: true,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: 'http://localhost', appCode: 'solfeggio');
  final pending = Completer<AdminReviewSandboxAccess>();
  int writeCount = 0;
  String? lastReason;
  @override
  Future<AdminReviewSandboxAccess> reviewSandboxAllUsers() async =>
      const AdminReviewSandboxAccess(
        supported: true,
        enabled: false,
        sandboxPayAllowed: false,
      );
  @override
  Future<AdminReviewSandboxAccess> changeReviewSandboxAllUsers({
    required bool enabled,
    required String reason,
  }) {
    writeCount++;
    lastReason = reason;
    return pending.future;
  }
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final ResponseBody Function(RequestOptions) handler;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => handler(options);
  @override
  void close({bool force = false}) {}
}
