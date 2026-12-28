import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/admin_ui.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/models/melodeer_models.dart';
import 'package:lumen_labs_admin/models/melodeer_mv_switch.dart';
import 'package:lumen_labs_admin/pages/common/ai_billing_page.dart';
import 'package:lumen_labs_admin/pages/common/ai_model_dialog.dart';

const _imageCode = 'gpt-image-2-text-to-image';
const _videoCode = 'minimax-h3/reference-to-video';
const _imageKey = 'kie|$_imageCode';
const _videoKey = 'kie|$_videoCode';
const _videoRow = {
  'provider': 'kie',
  'model': _videoCode,
  'durations': '4-15',
  'maxCells': 6,
  'tiers': [
    {'tier': 'HD', 'resolution': '768P', 'chargeItemCode': 'melodeer.mv.hd'},
  ],
};

/// “模型配置”页切换模型：用会记住改动的假后台走完整流程，不连真接口。
void main() {
  testWidgets('新增 Kie 出视频并设默认：自动填好，先补参数再建模型', (tester) async {
    final server = _FakeServer()..settings['defaultQualityTier'] = 'SD';
    final before = _copy(server.settings);
    await _open(tester, server);
    await _addKieVideo(tester);
    expect(_field(tester, '模型名称'), 'MiniMax H3');
    expect(_field(tester, '参数 JSON'), '{}');
    expect(_value(tester, 'capability'), 'VIDEO');
    expect(_value(tester, 'charge'), 'melodeer.mv');
    expect(find.text(mvPrivacyHint), findsNothing);
    await _tap(tester, '默认模型');
    await _tap(tester, '保存');
    expect(server.writes, isEmpty);
    for (final text in [
      '出视频：从 GRSAI · GRSAI Wan 3.0 换成 Kie.ai · MiniMax H3',
      '换完有：高清 200 积分；没有标清、超清',
      '默认清晰度从标清改成高清',
      '只影响之后新建的 MV，已经在做的照旧用原来的模型',
      'GRSAI · GRSAI Wan 3.0 不会停用',
    ]) {
      expect(find.textContaining(text), findsOneWidget, reason: text);
    }
    await _tap(tester, '确认切换');

    expect(server.calls, [
      'PUT /api/admin/song/mv-settings/parameters',
      'POST /api/admin/ai-models',
    ]);
    // 只多一行、只改默认清晰度，其他字段（含页面不认识的）和原来的行一个不动。
    final expected = _copy(before)..['defaultQualityTier'] = 'HD';
    (expected['videoModels'] as List).add(_videoRow);
    expect(server.settings, expected);
    final video = server.model(_videoKey)!;
    expect(video['sceneCode'], 'melodeer.mv.video');
    expect(video['chargeItemCode'], 'melodeer.mv');
    expect(video['defaultFlag'], true);
    expect(video['enabled'], true);
    expect(server.model('grsai|wan-3.0')!['enabled'], true);
    expect(server.model('grsai|wan-3.0')!['defaultFlag'], false);
    expect(find.text('已保存'), findsOneWidget);
  });

  testWidgets('新增 Kie 出图：填推荐参数，填完仍能改；不设默认就直接保存', (tester) async {
    final server = _FakeServer();
    await _open(tester, server);
    await _tap(tester, '新增');
    await _choose(tester, 'scene', 'melodeer.mv.image');
    await _choose(tester, 'provider', 'kie');
    await _choose(tester, 'model', _imageCode);
    expect(jsonDecode(_field(tester, '参数 JSON')), {
      'aspect_ratio': '9:16',
      'resolution': '1K',
    });
    await tester.enterText(find.widgetWithText(TextField, '模型名称'), '我的名字');
    await _tap(tester, '保存');
    expect(server.calls, ['POST /api/admin/ai-models']);
    expect(server.model(_imageKey)!['modelName'], '我的名字');
    expect(server.model(_imageKey)!['defaultFlag'], false);
    expect(server.model('moai|gpt-image-2.6')!['defaultFlag'], true);
  });

  testWidgets('点“设为默认”切到停用的模型：同时启用，用户原来的参数都不动', (tester) async {
    final server = _FakeServer()
      ..addModel(
        id: 31,
        slot: MvModelSlot.video,
        provider: 'drawstar',
        code: 'wan3.0-video',
        name: '万相 3.0',
        params: '{"seed":7}',
        charge: 'custom.item',
        enabled: false,
        sortOrder: 9,
        remark: '用户备注',
      );
    (server.settings['videoModels'] as List).add({
      ..._videoRow,
      'provider': 'Drawstar',
      'model': 'wan3.0-video',
    });
    final before = _copy(server.settings);
    await _open(tester, server);
    // 两个默认模型没有按钮，只有停用的这一个有。
    await _tap(tester, '设为默认');
    expect(find.textContaining('现在是停用的，会同时启用'), findsOneWidget);
    expect(find.textContaining(mvPrivacyHint), findsOneWidget);
    await _tap(tester, '确认切换');
    expect(server.calls, ['PUT /api/admin/ai-models/31']);
    expect(server.settings, before);
    final model = server.model('drawstar|wan3.0-video')!;
    expect(model['paramsJson'], '{"seed":7}');
    expect(model['chargeItemCode'], 'custom.item');
    expect(model['sortOrder'], 9);
    expect(model['remark'], '用户备注');
    expect(model['enabled'], true);
    expect(model['defaultFlag'], true);
  });

  testWidgets('点“设为默认”切到已有的 Kie：也先补 MV 参数', (tester) async {
    final server = _FakeServer()..addKieVideo();
    await _open(tester, server);
    await _tap(tester, '设为默认');
    await _tap(tester, '确认切换');
    expect(server.calls, [
      'PUT /api/admin/song/mv-settings/parameters',
      'PUT /api/admin/ai-models/50',
    ]);
    expect(server.rows(_videoKey), 1);
  });

  testWidgets('切模型那步失败：说清停在哪，重试不重复建、不重复补', (tester) async {
    final server = _FakeServer()..failCreates = 1;
    await _open(tester, server);
    await _addKieVideo(tester);
    await _tap(tester, '默认模型');
    await _tap(tester, '保存');
    await _tap(tester, '确认切换');
    expect(find.textContaining('已经成了：保存 MV 参数'), findsOneWidget);
    expect(find.textContaining('没成：切换出视频模型（后台出错了）'), findsOneWidget);
    expect(server.model(_videoKey), isNull);

    await _tap(tester, '重试');
    await _tap(tester, '确认切换');
    expect(server.modelCount(_videoKey), 1);
    expect(server.rows(_videoKey), 1);
    expect(server.calls.where((c) => c.contains('mv-settings')).length, 1);
    expect(server.model(_videoKey)!['defaultFlag'], true);
  });

  testWidgets('建好了但回应丢了：重试认出已经建好，不重复新建', (tester) async {
    final server = _FakeServer()..dropCreateReplies = 1;
    await _open(tester, server);
    await _addKieVideo(tester);
    await _tap(tester, '默认模型');
    await _tap(tester, '保存');
    await _tap(tester, '确认切换');
    expect(find.textContaining('网络不通或超时'), findsOneWidget);
    await _tap(tester, '重试');
    expect(find.text('已保存'), findsOneWidget);
    expect(server.modelCount(_videoKey), 1);
    expect(server.writes.length, 2);
  });

  testWidgets('改现用默认的参数失败后重试：真的存上，不误报成功', (tester) async {
    final server = _FakeServer()..failWrites = 1;
    await _open(tester, server);
    await tester.tap(find.byTooltip('编辑').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, '参数 JSON'),
      '{"a":1}',
    );
    await _tap(tester, '保存');
    expect(find.textContaining('没成：保存出视频模型'), findsOneWidget);
    await _tap(tester, '重试');
    expect(server.model('grsai|wan-3.0')!['paramsJson'], '{"a":1}');
  });

  testWidgets('编辑默认模型时换成 Kie：另存一条，原来那条不动', (tester) async {
    final server = _FakeServer();
    final before = _copy(server.model('grsai|wan-3.0')!);
    await _open(tester, server);
    await tester.tap(find.byTooltip('编辑').last);
    await tester.pumpAndSettle();
    expect(find.text(mvPrivacyHint), findsOneWidget);
    await _choose(tester, 'provider', 'kie');
    // 换商家后，原来的模型、名称都清掉。
    expect(_value(tester, 'model'), isNull);
    expect(_field(tester, '模型名称'), '');
    await _choose(tester, 'model', _videoCode);
    expect(find.textContaining('另存成一条新配置'), findsOneWidget);
    await _tap(tester, '保存');
    await _tap(tester, '确认切换');
    expect(server.calls.last, 'POST /api/admin/ai-models');
    expect(server.model('grsai|wan-3.0'), {...before, 'defaultFlag': false});
    expect(server.model(_videoKey)!['defaultFlag'], true);
  });

  testWidgets('换了商家再选回原来的：原来的内容都还原', (tester) async {
    final server = _FakeServer();
    await _open(tester, server);
    await tester.tap(find.byTooltip('编辑').first);
    await tester.pumpAndSettle();
    await _choose(tester, 'provider', 'kie');
    await _choose(tester, 'model', _imageCode);
    await _choose(tester, 'provider', 'moai');
    await _choose(tester, 'model', 'gpt-image-2.6');
    expect(_field(tester, '参数 JSON'), '{"size":"1008x1792"}');
    expect(_field(tester, '模型名称'), 'MoAI GPT Image 2.6');
  });

  testWidgets('手动填的视频模型没有推荐参数：不切，提示去 MV 配置，填的内容还在', (tester) async {
    final server = _FakeServer();
    await _open(tester, server);
    await _tap(tester, '新增');
    await _choose(tester, 'scene', 'melodeer.mv.video');
    await _choose(tester, 'provider', 'kie');
    await _choose(tester, 'model', aiModelManualValue);
    await tester.enterText(
      find.byKey(const ValueKey('ai-model-manual-code')),
      'new/video-model',
    );
    await tester.enterText(find.widgetWithText(TextField, '模型名称'), '新视频');
    await _choose(tester, 'charge', 'melodeer.mv');
    await _tap(tester, '默认模型');
    await _tap(tester, '保存');
    expect(find.textContaining('“MV 配置”页的“视频模型参数”'), findsOneWidget);
    await _tap(tester, '知道了');
    expect(server.writes, isEmpty);
    expect(_field(tester, '模型名称'), '新视频');
    expect(_value(tester, 'model'), 'new/video-model');
    await _tap(tester, '默认模型');
    await _tap(tester, '保存');
    expect(server.calls, ['POST /api/admin/ai-models']);
    expect(server.model('kie|new/video-model')!['defaultFlag'], false);
  });

  testWidgets('取消、后台被别人改过、商家停用：都不写', (tester) async {
    final server = _FakeServer()..addKieVideo();
    await _open(tester, server);
    await _tap(tester, '设为默认');
    await _tap(tester, '取消');
    expect(server.writes, isEmpty);

    await _tap(tester, '设为默认');
    server.settings['freeRedraws'] = 8;
    await _tap(tester, '确认切换');
    expect(find.textContaining('后台配置被改过'), findsOneWidget);
    await _tap(tester, '知道了');
    expect(server.writes, isEmpty);

    for (final (status, text) in [(0, '是停用的'), (null, '还没有添加')]) {
      server.setKie(status);
      await _tap(tester, '设为默认');
      expect(find.textContaining(text), findsOneWidget);
      await _tap(tester, '知道了');
      expect(server.writes, isEmpty);
    }
  });

  testWidgets('重复的模型、默认却不启用：弹窗里就拦下', (tester) async {
    final server = _FakeServer()..addKieVideo();
    await _open(tester, server);
    await _addKieVideo(tester);
    expect(find.textContaining('这个模型已经配置过了'), findsOneWidget);
    await _tap(tester, '保存');
    expect(find.text('新增模型'), findsOneWidget);
    await _tap(tester, '取消');
    await tester.tap(find.byTooltip('编辑').first);
    await tester.pumpAndSettle();
    await _tap(tester, '启用', last: true);
    await _tap(tester, '保存');
    expect(find.textContaining('设成默认就要启用'), findsOneWidget);
    expect(server.writes, isEmpty);
  });

  testWidgets('其他 App：老数据照样回显，原样提交；停用的不能新选；没有推荐项', (tester) async {
    final server = _FakeServer()..models.clear();
    final old = {
      'id': '70',
      'sceneCode': 'other.scene',
      'capabilityType': 'SPEECH',
      'providerCode': 'gone',
      'modelCode': 'old/model',
      'modelName': '老模型',
      'paramsJson': '{"x":1}',
      'chargeItemCode': 'gone.item',
      'defaultFlag': true,
      'enabled': true,
      'sortOrder': 3,
      'remark': '备注',
    };
    server.models.add({...old});
    server.providers.firstWhere((p) => p['providerCode'] == 'moai')['status'] =
        0;
    await _open(tester, server, appCode: 'android_interview');
    await tester.tap(find.byTooltip('编辑'));
    await tester.pumpAndSettle();
    expect(_value(tester, 'capability'), 'SPEECH');
    expect(_value(tester, 'provider'), 'gone');
    expect(_value(tester, 'model'), 'old/model');
    expect(_value(tester, 'charge'), 'gone.item');
    expect(_item(tester, 'provider', 'moai').enabled, false);
    expect(_item(tester, 'charge', 'old.item').enabled, false);
    await _tap(tester, '保存');
    expect(server.calls, ['PUT /api/admin/ai-models/70']);
    expect(server.writes.single.headers['X-App-Code'], 'android_interview');
    expect(server.writes.single.data, {...old}..remove('id'));

    await _tap(tester, '新增');
    await _choose(tester, 'scene', 'melodeer.mv.video');
    await _choose(tester, 'capability', 'VIDEO');
    await _choose(tester, 'provider', 'kie');
    expect(_drop(tester, 'model').items!.map((i) => i.value), [
      aiModelManualValue,
    ]);
    await _choose(tester, 'provider', 'grsai');
    expect(find.text(mvPrivacyHint), findsNothing);
  });

  testWidgets('其他 App 设为默认：只改默认和启用，不碰 MV 接口', (tester) async {
    final server = _FakeServer()
      ..addModel(
        id: 60,
        slot: MvModelSlot.video,
        provider: 'kie',
        code: 'x',
        name: 'X 模型',
        params: '{"k":2}',
        enabled: false,
      );
    final before = _copy(server.model('kie|x')!)..remove('id');
    await _open(tester, server, appCode: 'solfeggio');
    await _tap(tester, '设为默认');
    expect(
      find.textContaining('默认模型从 GRSAI · GRSAI Wan 3.0 换成 Kie.ai · X 模型'),
      findsOneWidget,
    );
    expect(find.textContaining('会同时启用'), findsOneWidget);
    expect(server.writes, isEmpty);
    await _tap(tester, '确认');
    expect(server.calls, ['PUT /api/admin/ai-models/60']);
    expect(server.writes.single.headers['X-App-Code'], 'solfeggio');
    expect(server.writes.single.data, {
      ...before,
      'defaultFlag': true,
      'enabled': true,
    });
  });

  testWidgets('窄屏弹窗不溢出', (tester) async {
    await _open(tester, _FakeServer(), size: const Size(390, 700));
    await _addKieVideo(tester);
    expect(tester.takeException(), isNull);
  });

  group('算设默认要做的事', () {
    MvDefaultPlan plan(_FakeServer server) => buildMvDefaultPlan(
      slot: MvModelSlot.video,
      target: AiModelConfig.fromJson(server.model(_videoKey)!),
      value: MelodeerMvSettingsValue.fromJson(server.mvSettings()),
      models: server.models.map(AiModelConfig.fromJson).toList(),
      providers: server.providers.map(AiModelProvider.fromJson).toList(),
    );

    test('计费项停用、分镜费过高：不切并说明', () {
      final server = _FakeServer()..addKieVideo();
      (server.prices['melodeer.mv.hd'] as Map)['enabled'] = false;
      expect(plan(server).problem, contains('高清的计费项 melodeer.mv.hd 是停用的'));
      final fee = _FakeServer()
        ..addKieVideo()
        ..settings['storyboardFeePoints'] = 300;
      expect(plan(fee).problem, contains('分镜费 300 积分'));
    });

    test('现在用的：停用的默认不算，按后端的顺序取', () {
      final server = _FakeServer()..addKieVideo();
      server.model('grsai|wan-3.0')!['enabled'] = false;
      final models = server.models.map(AiModelConfig.fromJson).toList();
      expect(aiModelInUse('melodeer.mv.video', 'VIDEO', models)!.id, '50');
    });
  });
}

