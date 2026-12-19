import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/models/melodeer_models.dart';
import 'package:lumen_labs_admin/pages/shell_page.dart';

/// 小鹿写歌 v1.1.0 后台（M08）逻辑测试：情景写歌配置、MV 配置、MV 判不通过判定、参数设置和任务详情解析、菜单。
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
      'segmentSeconds': 5,
      'storyboardFeePoints': 20,
      'freeRedraws': 5,
      'freeRetriesPerSegment': 0,
      'maxRunning': 1,
      'segmentTimeoutMinutes': 30,
      'maxParallelSegments': 3,
      'saveToAlbumEnabled': false,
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
        'updatedAt': '2026-12-18T10:00:00',
      });
      expect(value.pricePoints, isNull);
      expect(value.settingsConfigured, isFalse);
      expect(value.prompts['video'], 'v');
      expect(value.settings.styles.map((s) => s.code), ['dreamy', 'warm']);
      final out = value.settings.toJson();
      expect(out['saveToAlbumEnabled'], false);
      expect(out['freeRetriesPerSegment'], 0);
      expect((out['styles'] as List).map((s) => s['sortOrder']), [1, 2]);
      expect((out['styles'] as List)[1]['name'], {'en': 'Warm'});
      expect(value.settings.localProblem(), isNull);
    });

    test('localProblem 查出各项越界', () {
      MelodeerMvSettings fresh() => MelodeerMvSettings.fromJson(settingsJson());
      final cases = <String, void Function(MelodeerMvSettings)>{
        '最长秒数': (s) => s.numbers['maxSeconds'] = 61,
        '每段秒数要填': (s) => s.numbers['segmentSeconds'] = 0,
        '每段秒数不能大于最长秒数': (s) => s
          ..numbers['maxSeconds'] = 5
          ..numbers['segmentSeconds'] = 6,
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

  test('判某段不通过：MV 在生成中 / 待合成 / 已完成；没结算时排队、生成中、失败、已出视频的段能判，已结算只有已出视频的段', () {
    const videoStatuses = [
      'WAITING',
      'GENERATING',
      'READY',
      'FAILED',
      'REJECTED',
      'USE_IMAGE',
    ];
    for (final settle in const ['NONE', 'SETTLED', 'REFUNDED']) {
      for (final mv in mvStatuses) {
        for (final video in videoStatuses) {
          final mvOk = {
            'GENERATING',
            'READY_TO_COMPOSE',
            'COMPLETED',
          }.contains(mv);
          final videoOk = settle == 'NONE'
              ? {'WAITING', 'GENERATING', 'FAILED', 'READY'}.contains(video)
              : video == 'READY';
          expect(
            canRejectMelodeerMvSegment(mv, video, settle),
            mvOk && videoOk,
            reason: '$settle $mv $video',
          );
        }
      }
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
        detail('TERMINATED', {'action': 'TERMINATED', 'refundedPoints': 53}),
      ),
      '已终止：结算 27、退回 53',
    );
    expect(
      melodeerMvTerminateMessage(
        detail('COMPLETED', {'action': 'REDO_CANCELLED', 'refundedPoints': 14}),
      ),
      '已取消正在进行的重做，退回 14 积分；MV 仍是已完成',
    );
    expect(
      melodeerMvRejectMessage(
        detail('GENERATING', {'action': 'REJECTED', 'refundedPoints': 14}),
      ),
      '已判不通过，退回 14 积分',
    );
    expect(
      melodeerMvRejectMessage(
        detail('GENERATING', {'action': 'REJECTED', 'refundedPoints': 0}),
      ),
      '已判不通过，积分没变',
    );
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
        {'segmentNo': 1, 'imageStatus': 'READY', 'videoStatus': 'USE_IMAGE'},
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
    expect(detail.segments.single.videoStatus, 'USE_IMAGE');
    expect(detail.generations.single.isImage, isFalse);
    expect(detail.generations.single.hasMedia, isTrue);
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
