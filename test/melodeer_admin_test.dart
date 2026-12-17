import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/models/melodeer_models.dart';
import 'package:lumen_labs_admin/pages/shell_page.dart';

void main() {
  group('小鹿写歌后台', () {
    test('后端不带时区的时间按 UTC 解析', () {
      final parsed = parseMelodeerUtc('2026-12-17T08:30:00');
      expect(parsed, DateTime.utc(2026, 12, 17, 8, 30));
      expect(parseMelodeerUtc('2026-12-17T08:30:00Z'), parsed);
      expect(parseMelodeerUtc(null), isNull);
      expect(parseMelodeerUtc(''), isNull);
    });

    test('小鹿写歌菜单只在当前 App 是小鹿写歌时出现，别的 App 的专属页不出现', () {
      final melodeer = visibleAdminSectionsForAppCode('melodeer');
      final solfeggio = visibleAdminSectionsForAppCode('solfeggio');
      expect(melodeer, containsAll(melodeerSections));
      expect(melodeer, isNot(contains(AdminSection.solfeggioCatalog)));
      expect(melodeer, isNot(contains(AdminSection.offerHunter)));
      for (final section in melodeerSections) {
        expect(solfeggio, isNot(contains(section)));
        expect(
          visibleAdminSectionsForAppCode('android_interview'),
          isNot(contains(section)),
        );
      }
    });

    test('可以切到小鹿写歌，切换时 X-App-Code 跟着变', () {
      final api = ApiClient(baseUrl: 'http://localhost:8090');
      final repository = AdminRepository(api: api, operator: 'admin');
      repository.switchAppCode('melodeer');
      expect(repository.selectedAppCode, 'melodeer');
      expect(api.appCode, 'melodeer');
      expect(
        const AdminAppOption(appCode: 'melodeer', schema: 'melodeer').label,
        '小鹿写歌',
      );
      repository.switchAppCode('solfeggio');
      expect(api.appCode, 'solfeggio');
    });

    test('任务、作品、审核结果按后端字段解析', () {
      final task = MelodeerTaskDetail.fromJson({
        'id': '12',
        'userId': 7,
        'mode': 'cover',
        'status': 'GENERATING',
        'settlementStatus': 'FROZEN',
        'createdAt': '2026-12-17T08:00:00',
        'providerError': 'GENERATE_SONG 渠道错误 402: credits',
        'work': {
          'id': '34',
          'displayStatus': 'IN_REVIEW',
          'tracks': [
            {
              'id': 5,
              'order': 1,
              'storageStatus': 'STORED',
              'audioAvailable': true,
            },
          ],
        },
      });
      expect(task.item.running, isTrue);
      expect(task.item.userId, '7');
      expect(task.field('providerError'), contains('402'));
      expect(task.work!.tracks.single.audioAvailable, isTrue);
      expect(task.item.createdAt, DateTime.utc(2026, 12, 17, 8));

      final work = MelodeerWorkItem.fromJson({
        'id': '34',
        'disabled': true,
        'purged': true,
        'trackCount': 2,
        'refundedPoints': 20,
      });
      expect(work.disabled && work.purged, isTrue);
      expect(work.refundedPoints, 20);

      final result = MelodeerReviewResult.fromJson({
        'reviewStatus': 'REJECTED',
        'alreadyApplied': true,
        'refundedPoints': 20,
        'message': '作品已是不通过，不重复退回积分',
      });
      expect(result.alreadyApplied, isTrue);
    });

    test('参数设置和审核开关按后端请求结构输出', () {
      final settings = MelodeerSettings.fromJson({
        'timeoutMinutes': 45,
        'alertReceivers': ['ops@example.com'],
        'alertThresholds': {'failureMinCount': 4},
      });
      expect(settings.toJson()['alertThresholds'], {
        'stuckGraceMinutes': 10,
        'failureRatePercent': 50,
        'failureMinCount': 4,
      });
      final policy =
          MelodeerModerationPolicy.fromJson({
            'manualReviewEnabled': false,
            'reviewSteps': {'workAudio': true},
          }).copyWith(
            manualReviewEnabled: true,
            stepKey: 'workAudio',
            stepEnabled: false,
          );
      expect(policy.toJson(), {
        'thirdPartyReviewEnabled': false,
        'manualReviewEnabled': true,
        'failClosed': false,
        'reviewSteps': {'workAudio': false},
      });
    });
  });
}