Map<String, dynamic> _copy(Map<String, dynamic> value) =>
    jsonDecode(jsonEncode(value)) as Map<String, dynamic>;

Future<void> _open(
  WidgetTester tester,
  _FakeServer server, {
  Size size = const Size(1600, 1400),
  String appCode = 'melodeer',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = ApiClient(
    baseUrl: 'http://localhost',
    token: 'token',
    appCode: appCode,
    httpClientAdapter: server,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAdminTheme(),
      home: Scaffold(
        body: AiBillingPage(
          repository: AdminRepository(api: api, operator: 'admin'),
          initialTab: 1,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _dropFinder(String id) => find.byWidgetPredicate(
  (widget) =>
      widget is DropdownButtonFormField<String> &&
      '${widget.key}'.contains('ai-model-$id'),
);

DropdownButton<String> _drop(WidgetTester tester, String id) =>
    tester.widget<DropdownButton<String>>(
      find.descendant(
        of: _dropFinder(id),
        matching: find.byType(DropdownButton<String>),
      ),
    );

String? _value(WidgetTester tester, String id) => _drop(tester, id).value;

DropdownMenuItem<String> _item(WidgetTester tester, String id, String value) =>
    _drop(tester, id).items!.firstWhere((item) => item.value == value);

String _field(WidgetTester tester, String label) => tester
    .widget<TextField>(find.widgetWithText(TextField, label))
    .controller!
    .text;

Future<void> _choose(WidgetTester tester, String id, String value) async {
  await tester.ensureVisible(_dropFinder(id));
  await tester.tap(_dropFinder(id));
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .byWidgetPredicate(
          (widget) =>
              widget is DropdownMenuItem<String> && widget.value == value,
        )
        .last,
    warnIfMissed: false,
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text, {bool last = false}) async {
  final finder = find.text(text);
  final target = last ? finder.last : finder;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _addKieVideo(WidgetTester tester) async {
  await _tap(tester, '新增');
  await _choose(tester, 'scene', 'melodeer.mv.video');
  await _choose(tester, 'provider', 'kie');
  await _choose(tester, 'model', _videoCode);
}

/// 会记住改动的假后台：规则照 AiModelConfigService（重复不能新建、设默认会清掉其他默认）。
class _FakeServer implements HttpClientAdapter {
  _FakeServer() {
    addModel(
      id: 11,
      slot: MvModelSlot.image,
      provider: 'moai',
      code: 'gpt-image-2.6',
      name: 'MoAI GPT Image 2.6',
      params: '{"size":"1008x1792"}',
      isDefault: true,
    );
    addModel(
      id: 16,
      slot: MvModelSlot.video,
      provider: 'grsai',
      code: 'wan-3.0',
      name: 'GRSAI Wan 3.0',
      sortOrder: 2,
      isDefault: true,
    );
  }

  final writes = <RequestOptions>[];
  int failCreates = 0;
  int failWrites = 0;
  int dropCreateReplies = 0;

  final models = <Map<String, dynamic>>[];
  final providers = <Map<String, dynamic>>[
    for (final entry in {
      'moai': 'MoAI',
      'grsai': 'GRSAI',
      'drawstar': '星星实验室',
      'kie': 'Kie.ai',
    }.entries)
      {
        'id': entry.key,
        'providerCode': entry.key,
        'providerName': entry.value,
        'status': 1,
      },
  ];
  final billingItems = <Map<String, dynamic>>[
    for (final (code, name, points, status) in [
      ('melodeer.mv', 'MV 制作', 200, 1),
      ('melodeer.mv.image', '出图场景', 0, 1),
      ('melodeer.mv.video', '出视频场景', 0, 1),
      ('other.scene', '别的场景', 7, 1),
      ('old.item', '旧计费项', 5, 0),
    ])
      {
        'id': code,
        'itemCode': code,
        'itemName': name,
        'unitType': 'PER_REQUEST',
        'unitPoints': points,
        'pricingVersion': 1,
        'status': status,
      },
  ];
  final prices = <String, dynamic>{
    'melodeer.mv.sd': {'name': '标清', 'points': 100, 'enabled': true},
    'melodeer.mv.hd': {'name': '高清', 'points': 200, 'enabled': true},
    'melodeer.mv.fhd': {'name': '超清', 'points': 400, 'enabled': true},
  };
  Map<String, dynamic> settings = {
    'enabled': true,
    'maxSeconds': 30,
    'storyboardFeePoints': 0,
    'freeRedraws': 5,
    'freeRetriesPerSegment': 3,
    'maxRunning': 1,
    'segmentTimeoutMinutes': 30,
    'maxParallelSegments': 3,
    'saveToAlbumEnabled': true,
    'defaultQualityTier': 'HD',
    'ideaMaxChars': 200,
    'futureField': {'keep': true},
    'videoModels': [
      {
        'provider': 'grsai',
        'model': 'wan-3.0',
        'durations': '2-30',
        'maxCells': 6,
        'tiers': [
          {
            'tier': 'SD',
            'resolution': '480P',
            'chargeItemCode': 'melodeer.mv.sd',
          },
          {
            'tier': 'HD',
            'resolution': '720P',
            'chargeItemCode': 'melodeer.mv.hd',
          },
          {
            'tier': 'FHD',
            'resolution': '1080P',
            'chargeItemCode': 'melodeer.mv.fhd',
          },
        ],
      },
    ],
    'styles': [
      {
        'code': 'warm',
        'enabled': true,
        'sortOrder': 5,
        'name': {'zh-Hans': '温暖'},
        'sampleImageUrl': 'https://cdn.test/warm.png',
        'visualHint': 'warm light',
      },
    ],
  };

  void addModel({
    required int id,
    required MvModelSlot slot,
    required String provider,
    required String code,
    required String name,
    String params = '{}',
    String charge = 'melodeer.mv',
    bool isDefault = false,
    bool enabled = true,
    int sortOrder = 0,
    String remark = '',
  }) => models.add({
    'id': '$id',
    'sceneCode': slot.sceneCode,
    'capabilityType': slot.capabilityType,
    'providerCode': provider,
    'modelCode': code,
    'modelName': name,
    'paramsJson': params,
    'chargeItemCode': charge,
    'defaultFlag': isDefault,
    'enabled': enabled,
    'sortOrder': sortOrder,
    'remark': remark,
  });

  void addKieVideo() => addModel(
    id: 50,
    slot: MvModelSlot.video,
    provider: 'kie',
    code: _videoCode,
    name: 'MiniMax H3',
    sortOrder: 5,
  );

  List<String> get calls => [for (final w in writes) '${w.method} ${w.path}'];

  void setKie(int? status) {
    if (status == null) {
      providers.removeWhere((p) => p['providerCode'] == 'kie');
    } else {
      providers.firstWhere((p) => p['providerCode'] == 'kie')['status'] =
          status;
    }
  }

  Iterable<Map<String, dynamic>> _named(String key) => models.where(
    (m) => mvSwitchKey('${m['providerCode']}', '${m['modelCode']}') == key,
  );

  Map<String, dynamic>? model(String key) => _named(key).firstOrNull;

  int modelCount(String key) => _named(key).length;

  int rows(String key) => (settings['videoModels'] as List)
      .where((r) => mvSwitchKey('${r['provider']}', '${r['model']}') == key)
      .length;

  Map<String, dynamic> mvSettings() => {
    'settings': _copy(settings),
    'prompts': {'storyboard': 's', 'image': 'i', 'video': 'v'},
    'settingsConfigured': true,
    'promptsConfigured': false,
    'chargeItemCode': 'melodeer.mv',
    'pricePoints': 200,
    'chargeItemPrices': prices,
    'videoSceneModels': [
      for (final m in models)
        if (m['sceneCode'] == 'melodeer.mv.video')
          {
            'provider': m['providerCode'],
            'model': m['modelCode'],
            'name': m['modelName'],
            'enabled': m['enabled'],
            'isDefault': m['defaultFlag'],
          },
    ],
    'updatedAt': '2026-12-27T10:00:00',
  };

  ResponseBody _reply(Object? data, {int code = 200, String? message}) =>
      ResponseBody.fromString(
        jsonEncode({'code': code, 'data': data, 'message': message}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'GET') {
      return switch (options.path) {
        '/api/admin/song/mv-settings' => _reply(mvSettings()),
        '/api/admin/ai-models' => _reply(models),
        '/api/admin/model-providers' => _reply(providers),
        '/api/admin/points/billing-items' => _reply({'items': billingItems}),
        '/api/admin/points/billing-bindings' ||
        '/api/admin/points/charge-orders' => _reply({'items': <Object?>[]}),
        _ => throw StateError('没想到的请求 ${options.path}'),
      };
    }
    writes.add(options);
    final body = _copy(Map<String, dynamic>.from(options.data as Map));
    if (failWrites > 0) {
      failWrites--;
      return _reply(null, code: -500, message: '后台出错了');
    }
    if (options.path == '/api/admin/song/mv-settings/parameters') {
      settings = body;
      return _reply(mvSettings());
    }
    final Map<String, dynamic> saved;
    if (options.method == 'POST') {
      if (failCreates > 0) {
        failCreates--;
        return _reply(null, code: -500, message: '后台出错了');
      }
      final key = mvSwitchKey(
        '${body['providerCode']}',
        '${body['modelCode']}',
      );
      if (_named(key).any((m) => m['sceneCode'] == body['sceneCode'])) {
        return _reply(null, code: -400, message: '模型配置已存在');
      }
      saved = {...body, 'id': '${100 + models.length}'};
      models.add(saved);
    } else {
      saved = models.firstWhere((m) => options.path.endsWith('/${m['id']}'));
      saved.addAll(body);
    }
    if (saved['defaultFlag'] == true) {
      for (final other in models) {
        if (other != saved && other['sceneCode'] == saved['sceneCode']) {
          other['defaultFlag'] = false;
        }
      }
    }
    if (options.method == 'POST' && dropCreateReplies > 0) {
      dropCreateReplies--;
      throw DioException.connectionTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: options,
      );
    }
    return _reply(saved);
  }

  @override
  void close({bool force = false}) {}
}
