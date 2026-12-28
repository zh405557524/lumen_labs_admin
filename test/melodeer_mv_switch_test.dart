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
import 'package:lumen_labs_admin/pages/app/melodeer/mv_settings_page.dart';

const _imageKey = 'kie|gpt-image-2-text-to-image';
const _videoKey = 'kie|minimax-h3/reference-to-video';

/// “MV 用哪家模型”：用会记住改动的假后台走完整流程，不连真接口。
void main() {
  testWidgets('第一次切到 Kie：先存参数再切模型，自动新建、补参数、改默认清晰度', (tester) async {
    final server = _FakeServer()..settings['defaultQualityTier'] = 'SD';
    final before = _copy(server.settings);
    await _open(tester, server);
    expect(find.text(mvPrivacyHint), findsOneWidget);
    expect(_switchButton(tester).onPressed, isNull);

    await _pickKie(tester);
    expect(find.text(mvPrivacyHint), findsNothing);
    await _tapSwitch(tester);
    expect(server.writes, isEmpty);
    for (final text in [
      '出图：从 MoAI · MoAI GPT Image 2.6 换成 Kie.ai · Kie GPT Image',
      '出视频：从 GRSAI · GRSAI Wan 3.0 换成 Kie.ai · MiniMax H3',
      '换完有：高清 200 积分；没有标清、超清',
      '默认清晰度从标清改成高清',
      '只影响之后新建的 MV，已经在做的照旧用原来的模型',
      '不会停用',
    ]) {
      expect(find.textContaining(text), findsOneWidget, reason: text);
    }
    await _confirm(tester);

    expect(server.writes.map((w) => '${w.method} ${w.path}'), [
      'PUT /api/admin/song/mv-settings/parameters',
      'POST /api/admin/ai-models',
      'POST /api/admin/ai-models',
    ]);
    // 只多一行、只改默认清晰度，其他字段（含页面不认识的）和原来的行一个不动。
    final expected = _copy(before)..['defaultQualityTier'] = 'HD';
    (expected['videoModels'] as List).add({
      'provider': 'kie',
      'model': 'minimax-h3/reference-to-video',
      'durations': '4-15',
      'maxCells': 6,
      'tiers': [
        {
          'tier': 'HD',
          'resolution': '768P',
          'chargeItemCode': 'melodeer.mv.hd',
        },
      ],
    });
    expect(server.settings, expected);

    final image = server.model(_imageKey)!;
    expect(image['sceneCode'], 'melodeer.mv.image');
    expect(image['capabilityType'], 'IMAGE');
    expect(jsonDecode(image['paramsJson'] as String), {
      'aspect_ratio': '9:16',
      'resolution': '1K',
    });
    expect(image['chargeItemCode'], 'melodeer.mv');
    final video = server.model(_videoKey)!;
    expect(video['sceneCode'], 'melodeer.mv.video');
    expect(video['capabilityType'], 'VIDEO');
    expect(video['paramsJson'], '{}');
    for (final model in [image, video]) {
      expect(model['defaultFlag'], true);
      expect(model['enabled'], true);
    }
    // 旧模型还启用着，留给做到一半的 MV。
    expect(server.model('moai|gpt-image-2.6')!['enabled'], true);
    expect(server.model('moai|gpt-image-2.6')!['defaultFlag'], false);
    expect(server.model('grsai|wan-3.0')!['enabled'], true);
    expect(find.textContaining('已切换。'), findsOneWidget);
    expect(find.text('现在用的：Kie.ai · MiniMax H3'), findsOneWidget);
    expect(_switchButton(tester).onPressed, isNull);
  });

  testWidgets('切回已配置过的模型：保留原来的参数，不动 MV 参数', (tester) async {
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
      'provider': 'Drawstar',
      'model': 'wan3.0-video',
      'durations': '2-20',
      'maxCells': 4,
      'tiers': [
        {
          'tier': 'HD',
          'resolution': '720P',
          'chargeItemCode': 'melodeer.mv.hd',
        },
      ],
    });
    final before = _copy(server.settings);
    await _open(tester, server);
    await _pick(tester, MvModelSlot.video, 'drawstar|wan3.0-video');
    expect(find.text(mvPrivacyHint), findsOneWidget);
    await _tapSwitch(tester);
    await _confirm(tester);

    expect(server.writes.map((w) => '${w.method} ${w.path}'), [
      'PUT /api/admin/ai-models/31',
    ]);
    expect(server.settings, before);
    final model = server.model('drawstar|wan3.0-video')!;
    expect(model['paramsJson'], '{"seed":7}');
    expect(model['chargeItemCode'], 'custom.item');
    expect(model['sortOrder'], 9);
    expect(model['remark'], '用户备注');
    expect(model['enabled'], true);
    expect(model['defaultFlag'], true);
  });

  testWidgets('切模型那步失败：说清哪步成了，重试不重复新建、不重复补参数', (tester) async {
    final server = _FakeServer()..failCreates = 1;
    await _open(tester, server);
    await _pickKie(tester);
    await _tapSwitch(tester);
    await _confirm(tester);

    expect(
      find.textContaining('已经成了：保存 MV 参数。没成：切换出图模型（后台出错了）。还没做：切换出视频模型。'),
      findsOneWidget,
    );
    expect(server.model(_imageKey), isNull);
    expect(server.rows(_videoKey), 1);

    await _tapSwitch(tester);
    await _confirm(tester);
    expect(find.textContaining('已切换。'), findsOneWidget);
    expect(server.rows(_videoKey), 1);
    expect(server.modelCount(_imageKey), 1);
    expect(server.modelCount(_videoKey), 1);
    // 参数第一次就存好了，重试不再存。
    expect(
      server.writes.where((w) => w.path.contains('mv-settings')).length,
      1,
    );
  });

  testWidgets('建好了但回应丢了：重试只切还没切的，不重复新建', (tester) async {
    final server = _FakeServer()..dropCreateReplies = 1;
    await _open(tester, server);
    await _pickKie(tester);
    await _tapSwitch(tester);
    await _confirm(tester);
    expect(find.textContaining('网络不通或超时'), findsOneWidget);
    expect(find.text('现在用的：Kie.ai · Kie GPT Image'), findsOneWidget);

    await _tapSwitch(tester);
    await _confirm(tester);
    expect(server.modelCount(_imageKey), 1);
    expect(server.modelCount(_videoKey), 1);
    expect(find.text('现在用的：Kie.ai · MiniMax H3'), findsOneWidget);
  });

  testWidgets('有没保存的草稿：先提示，取消不写；继续也不带上去', (tester) async {
    final server = _FakeServer();
    await _open(tester, server);
    await _pickKie(tester);
    await tester.enterText(find.widgetWithText(TextFormField, '免费换图次数'), '9');
    await tester.pump();

    await _tapSwitch(tester);
    expect(find.text('下面有没保存的改动'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(server.writes, isEmpty);
    expect(find.widgetWithText(TextFormField, '9'), findsOneWidget);

    await _tapSwitch(tester);
    await tester.tap(find.text('不要这些改动，继续切换'));
    await tester.pumpAndSettle();
    await _confirm(tester);
    expect(server.settings['freeRedraws'], 5);
    expect(server.rows(_videoKey), 1);
    // 页面换成最新配置，之后再保存不会把刚加的那行盖掉。
    expect(find.widgetWithText(TextFormField, '9'), findsNothing);
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(server.rows(_videoKey), 1);
  });

  testWidgets('确认框里点取消，什么都不写', (tester) async {
    final server = _FakeServer();
    await _open(tester, server);
    await _pickKie(tester);
    await _tapSwitch(tester);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(server.writes, isEmpty);
    expect(_switchButton(tester).onPressed, isNotNull);
  });

  testWidgets('确认的时候后台被别人改了：不写，要求重新核对', (tester) async {
    final server = _FakeServer();
    await _open(tester, server);
    await _pickKie(tester);
    await _tapSwitch(tester);
    server.settings['freeRedraws'] = 8;
    await _confirm(tester);
    expect(server.writes, isEmpty);
    expect(find.textContaining('确认的时候后台配置被改过'), findsOneWidget);
  });

  testWidgets('渠道没有或停用：提示去哪里处理，不写', (tester) async {
    for (final status in [null, 0]) {
      final server = _FakeServer()..setKie(status);
      await _open(tester, server);
      await _pickKie(tester);
      await _tapSwitch(tester);
      expect(
        find.textContaining(status == null ? '还没有添加' : '是停用的'),
        findsOneWidget,
      );
      expect(find.textContaining('模型商家'), findsOneWidget);
      expect(server.writes, isEmpty);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('写完以后读不到最新配置：不留旧页面，提示重新加载', (tester) async {
    final server = _FakeServer();
    await _open(tester, server);
    await _pickKie(tester);
    await _tapSwitch(tester);
    server.failReadsAfterWrite = true;
    await _confirm(tester);
    expect(find.textContaining('最新配置没读到'), findsOneWidget);
    expect(find.text('保存'), findsNothing);
    server.failReadsAfterWrite = false;
    await tester.tap(find.text('重新加载'));
    await tester.pumpAndSettle();
    expect(find.text('现在用的：Kie.ai · MiniMax H3'), findsOneWidget);
  });

  testWidgets('窄屏不溢出', (tester) async {
    await _open(tester, _FakeServer(), size: const Size(390, 1400));
    await _pickKie(tester);
    expect(tester.takeException(), isNull);
  });

  group('算切换要做的事', () {
    MvSwitchPlan plan(_FakeServer server, Map<MvModelSlot, String?> picked) =>
        buildMvSwitchPlan(
          value: MelodeerMvSettingsValue.fromJson(server.mvSettings()),
          models: server.models.map(AiModelConfig.fromJson).toList(),
          providers: server.providers.map(AiModelProvider.fromJson).toList(),
          picked: picked,
        );

    test('只换出图：不碰 MV 参数和出视频模型', () {
      final result = plan(_FakeServer(), {MvModelSlot.image: _imageKey});
      expect(result.settings, isNull);
      expect(result.models.keys, [MvModelSlot.image]);
      expect(result.lines, contains('清晰度和价格不变'));
    });

    test('计费项停用、没有推荐参数、分镜费过高：都不切并说明', () {
      final server = _FakeServer();
      (server.prices['melodeer.mv.hd'] as Map)['enabled'] = false;
      expect(
        plan(server, {MvModelSlot.video: _videoKey}).problem,
        contains('高清的计费项 melodeer.mv.hd 是停用的'),
      );

      final unknown = _FakeServer()
        ..addModel(
          id: 40,
          slot: MvModelSlot.video,
          provider: 'kie',
          code: 'bytedance/v1-lite-image-to-video',
          name: 'Kie Seedance Lite',
        );
      expect(
        plan(unknown, {
          MvModelSlot.video: 'kie|bytedance/v1-lite-image-to-video',
        }).problem,
        contains('还没有视频模型参数'),
      );

      final fee = _FakeServer()..settings['storyboardFeePoints'] = 300;
      expect(
        plan(fee, {MvModelSlot.video: _videoKey}).problem,
        contains('分镜费 300 积分'),
      );
    });

    test('现在用的：停用的默认不算，按后端的顺序取', () {
      final server = _FakeServer()
        ..addModel(
          id: 41,
          slot: MvModelSlot.video,
          provider: 'drawstar',
          code: 'wan3.0-video',
          name: '万相 3.0',
          sortOrder: 1,
        );
      server.model('grsai|wan-3.0')!['enabled'] = false;
      final models = server.models.map(AiModelConfig.fromJson).toList();
      expect(mvModelInUse(MvModelSlot.video, models)!.id, '41');
    });
  });
}

Map<String, dynamic> _copy(Map<String, dynamic> value) =>
    jsonDecode(jsonEncode(value)) as Map<String, dynamic>;

FilledButton _switchButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.ancestor(
    of: find.text('切换'),
    matching: find.byWidgetPredicate((widget) => widget is FilledButton),
  ),
);

Future<void> _open(
  WidgetTester tester,
  _FakeServer server, {
  Size size = const Size(1440, 3200),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = ApiClient(
    baseUrl: 'http://localhost',
    token: 'token',
    appCode: 'melodeer',
    httpClientAdapter: server,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAdminTheme(),
      home: Scaffold(
        body: MelodeerMvSettingsPage(
          repository: AdminRepository(api: api, operator: 'admin'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, MvModelSlot slot, String key) async {
  await tester.tap(
    find.byWidgetPredicate(
      (widget) =>
          widget is DropdownButtonFormField<String> &&
          '${widget.key}'.contains('mv-switch-${slot.name}-'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .byWidgetPredicate(
          (widget) => widget is DropdownMenuItem<String> && widget.value == key,
        )
        .last,
  );
  await tester.pumpAndSettle();
}

Future<void> _pickKie(WidgetTester tester) async {
  await _pick(tester, MvModelSlot.image, _imageKey);
  await _pick(tester, MvModelSlot.video, _videoKey);
}

Future<void> _tapSwitch(WidgetTester tester) async {
  await tester.tap(find.text('切换'));
  await tester.pumpAndSettle();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.text('确认切换'));
  await tester.pumpAndSettle();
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
  int dropCreateReplies = 0;
  bool failReadsAfterWrite = false;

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
      if (failReadsAfterWrite && writes.isNotEmpty) {
        return _reply(null, code: -500, message: '服务器开小差了');
      }
      return switch (options.path) {
        '/api/admin/song/mv-settings' => _reply(mvSettings()),
        '/api/admin/ai-models' => _reply(models),
        '/api/admin/model-providers' => _reply(providers),
        _ => throw StateError('没想到的请求 ${options.path}'),
      };
    }
    writes.add(options);
    final body = _copy(Map<String, dynamic>.from(options.data as Map));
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
