import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/admin_ui.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/models/solfeggio_score_models.dart';
import 'package:lumen_labs_admin/pages/page_helpers.dart';
import 'package:lumen_labs_admin/pages/shell_page.dart';

void main() {
  group('真实数据模型', () {
    test('仪表盘解析汇总、趋势与提醒', () {
      final overview = AdminDashboardOverview.fromJson({
        'summary': {
          'totalUsers': 12,
          'newUsersToday': 2,
          'loginUsersToday': 5,
          'ordersToday': 3,
          'revenueTodayCents': 9900,
          'smsSentToday': 7,
          'smsLoginSuccessRate': 0.75,
        },
        'userTrend': [
          {'date': '2026-08-25', 'label': '08-25', 'value': 2},
        ],
        'orderTrend': [
          {'date': '2026-08-25', 'label': '08-25', 'value': 3},
        ],
        'alerts': [
          {
            'severity': 'WARN',
            'type': 'PAYMENT',
            'message': '存在失败订单',
            'targetId': 'O-1',
          },
        ],
        'range': {'from': '2026-08-19', 'to': '2026-08-25'},
        'updatedAt': '2026-08-25T08:00:00',
        'comparisons': {
          'newUsersToday': {'deltaRate': 0.25, 'comparisonLabel': '较昨日'},
        },
        'appStatus': {
          'appCode': 'solfeggio',
          'displayName': '钢琴视奏',
          'latestVersion': '2.3.1',
          'versionPolicyEnabled': true,
          'apiStatus': 'AVAILABLE',
        },
      });

      expect(overview.summary.totalUsers, 12);
      expect(overview.summary.smsLoginSuccessRate, 0.75);
      expect(overview.userTrend.single.value, 2);
      expect(overview.alerts.single.targetId, 'O-1');
      expect(overview.range.from, '2026-08-19');
      expect(overview.comparisons['newUsersToday']?.deltaRate, 0.25);
      expect(overview.appStatus.latestVersion, '2.3.1');
    });

    test('订单详情只解析管理端安全字段', () {
      final order = AdminPaymentOrderRecord.fromJson({
        'orderNo': 'O-1',
        'userId': 'U-1',
        'userPhoneMasked': '138****5678',
        'userStatus': 'ACTIVE',
        'productId': 'P-1',
        'productCode': 'vip.month',
        'productType': 'MEMBERSHIP',
        'productName': '月度会员',
        'amountCents': 3000,
        'currency': 'CNY',
        'channel': 'APPLE',
        'status': 'PAID',
        'providerOrderNo': 'A-1',
        'hiddenFromUser': true,
      });

      expect(order.userPhoneMasked, '138****5678');
      expect(order.hiddenFromUser, isTrue);
      expect(order.amountCents, 3000);
    });

    test('Offer Hunter 详情保留正文块避免空正文覆盖', () {
      final point = OfferHunterPoint.fromJson({
        'pointId': 'kp-1',
        'categoryId': 'android',
        'moduleId': 'm-1',
        'title': 'Activity 生命周期',
        'summary': '摘要',
        'tags': ['Android'],
        'difficulty': 'medium',
        'estimatedMinutes': 15,
        'published': true,
        'questionCount': 2,
        'sortOrder': 10,
        'blocks': [
          {'type': 'paragraph', 'content': '完整正文'},
        ],
      });

      expect(point.detail, '完整正文');
      expect(point.published, isTrue);
    });

    test('分页模型保留页码、总数和是否有下一页', () {
      final result = PageResult<BackendUserListItem>.fromJson({
        'items': [
          {'id': 'U-1', 'availablePoints': 10, 'frozenPoints': 2},
        ],
        'page': 2,
        'pageSize': 20,
        'total': 45,
        'hasMore': true,
      }, BackendUserListItem.fromJson);

      expect(result.items.single.id, 'U-1');
      expect(result.page, 2);
      expect(result.total, 45);
      expect(result.hasMore, isTrue);
    });

    test('用户 360 详情解析 profile、最近反馈与注销状态', () {
      final detail = BackendUserDetail.fromJson({
        'account': {'id': 'U-1', 'appCode': 'solfeggio'},
        'profile': {'nickname': '晨曦的琴声', 'inviteCode': 'PIANO'},
        'points': {'availablePoints': 1280, 'frozenPoints': 20},
        'membership': {'status': 'ACTIVE'},
        'stats': {'orderCount': 2, 'feedbackCount': 1},
        'recentOrders': [],
        'recentFeedbacks': [
          {
            'id': 'F-1',
            'type': 'BUG',
            'content': '拍子高亮错位',
            'status': 'PENDING',
          },
        ],
        'accountDeletion': {
          'status': 'PENDING',
          'requestedAt': '2026-09-17T08:00:00',
          'eraseAfter': '2026-10-17T08:00:00',
        },
      });

      expect(detail.profile.nickname, '晨曦的琴声');
      expect(detail.profile.inviteCode, 'PIANO');
      expect(detail.recentFeedbacks.single.content, '拍子高亮错位');
      expect(detail.accountDeletion?.status, 'PENDING');
      expect(detail.accountDeletion?.eraseAfter, '2026-10-17T08:00:00');
    });

    test('谱面 JSON 往返保留未知顶层字段', () {
      final document = SolfeggioScoreDocument.fromJson({
        'schemaVersion': '1.0',
        'title': '小星星',
        'keySignature': 'C',
        'bpm': 100,
        'timeSignature': {'numerator': 4, 'denominator': 4},
        'measureBeats': {'1': 4},
        'phoneMelody': [
          {
            'id': 'n1',
            'label': 'C4',
            'midi': 60,
            'measure': 1,
            'beat': 0,
            'duration': 1,
            'hand': 'right',
          },
        ],
        'grandStaff': [],
        'segments': [],
        'futureExtension': {'enabled': true},
      });

      document.bpm = 108;
      final roundTrip = document.toJson();
      expect(roundTrip['bpm'], 108);
      expect(roundTrip['futureExtension'], {'enabled': true});
      expect(
        SolfeggioScoreDocument.fromJson(roundTrip).phoneMelody.single.id,
        'n1',
      );
    });

    test('旧版手机与大谱表结构可转换为当前规范', () {
      final phone = SolfeggioScoreDocument.fromJson({
        'version': 1,
        'phoneMelody': [
          {
            'bar': 1,
            'notes': [64, 65, 67],
          },
        ],
        'targetGroups': [],
      });
      expect(phone.phoneMelody.map((note) => note.label), ['E4', 'F4', 'G4']);
      expect(phone.phoneMelody.map((note) => note.measure), everyElement(1));
      expect(phone.toJson()['version'], 1);

      final piano = SolfeggioScoreDocument.fromJson({
        'grandStaff': {
          'rightHand': [
            [64],
            [65],
          ],
          'leftHand': [
            [48, 55],
          ],
        },
      });
      expect(piano.grandStaff, hasLength(2));
      expect(piano.grandStaff.first.notes, hasLength(3));
      expect(
        piano.grandStaff.first.notes.map((note) => note.hand),
        containsAll(['right', 'left']),
      );
    });
  });

  group('App 隔离与导航', () {
    test('仓储只保留服务端支持的三个 App', () async {
      final api = _FakeApiClient();
      final repository = AdminRepository(api: api, operator: 'admin');

      final apps = await repository.loadAppOptions();

      expect(
        apps.map((item) => item.appCode),
        orderedEquals(['android_interview', 'zhixingli', 'solfeggio']),
      );
      expect(repository.selectedAppCode, 'android_interview');
    });

    test('切换 App 清空旧缓存并更新 X-App-Code 来源', () {
      final api = _FakeApiClient();
      final repository = AdminRepository(api: api, operator: 'operator')
        ..aiModelProviders = const [
          AiModelProvider(
            id: '1',
            providerCode: 'provider',
            providerName: 'Provider',
            logoUrl: '',
            status: 1,
            sortOrder: 1,
            remark: '',
          ),
        ];

      repository.switchAppCode('zhixingli');

      expect(repository.selectedAppCode, 'zhixingli');
      expect(api.appCode, 'zhixingli');
      expect(repository.aiModelProviders, isEmpty);
    });

    test('App 专属导航严格按 schema 展示', () {
      final android = visibleAdminSectionsForAppCode('android_interview');
      final zhixingli = visibleAdminSectionsForAppCode('zhixingli');
      final solfeggio = visibleAdminSectionsForAppCode('solfeggio');

      expect(android, contains(AdminSection.offerHunter));
      expect(android, isNot(contains(AdminSection.solfeggioCatalog)));
      expect(zhixingli, isNot(contains(AdminSection.offerHunter)));
      expect(zhixingli, isNot(contains(AdminSection.solfeggioCatalog)));
      expect(solfeggio, contains(AdminSection.solfeggioCatalog));
      expect(solfeggio, isNot(contains(AdminSection.offerHunter)));
    });

    test('失败重试复用幂等键，成功后下一次操作生成新键', () {
      final repository = AdminRepository(
        api: _FakeApiClient(),
        operator: 'operator',
      );

      const signature = 'points:U-1:INCREASE:10:运营补偿';
      final first = repository.idempotencyKeyFor(signature);
      final retry = repository.idempotencyKeyFor(signature);
      repository.completeIdempotency(signature);
      final next = repository.idempotencyKeyFor(signature);

      expect(retry, first);
      expect(next, isNot(first));
      expect(first, contains('android_interview'));
    });
  });

  test('只有 admin 显示超级管理员能力', () {
    expect(
      AdminRepository(api: _FakeApiClient(), operator: 'admin').isSuperAdmin,
      isTrue,
    );
    expect(
      AdminRepository(api: _FakeApiClient(), operator: 'ops').isSuperAdmin,
      isFalse,
    );
  });

  group('HTTP 鉴权与请求头', () {
    test('401 清除访问令牌并触发返回登录页回调', () async {
      final adapter = _StubAdapter((request, _) async {
        expect(request.headers['Authorization'], 'Bearer expired');
        return _response(401, {'code': 401, 'message': '登录已过期'});
      });
      var unauthorized = false;
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'expired',
        httpClientAdapter: adapter,
      )..onUnauthorized = () => unauthorized = true;

      await expectLater(
        api.me(),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );

      expect(api.token, isNull);
      expect(unauthorized, isTrue);
    });

    test('403 保留会话并返回权限提示', () async {
      final adapter = _StubAdapter((request, _) async {
        return _response(403, {'code': 403, 'message': '仅超级管理员可执行'});
      });
      var unauthorized = false;
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'valid',
        httpClientAdapter: adapter,
      )..onUnauthorized = () => unauthorized = true;

      await expectLater(
        api.me(),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 403)
              .having((error) => error.message, 'message', '仅超级管理员可执行'),
        ),
      );

      expect(api.token, 'valid');
      expect(unauthorized, isFalse);
    });

    test('写请求发送 App、鉴权和幂等请求头', () async {
      final adapter = _StubAdapter((request, _) async {
        expect(request.method, 'PATCH');
        expect(request.path, '/api/admin/users/U-1/status');
        expect(request.headers['X-App-Code'], 'solfeggio');
        expect(request.headers['Authorization'], 'Bearer token');
        expect(request.headers['Idempotency-Key'], 'retry-key');
        final payload = request.data as Map<String, Object?>;
        expect(payload['reason'], '风控复核');
        return _response(200, {'code': 200, 'data': null});
      });
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'token',
        appCode: 'solfeggio',
        httpClientAdapter: adapter,
      );

      await api.changeUserStatus(
        userId: 'U-1',
        status: 'FROZEN',
        reason: '风控复核',
        idempotencyKey: 'retry-key',
      );
    });

    test('撤销注销请求携带原因与幂等键', () async {
      final adapter = _StubAdapter((request, _) async {
        expect(request.method, 'POST');
        expect(request.path, '/api/admin/users/U-1/delete-request/cancel');
        expect(request.headers['X-App-Code'], 'solfeggio');
        expect(request.headers['Authorization'], 'Bearer token');
        expect(request.headers['Idempotency-Key'], 'cancel-key');
        expect((request.data as Map<String, Object?>)['reason'], '用户核验后申请恢复');
        return _response(200, {'code': 200, 'data': null});
      });
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'token',
        appCode: 'solfeggio',
        httpClientAdapter: adapter,
      );

      await api.cancelUserDeletion(
        userId: 'U-1',
        reason: '用户核验后申请恢复',
        idempotencyKey: 'cancel-key',
      );
    });

    test('钢琴音色直传失败会立即回报稳定原因分类', () async {
      final adapter = _StubAdapter((request, _) async {
        expect(request.method, 'POST');
        expect(request.path, '/api/admin/solfeggio/soundfonts/7/upload-failed');
        expect(request.headers['X-App-Code'], 'solfeggio');
        expect(request.headers['Authorization'], 'Bearer token');
        expect(
          (request.data as Map<String, Object?>)['reason'],
          'DIRECT_UPLOAD_NETWORK_ERROR',
        );
        return _response(200, {
          'code': 200,
          'data': {
            'id': 7,
            'status': 'FAILED',
            'filename': 'piano.sf2',
            'sizeBytes': 1024,
            'failureReason': 'DIRECT_UPLOAD_NETWORK_ERROR',
          },
        });
      });
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'token',
        appCode: 'solfeggio',
        httpClientAdapter: adapter,
      );
      final repository = AdminRepository(api: api, operator: 'admin');

      final release = await repository.failPianoSoundfontUpload(
        id: 7,
        reason: 'DIRECT_UPLOAD_NETWORK_ERROR',
      );

      expect(release.status, 'FAILED');
      expect(release.failureReason, 'DIRECT_UPLOAD_NETWORK_ERROR');
      expect(repository.pianoSoundfonts.single.id, 7);
      expect(repository.pianoSoundfonts.single.status, 'FAILED');
    });

    test('工作台日期与曲库组合筛选按契约发送', () async {
      var requestIndex = 0;
      final adapter = _StubAdapter((request, _) async {
        requestIndex += 1;
        if (requestIndex == 1) {
          expect(request.path, '/api/admin/dashboard/overview');
          expect(request.queryParameters['from'], '2026-09-01');
          expect(request.queryParameters['to'], '2026-09-07');
          return _response(200, {
            'code': 200,
            'data': {
              'summary': {},
              'userTrend': [],
              'orderTrend': [],
              'alerts': [],
            },
          });
        }
        expect(request.path, '/api/admin/solfeggio/songs');
        expect(request.queryParameters['difficulty'], 'EASY');
        expect(request.queryParameters['level'], 2);
        expect(request.queryParameters['onlineStatus'], 'PUBLISHED');
        expect(request.queryParameters['copyrightStatus'], 'PUBLIC_DOMAIN');
        return _response(200, {
          'code': 200,
          'data': {
            'items': [],
            'page': 1,
            'pageSize': 10,
            'total': 0,
            'hasMore': false,
          },
        });
      });
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'token',
        appCode: 'solfeggio',
        httpClientAdapter: adapter,
      );

      await api.dashboardOverview(
        from: DateTime(2026, 9),
        to: DateTime(2026, 9, 7),
      );
      await api.solfeggioSongs(
        pageSize: 10,
        difficulty: 'EASY',
        level: 2,
        onlineStatus: 'PUBLISHED',
        copyrightStatus: 'PUBLIC_DOMAIN',
      );
      expect(requestIndex, 2);
    });
  });

  testWidgets('高风险确认必须填写原因并返回去空格后的内容', (tester) async {
    String? confirmedReason;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                confirmedReason = await askReason(
                  context,
                  title: '冻结用户',
                  message: '冻结后令牌立即失效',
                  confirmLabel: '确认冻结',
                  danger: true,
                );
              },
              child: const Text('操作'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认冻结'));
    await tester.pump();
    expect(find.text('请填写操作原因'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  风控复核  ');
    await tester.tap(find.text('确认冻结'));
    await tester.pumpAndSettle();
    expect(confirmedReason, '风控复核');
  });

  testWidgets('空数据和错误状态提供明确反馈', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ErrorBanner(message: '服务暂不可用'),
              EmptyState(label: '暂无订单数据'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('服务暂不可用'), findsOneWidget);
    expect(find.text('暂无订单数据'), findsOneWidget);
  });
}

ResponseBody _response(int statusCode, Map<String, Object?> body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(
    RequestOptions request,
    Stream<Uint8List>? requestStream,
  )
  handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options, requestStream);

  @override
  void close({bool force = false}) {}
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient()
    : super(baseUrl: 'http://localhost:8080', appCode: 'android_interview');

  @override
  Future<List<AdminAppOption>> adminApps() async => const [
    AdminAppOption(
      appCode: 'android_interview',
      schema: 'android_interview',
      defaultFlag: true,
    ),
    AdminAppOption(appCode: 'zhixingli', schema: 'zhixingli'),
    AdminAppOption(appCode: 'solfeggio', schema: 'solfeggio'),
    AdminAppOption(appCode: 'legacy_app', schema: 'legacy_app'),
  ];
}
