import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/models/melodeer_models.dart';
import 'package:lumen_labs_admin/pages/app/melodeer/melodeer_ui.dart';
import 'package:lumen_labs_admin/pages/shell_page.dart';

/// 小鹿写歌 v1.1.0 后台（M08、M11 MV 改版）逻辑测试：情景写歌配置、MV 配置（含视频模型参数）、MV 判不通过判定、
/// 参数设置和任务详情解析、MV 详情（剧本、镜头、请求要点）、菜单。
void main() {
  Map<String, dynamic> scenarioJson() => {
    'scenarios': [
      {
        'code': 'travel',
        'enabled': true,
        'sortOrder': 9,
        'icon': '✈️',
        'name': {'zh-Hans': '旅行', 'zh-Hant': '旅行', 'en': 'Travel'},
        'description': {'zh-Hans': '写一首旅行的歌'},
        'template': {'zh-Hans': '写一首旅行的歌[，去{where}]'},
        'questions': [
          {
            'code': 'where',
            'enabled': true,
            'sortOrder': 1,
            'selectMode': 'SINGLE',
            'maxSelect': 1,
            'isStyle': false,
            'title': {'zh-Hans': '去哪？'},
            'options': [
              {
                'code': 'sea',
                'enabled': true,
                'sortOrder': 1,
                'icon': '🌊',
                'styleValue': null,
                'label': {'zh-Hans': '海边'},
              },
            ],
          },
        ],
      },
      {
        'code': 'birthday',
        'enabled': false,
        'sortOrder': 2,
        'icon': '🎂',
        'name': {'zh-Hans': '生日'},
        'description': {'zh-Hans': '生日歌'},
        'template': {'zh-Hans': '写一首生日歌[，送给{who}]', 'en': 'A song[ for {who}]'},
        'questions': [
          {
            'code': 'mood',
            'enabled': true,
            'sortOrder': 5,
            'selectMode': 'MULTIPLE',
            'maxSelect': 2,
            'isStyle': true,
            'title': {'zh-Hans': '听起来？'},
            'options': [
              {
                'code': 'soft',
                'enabled': false,
                'sortOrder': 2,
                'icon': '🌙',
                'styleValue': 'ballad',
                'label': {'zh-Hans': '轻柔'},
              },
              {
                'code': 'warm',
                'enabled': true,
                'sortOrder': 1,
                'icon': '☀️',
                'styleValue': 'pop',
                'label': {'zh-Hans': '温暖', 'en': 'Warm'},
                'hint': '保留未知字段',
              },
            ],
          },
          {
            'code': 'who',
            'enabled': true,
            'sortOrder': 1,
            'selectMode': 'SINGLE',
            'maxSelect': 1,
            'isStyle': false,
            'title': {'zh-Hans': '送给谁？'},
            'options': [],
          },
        ],
      },
    ],
  };

  group('情景写歌配置', () {
    test('读进来按 sortOrder 排，再输出字段不丢、sortOrder 重排成 1、2、3', () {
      final config = MelodeerScenarioConfig.fromJson(scenarioJson());
      expect(config.scenarios.map((s) => s.code), ['birthday', 'travel']);
      expect(config.scenarios.first.questions.map((q) => q.code), [
        'who',
        'mood',
      ]);
      final out = config.toJson();
      final birthday = out['scenarios'][0] as Map<String, dynamic>;
      expect(birthday['sortOrder'], 1);
      expect(birthday['enabled'], false);
      expect(birthday['icon'], '🎂');
      expect(birthday['template'], {
        'zh-Hans': '写一首生日歌[，送给{who}]',
        'en': 'A song[ for {who}]',
      });
      final mood = (birthday['questions'] as List)[1] as Map<String, dynamic>;
      expect(mood['sortOrder'], 2);
      expect(mood['selectMode'], 'MULTIPLE');
      expect(mood['maxSelect'], 2);
      expect(mood['isStyle'], true);
      final options = mood['options'] as List;
      expect(options.map((o) => o['code']), ['warm', 'soft']);
      expect(options.map((o) => o['sortOrder']), [1, 2]);
      expect(options[0]['styleValue'], 'pop');
      expect(options[0]['label'], {'zh-Hans': '温暖', 'en': 'Warm'});
      expect(options[0]['hint'], '保留未知字段');
      expect(options[1]['enabled'], false);
      expect((out['scenarios'][1] as Map)['sortOrder'], 2);
      // 再读一遍结果一样
      expect(MelodeerScenarioConfig.fromJson(out).toJson(), out);
      expect(MelodeerScenarioConfig.fromJson(null).toJson(), {'scenarios': []});
    });

    test('localProblem 查出编号空、重复、多选上限、风格题缺对应风格', () {
      expect(
        MelodeerScenarioConfig.fromJson(scenarioJson()).localProblem(),
        isNull,
      );

      var config = MelodeerScenarioConfig.fromJson(scenarioJson());
      config.scenarios[1].code = ' ';
      expect(config.localProblem(), contains('第 2 个场景的编号不能为空'));

      config = MelodeerScenarioConfig.fromJson(scenarioJson());
      config.scenarios[1].code = 'birthday';
      expect(config.localProblem(), contains('重复'));

      config = MelodeerScenarioConfig.fromJson(scenarioJson());
      config.scenarios[0].questions[1].code = 'who';
      expect(config.localProblem(), contains('场景 birthday 第 2 题的编号 who 重复'));

      config = MelodeerScenarioConfig.fromJson(scenarioJson());
      config.scenarios[0].questions[1].maxSelect = 0;
      expect(config.localProblem(), contains('最多选几项'));

      config = MelodeerScenarioConfig.fromJson(scenarioJson());
      config.scenarios[0].questions[1].options[0].styleValue = '';
      expect(config.localProblem(), contains('要填对应风格'));

      config = MelodeerScenarioConfig.fromJson(scenarioJson());
      config.scenarios[0].questions[1].options[1].code = 'warm';
      expect(config.localProblem(), contains('卡片的编号 warm 重复'));
    });
  });

  group('MV 配置', () {
    Map<String, dynamic> settingsJson() => {
      'enabled': true,
      'maxSeconds': 30,
      'storyboardFeePoints': 20,
      'freeRedraws': 5,
      'freeRetriesPerSegment': 0,
      'maxRunning': 1,
      'segmentTimeoutMinutes': 30,
      'maxParallelSegments': 3,
      'saveToAlbumEnabled': false,
      'defaultQualityTier': 'FHD',
      'ideaMaxChars': 200,
      'videoModels': [
        {
          'provider': 'drawstar',
          'model': 'wan3.0-video',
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
          ],
        },
        {
          'provider': 'kie',
          'model': 'minimax-h3/reference-to-video',
          'durations': '4-15',
          'maxCells': 4,
          'tiers': [
            {
              'tier': 'FHD',
              'resolution': '2K',
              'chargeItemCode': 'melodeer.mv.fhd',
            },
          ],
        },
      ],
      'styles': [
        {
          'code': 'warm',
          'enabled': false,
          'sortOrder': 2,
          'name': {'en': 'Warm'},
          'sampleImageUrl': 'https://cdn.test/warm.png',
          'visualHint': 'warm light',
        },
        {
          'code': 'dreamy',
          'enabled': true,
          'sortOrder': 1,
          'name': {'zh-Hans': '梦幻'},
          'sampleImageUrl': 'https://cdn.test/dreamy.png',
          'visualHint': 'soft pastel',
        },
      ],
    };

    test('解析配置页数据，输出按列表顺序重排风格', () {
      final value = MelodeerMvSettingsValue.fromJson({
        'settings': settingsJson(),
        'prompts': {'storyboard': 's', 'image': 'i', 'video': 'v'},
        'settingsConfigured': false,
        'promptsConfigured': true,
        'chargeItemCode': 'melodeer.mv',
        'pricePoints': null,
        'chargeItemPrices': {
          'melodeer.mv.hd': {
            'name': '高清',
            'unitType': 'PER_REQUEST',
            'points': 150,
            'enabled': true,
          },
          'melodeer.mv.fhd': {
            'name': '超清',
            'unitType': 'PER_REQUEST',
            'points': 300,
            'enabled': false,
          },
        },
        'videoSceneModels': [
          {
            'provider': 'drawstar',
            'model': 'wan3.0-video',
            'name': '万相 3.0',
            'enabled': true,
            'isDefault': true,
          },
          {
            'provider': 'kie',
            'model': 'minimax-h3/reference-to-video',
            'name': null,
            'enabled': false,
            'isDefault': false,
          },
        ],
        'updatedAt': '2026-12-18T10:00:00',
      });
      expect(value.pricePoints, isNull);
      expect(value.chargeItemPrices['melodeer.mv.hd']!.label, '150 积分');
      expect(value.chargeItemPrices['melodeer.mv.fhd']!.label, '停用');
      expect(value.defaultVideoModel!.key, 'drawstar|wan3.0-video');
      expect(
        value.videoSceneModels[0].label,
        '万相 3.0（drawstar / wan3.0-video） · 默认',
      );
      expect(
        value.videoSceneModels[1].label,
        'minimax-h3/reference-to-video（kie / minimax-h3/reference-to-video） · 停用',
      );
      expect(value.settingsConfigured, isFalse);
      expect(value.prompts['video'], 'v');
      expect(value.settings.styles.map((s) => s.code), ['dreamy', 'warm']);
      final out = value.settings.toJson();
      expect(out['saveToAlbumEnabled'], false);
      expect(out['freeRetriesPerSegment'], 0);
      expect((out['styles'] as List).map((s) => s['sortOrder']), [1, 2]);
      expect((out['styles'] as List)[1]['name'], {'en': 'Warm'});
      expect(out.containsKey('segmentSeconds'), isFalse);
      expect(out['defaultQualityTier'], 'FHD');
      expect(out['ideaMaxChars'], 200);
      expect(value.settings.localProblem(), isNull);
    });

    test('视频模型行的序列化：按档读进三列，空档不发，再读回来一样', () {
      final settings = MelodeerMvSettings.fromJson(settingsJson());
      final wan = settings.videoModels[0];
      expect(wan.key, 'drawstar|wan3.0-video');
      expect(wan.tiers['SD']!.resolution, '480P');
      expect(wan.tiers['FHD']!.isEmpty, isTrue);
      final h3 = settings.videoModels[1];
      expect(h3.tiers['SD']!.isEmpty, isTrue);
      expect(h3.tiers['FHD']!.chargeItemCode, 'melodeer.mv.fhd');
      final out = settings.toJson();
      expect(out['videoModels'], settingsJson()['videoModels']);
      // 页面上改：H3 加一档高清、两边有空白
      h3.tiers['HD']!
        ..resolution = ' 768P '
        ..chargeItemCode = 'melodeer.mv.hd';
      h3.durations = ' 4-15 ';
      final row = settings.toJson()['videoModels'][1] as Map<String, dynamic>;
      expect(row['durations'], '4-15');
      expect(row['tiers'], [
        {
          'tier': 'HD',
          'resolution': '768P',
          'chargeItemCode': 'melodeer.mv.hd',
        },
        {
          'tier': 'FHD',
          'resolution': '2K',
          'chargeItemCode': 'melodeer.mv.fhd',
        },
      ]);
      // 旧配置（没有 videoModels、没有默认清晰度）读成空列表和高清
      final old = MelodeerMvSettings.fromJson({'segmentSeconds': 5});
      expect(old.videoModels, isEmpty);
      expect(old.defaultQualityTier, 'HD');
      expect(old.toJson()['videoModels'], isEmpty);
      expect(old.toJson().containsKey('segmentSeconds'), isFalse);
    });

    test('时长写法：a-b（2 ≤ a ≤ b ≤ 60）或逗号分隔的正整数', () {
      for (final ok in ['2-30', '4 - 15', '5,10', '5', '6, 10']) {
        expect(melodeerMvDurationsValid(ok), isTrue, reason: ok);
      }
      for (final bad in ['1-30', '2-61', '30-2', '5,x', '0,5', '', '-', '2-']) {
        expect(melodeerMvDurationsValid(bad), isFalse, reason: bad);
      }
    });

    test('localProblem 查出各项越界', () {
      MelodeerMvSettings fresh() => MelodeerMvSettings.fromJson(settingsJson());
      final cases = <String, void Function(MelodeerMvSettings)>{
        '最长秒数': (s) => s.numbers['maxSeconds'] = 61,
        '想法最多几个字': (s) => s.numbers['ideaMaxChars'] = 501,
        '默认清晰度': (s) => s.defaultQualityTier = 'UHD',
        '视频模型第 2 行：没选模型': (s) => s.videoModels[1].model = '',
        '视频模型第 2 行：drawstar / wan3.0-video 和前面的行重复': (s) => s.videoModels[1]
          ..provider = 'drawstar'
          ..model = 'wan3.0-video',
        '视频模型第 1 行：时长要写成': (s) => s.videoModels[0].durations = '1-30',
        '视频模型第 1 行：最多几格要填 1～6': (s) => s.videoModels[0].maxCells = 7,
        '视频模型第 2 行：至少要配一档清晰度': (s) =>
            s.videoModels[1].tiers['FHD']!.chargeItemCode =
                s.videoModels[1].tiers['FHD']!.resolution = '',
        '视频模型第 1 行：标清没填清晰度参数': (s) =>
            s.videoModels[0].tiers['SD']!.resolution = ' ',
        '视频模型第 1 行：高清没选计费项': (s) =>
            s.videoModels[0].tiers['HD']!.chargeItemCode = '',
        '分镜费': (s) => s.numbers['storyboardFeePoints'] = 10001,
        '免费换图次数': (s) => s.numbers['freeRedraws'] = 51,
        '每段免费重做上限': (s) => s.numbers['freeRetriesPerSegment'] = 21,
        '同时在做的上限': (s) => s.numbers['maxRunning'] = null,
        '一段最长等几分钟': (s) => s.numbers['segmentTimeoutMinutes'] = 4,
        '同时出几段': (s) => s.numbers['maxParallelSegments'] = 13,
        '编号只能用': (s) => s.styles[0].code = 'Dreamy',
        '编号 dreamy 重复': (s) => s.styles[1].code = 'dreamy',
        '名称至少要写一种语言': (s) => s.styles[0].name['zh-Hans'] = ' ',
        'https://': (s) => s.styles[0].sampleImageUrl = 'http://x.png',
        '画面要求': (s) => s.styles[0].visualHint = 'x' * 501,
      };
      cases.forEach((expected, change) {
        final settings = fresh();
        change(settings);
        expect(settings.localProblem(), contains(expected), reason: expected);
      });
    });
  });

  const mvStatuses = [
    'STORYBOARDING',
    'AWAITING_CONFIRM',
    'GENERATING',
    'READY_TO_COMPOSE',
    'COMPLETED',
    'ABANDONED',
    'FAILED',
    'TERMINATED',
  ];

  test('人工终止：分镜中、等你确认、生成中、待合成能终止，其余不能', () {
    for (final mv in mvStatuses) {
      final expected = {
        'STORYBOARDING',
        'AWAITING_CONFIRM',
        'GENERATING',
        'READY_TO_COMPOSE',
      }.contains(mv);
      expect(canTerminateMelodeerMv(mv), expected, reason: mv);
    }
  });

  test('判某段不通过：任何状态都能判（整条下架），已下架（已终止）的不显示', () {
    for (final mv in mvStatuses) {
      expect(canRejectMelodeerMvSegment(mv), mv != 'TERMINATED', reason: mv);
    }
  });

  test('终止、判不通过的提示按后端返回的实际结果写', () {
    MelodeerMvDetail detail(String status, Object? outcome) =>
        MelodeerMvDetail.fromJson({
          'mv': {
            'id': '1',
            'status': status,
            'settleStatus': 'SETTLED',
            'settledPoints': 27,
            'refundedPoints': 53,
          },
          'segments': const [],
          'generations': const [],
          'outcome': outcome,
        });
    expect(detail('COMPLETED', null).outcome, isNull);
    expect(
      melodeerMvTerminateMessage(
        detail('TERMINATED', {'action': 'TERMINATED', 'refundedPoints': 80}),
      ),
      '已终止，退回 80 积分',
    );
    expect(
      melodeerMvTerminateMessage(
        detail('TERMINATED', {'action': 'TERMINATED', 'refundedPoints': 0}),
      ),
      '已终止，没有要退的积分',
    );
    expect(
      melodeerMvTerminateMessage(
        detail('COMPLETED', {'action': 'REDO_CANCELLED', 'refundedPoints': 14}),
      ),
      '已取消正在进行的重做，退回 14 积分；MV 仍是已完成',
    );
    expect(
      melodeerMvRejectMessage(
        detail('TERMINATED', {'action': 'REJECTED', 'refundedPoints': 94}),
      ),
      '已判不通过，整条 MV 已下架，退回 94 积分',
    );
    expect(
      melodeerMvRejectMessage(
        detail('TERMINATED', {'action': 'REJECTED', 'refundedPoints': 0}),
      ),
      '已判不通过，整条 MV 已下架，没有要退的积分',
    );
  });

  test('作品上限按接口值读写，旧响应缺字段时用 1000', () {
    expect(MelodeerSettings.fromJson({}).maxWorksPerUser, 1000);
    for (final limit in [1, 5, 100000]) {
      final settings = MelodeerSettings.fromJson({'maxWorksPerUser': limit});
      expect(settings.maxWorksPerUser, limit);
      expect(settings.toJson()['maxWorksPerUser'], limit);
    }
  });

  test('导入作品展示类型和原文件名，其他类型不显示文件名', () {
    final imported = MelodeerWorkDetail.fromJson({
      'songType': 'IMPORT',
      'sourceFilename': '海边.m4a',
    });
    expect(melodeerSongTypeLabels[imported.item.songType], '导入');
    expect(imported.sourceFilename, '海边.m4a');
    expect(
      MelodeerWorkDetail.fromJson({'songType': 'IMPORT'}).sourceFilename,
      isNull,
    );
    for (final type in ['SONG', 'INSTRUMENTAL', 'COVER']) {
      final detail = MelodeerWorkDetail.fromJson({
        'songType': type,
        'sourceFilename': '原歌.mp3',
      });
      expect(detail.sourceFilename, isNull);
    }
  });

  test('参数设置的时间轴开关：没有时为开，输出带上', () {
    final missing = MelodeerSettings.fromJson({'timeoutMinutes': 30});
    expect(missing.lyricTimelineEnabled, isTrue);
    expect(missing.toJson()['lyricTimelineEnabled'], isTrue);
    final off = MelodeerSettings.fromJson({'lyricTimelineEnabled': false});
    expect(off.lyricTimelineEnabled, isFalse);
    expect(off.toJson()['lyricTimelineEnabled'], isFalse);
  });

  test('任务详情的情景写歌内容按后端字段解析，没有时为空', () {
    final detail = MelodeerTaskDetail.fromJson({
      'id': '1',
      'mode': 'scenario',
      'status': 'SUCCEEDED',
      'scenario': {
        'scenarioCode': 'birthday',
        'scenarioName': '生日',
        'answers': [
          {
            'questionCode': 'mood',
            'questionTitle': '听起来？',
            'optionCodes': ['warm', 'soft'],
            'optionLabels': ['温暖', '轻柔'],
          },
        ],
        'supplement': null,
        'sentence': '写一首生日歌',
      },
    });
    final scenario = detail.scenario!;
    expect(scenario.scenarioName, '生日');
    expect(scenario.answers.single.optionLabels, ['温暖', '轻柔']);
    expect(scenario.supplement, isNull);
    expect(scenario.sentence, '写一首生日歌');
    expect(
      MelodeerTaskDetail.fromJson({'id': '2', 'scenario': null}).scenario,
      isNull,
    );
  });

  test('MV 详情按后端字段解析', () {
    final detail = MelodeerMvDetail.fromJson({
      'mv': {
        'id': '5',
        'userId': 7,
        'status': 'COMPLETED',
        'settleStatus': 'SETTLED',
        'settledPoints': 27,
        'refundedPoints': 53,
        'videoModel': 'video-m',
        'deleted': true,
      },
      'segments': [
        {'segmentNo': 1, 'imageStatus': 'READY', 'videoStatus': 'REJECTED'},
      ],
      'generations': [
        {
          'id': '9',
          'segmentNo': 1,
          'kind': 'VIDEO',
          'status': 'SUCCEEDED',
          'hasMedia': true,
          'elapsedMs': 90000,
        },
      ],
    });
    expect(detail.mv.settledPoints, 27);
    expect(detail.mv.refundedPoints, 53);
    expect(detail.mv.deleted, isTrue);
    expect(detail.field('videoModel'), 'video-m');
    expect(detail.segments.single.videoStatus, 'REJECTED');
    expect(detail.segments.single.shots, isEmpty);
    expect(detail.segments.single.cellCount, isNull);
    expect(detail.generations.single.isImage, isFalse);
    expect(detail.generations.single.hasMedia, isTrue);
    expect(detail.generations.single.requestSummary, isNull);
    expect(detail.script, isNull);
  });

  test('MV 详情的剧本、每段镜头和格数、请求要点按后端字段解析', () {
    final shot = {
      'shotNo': 1,
      'startMs': 0,
      'endMs': 2500,
      'lyric': '第一句',
      'caption': '海边日落',
      'visualPrompt': 'sunset beach',
      'chorus': true,
    };
    final detail = MelodeerMvDetail.fromJson({
      'mv': {
        'id': '6',
        'status': 'AWAITING_CONFIRM',
        'qualityTier': 'FHD',
        'userIdea': '温暖一点',
        'language': 'zh-Hans',
        'script': {
          'storyline': '一家人在海边',
          'shots': [shot],
        },
      },
      'segments': [
        {
          'segmentNo': 1,
          'imageStatus': 'READY',
          'videoStatus': 'WAITING',
          'imageGenerationId': '11',
          'shots': [shot],
          'cellCount': 1,
        },
      ],
      'generations': [
        {
          'id': '11',
          'segmentNo': 1,
          'kind': 'IMAGE',
          'status': 'SUCCEEDED',
          'hasMedia': true,
          'requestParams': {
            'layout': '1x1',
            'cells': 1,
            'width': 1080,
            'height': 1920,
          },
        },
        {
          'id': '12',
          'segmentNo': 1,
          'kind': 'VIDEO',
          'status': 'SUBMITTED',
          'requestParams': {
            'durationSeconds': 5,
            'resolution': '1080P',
            'aspectRatio': '9:16',
            'referenceImages': 1,
          },
        },
      ],
    });
    expect(detail.field('qualityTier'), 'FHD');
    expect(detail.field('userIdea'), '温暖一点');
    expect(detail.field('language'), 'zh-Hans');
    expect(detail.script!.storyline, '一家人在海边');
    expect(detail.script!.shots.single.chorus, isTrue);
    expect(detail.script!.shots.single.visualPrompt, 'sunset beach');
    final segment = detail.segments.single;
    expect(segment.imageGenerationId, '11');
    expect(segment.cellCount, 1);
    expect(segment.shots.single.caption, '海边日落');
    expect(detail.generations[0].requestSummary, '画布 1080×1920 · 1 格 · 排法 1x1');
    expect(detail.generations[1].requestSummary, '5 秒 · 清晰度 1080P · 参考图 1 张');
  });

  test('情景写歌、MV 配置、MV 任务只在小鹿写歌菜单里', () {
    const added = [
      AdminSection.melodeerScenarios,
      AdminSection.melodeerMvSettings,
      AdminSection.melodeerMvs,
    ];
    expect(melodeerSections, containsAll(added));
    expect(visibleAdminSectionsForAppCode('melodeer'), containsAll(added));
    for (final section in added) {
      expect(
        visibleAdminSectionsForAppCode('solfeggio'),
        isNot(contains(section)),
      );
    }
    final melodeer = visibleAdminSectionsForAppCode('melodeer');
    expect(
      melodeer.indexOf(AdminSection.melodeerScenarios),
      melodeer.indexOf(AdminSection.melodeerOptions) + 1,
    );
    expect(adminSectionTitle(AdminSection.melodeerScenarios), '小鹿写歌 · 情景写歌');
  });
}
