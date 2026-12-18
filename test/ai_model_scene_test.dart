import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/pages/common/ai_billing_page.dart';

/// fix5 F5-1：AI 模型新增、编辑带上业务场景 sceneCode。
void main() {
  group('AI 模型业务场景', () {
    test('按后端字段解析 sceneCode，提交时带上，其他字段不变', () {
      final config = AiModelConfig.fromJson(_modelJson());
      expect(config.sceneCode, 'melodeer.create');
      expect(config.toPayload(), {
        'sceneCode': 'melodeer.create',
        'capabilityType': 'MUSIC',
        'providerCode': 'kie',
        'modelCode': 'V6',
        'modelName': 'Kie 音乐 V6',
        'paramsJson': '{}',
        'chargeItemCode': 'melodeer.create',
        'defaultFlag': true,
        'enabled': true,
        'sortOrder': 0,
        'remark': '',
      });
      final legacy = AiModelConfig.fromJson(_modelJson()..remove('sceneCode'));
      expect(legacy.sceneCode, '');
    });

    test('场景选项来自已有计费项和已有模型，去重并保证编辑回显', () {
      final repository = AdminRepository(
        api: ApiClient(baseUrl: 'http://localhost'),
        operator: 'admin',
      );
      repository.billingItems = [
        _billingItem('melodeer.lyrics', '小鹿写歌帮写歌词'),
        _billingItem('melodeer.create', '小鹿写歌生成'),
      ];
      repository.aiModels = [
        AiModelConfig.fromJson(_modelJson()),
        AiModelConfig.fromJson(_modelJson(sceneCode: 'legacy.scene')),
      ];
      final options = repository.aiModelSceneOptions(current: 'editing.scene');
      expect(options.map((item) => item.code), [
        'editing.scene',
        'legacy.scene',
        'melodeer.create',
        'melodeer.lyrics',
      ]);
      expect(options[2].label, '小鹿写歌生成（melodeer.create）');
      expect(options.first.label, 'editing.scene');
    });

    test('钢琴视奏（android_interview）保存模型：路径、请求头不变，只多带 sceneCode', () async {
      for (final appCode in ['android_interview', 'solfeggio', 'melodeer']) {
        Map<String, Object?>? sent;
        RequestOptions? request;
        final api = ApiClient(
          baseUrl: 'http://localhost',
          token: 'token',
          appCode: appCode,
          httpClientAdapter: _StubAdapter((options) async {
            request = options;
            sent = Map<String, Object?>.from(options.data as Map);
            return _ok(_modelJson(sceneCode: 'piano.scene'));
          }),
        );
        final config = AiModelConfig.fromJson(
          _modelJson(sceneCode: 'piano.scene'),
        );
        await api.saveAiModel(item: config);
        expect(request!.method, 'PUT');
        expect(request!.path, '/api/admin/ai-models/9');
        expect(request!.headers['X-App-Code'], appCode);
        expect(sent!['sceneCode'], 'piano.scene');
        expect(sent!.keys.toSet(), {
          'sceneCode',
          'capabilityType',
          'providerCode',
          'modelCode',
          'modelName',
          'paramsJson',
          'chargeItemCode',
          'defaultFlag',
          'enabled',
          'sortOrder',
          'remark',
        });
      }
    });

    testWidgets('编辑模型回显场景并原样提交；新增未选场景不提交', (tester) async {
      tester.view.physicalSize = const Size(1600, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final writes = <RequestOptions>[];
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'token',
        appCode: 'android_interview',
        httpClientAdapter: _StubAdapter((options) async {
          if (options.method != 'GET') {
            writes.add(options);
            return _ok(Map<String, Object?>.from(options.data as Map));
          }
          return switch (options.path) {
            '/api/admin/ai-models' => _ok([
              _modelJson(sceneCode: 'interview.chat'),
            ]),
            '/api/admin/model-providers' => _ok(<Object?>[]),
            '/api/admin/points/billing-items' => _ok({
              'items': [
                {'id': '1', 'itemCode': 'interview.chat', 'itemName': '面试对话'},
              ],
            }),
            _ => _ok({'items': <Object?>[]}),
          };
        }),
      );
      final repository = AdminRepository(api: api, operator: 'admin');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AiBillingPage(repository: repository, initialTab: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('编辑'));
      await tester.pumpAndSettle();
      expect(find.text('编辑模型'), findsOneWidget);
      expect(find.text('面试对话（interview.chat）'), findsOneWidget);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      expect(writes, hasLength(1));
      expect(writes.single.method, 'PUT');
      expect(writes.single.headers['X-App-Code'], 'android_interview');
      final payload = writes.single.data as Map;
      expect(payload['sceneCode'], 'interview.chat');
      expect(payload['capabilityType'], 'MUSIC');
      expect(payload['chargeItemCode'], 'melodeer.create');
      expect(payload['defaultFlag'], true);

      await tester.tap(find.text('新增'));
      await tester.pumpAndSettle();
      expect(find.text('新增模型'), findsOneWidget);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('请选择业务场景'), findsOneWidget);
      expect(writes, hasLength(1));

      await tester.tap(find.byKey(const ValueKey('ai-model-scene')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('面试对话（interview.chat）').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(writes, hasLength(2));
      expect(writes.last.method, 'POST');
      expect(writes.last.path, '/api/admin/ai-models');
      expect((writes.last.data as Map)['sceneCode'], 'interview.chat');
      expect((writes.last.data as Map)['capabilityType'], 'IMAGE');
    });
  });
}

Map<String, Object?> _modelJson({String sceneCode = 'melodeer.create'}) => {
  'id': '9',
  'sceneCode': sceneCode,
  'capabilityType': 'MUSIC',
  'providerCode': 'kie',
  'providerName': 'Kie',
  'modelCode': 'V6',
  'modelName': 'Kie 音乐 V6',
  'paramsJson': '{}',
  'chargeItemCode': 'melodeer.create',
  'chargeItemName': '小鹿写歌生成',
  'unitType': 'PER_REQUEST',
  'unitPoints': 20,
  'pricingVersion': 1,
  'defaultFlag': true,
  'enabled': true,
  'sortOrder': 0,
  'remark': '',
};

PointBillingItem _billingItem(String code, String name) =>
    PointBillingItem.fromJson({'id': code, 'itemCode': code, 'itemName': name});

ResponseBody _ok(Object? data) => ResponseBody.fromString(
  jsonEncode({'code': 200, 'data': data}),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions request) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}
