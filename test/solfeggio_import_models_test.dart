import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/formatters.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/models/solfeggio_import_models.dart';
import 'package:lumen_labs_admin/pages/shell_page.dart';

/// M08 F-02 / F-03 自测 7：洛杉矶时间夏令时切换点、等待时长四档、缺值“未知”、菜单只在钢琴视奏显示。
void main() {
  group('formatLosAngelesDateTime', () {
    test('3 月第二个周日 10:00 UTC 切到夏令时（UTC−7）', () {
      // 2026-03-08 是 3 月第二个周日。
      expect(
        formatLosAngelesDateTime('2026-03-08T09:59:00Z'),
        '2026-03-08 01:59',
      );
      expect(
        formatLosAngelesDateTime('2026-03-08T10:00:00Z'),
        '2026-03-08 03:00',
      );
    });

    test('11 月第一个周日 09:00 UTC 切回标准时（UTC−8）', () {
      // 2026-11-01 是 11 月第一个周日。
      expect(
        formatLosAngelesDateTime('2026-11-01T08:59:00Z'),
        '2026-11-01 01:59',
      );
      expect(
        formatLosAngelesDateTime('2026-11-01T09:00:00Z'),
        '2026-11-01 01:00',
      );
    });

    test('冬季、夏季和无效值', () {
      expect(
        formatLosAngelesDateTime('2026-12-15T01:12:40Z'),
        '2026-12-14 17:12',
      );
      expect(
        formatLosAngelesDateTime('2026-07-01T12:00:00Z'),
        '2026-07-01 05:00',
      );
      expect(formatLosAngelesDateTime(null), '-');
      expect(formatLosAngelesDateTime('not-a-time'), '-');
    });
  });

  test('formatWaitDuration 四档', () {
    expect(formatWaitDuration(null), '—');
    expect(formatWaitDuration(59), '不到 1 分钟');
    expect(formatWaitDuration(60), '1 分钟');
    expect(formatWaitDuration(3599), '59 分钟');
    expect(formatWaitDuration(7260), '2 小时 1 分钟');
  });

  test('任务行缺系统和版本显示未知，失败原因按说明→分类→—', () {
    final old = SolfeggioImportTaskItem.fromJson({
      'id': '1',
      'userId': '7',
      'osType': 'UNKNOWN',
      'sourceType': 'IMAGE',
      'status': 'WAITING_CONFIRM',
      'queueDelayed': false,
      'retryCount': 1,
    });
    expect(old.osLabel, '未知');
    expect(old.appVersionLabel, '未知');
    expect(old.sourceLabel, '图片');
    expect(old.statusLabel, '待用户检查');
    expect(old.failureLabel, '—');
    expect(old.nickname, isNull);

    final failed = SolfeggioImportTaskItem.fromJson({
      'id': '2',
      'userId': '8',
      'nickname': '小明',
      'osType': 'IOS',
      'appVersion': '2.3.0',
      'sourceType': 'PDF',
      'status': 'FAILED',
      'queueDelayed': false,
      'retryCount': 3,
      'errorCode': 'RECOGNITION_FAILED',
    });
    expect(failed.osLabel, 'iOS');
    expect(failed.appVersionLabel, '2.3.0');
    expect(failed.failureLabel, 'RECOGNITION_FAILED');
  });

  test('状态条解析', () {
    final summary = SolfeggioImportSummary.fromJson({
      'workerOnline': false,
      'workerLastSeenAt': null,
      'queuedCount': 3,
      'delayedCount': 2,
      'longestWaitSeconds': 7260,
      'failedLast24h': 1,
      'checkedAt': '2026-12-15T03:13:00Z',
    });
    expect(summary.workerLastSeenAt, isNull);
    expect(summary.delayedCount, 2);
    expect(summary.longestWaitSeconds, 7260);
  });

  test('筛选取值和菜单可见性', () {
    expect(SolfeggioImportFilter.values.map((item) => item.apiValue), [
      'ALL',
      'DELAYED',
      'FAILED',
      'WAITING_CONFIRM',
    ]);
    expect(SolfeggioImportFilter.values.map((item) => item.label), [
      '全部',
      '卡住的',
      '失败的',
      '待用户检查',
    ]);
    expect(
      isAdminSectionVisibleForAppCode(
        AdminSection.solfeggioImportTasks,
        'solfeggio',
      ),
      isTrue,
    );
    expect(
      isAdminSectionVisibleForAppCode(
        AdminSection.solfeggioImportTasks,
        'android_interview',
      ),
      isFalse,
    );
  });
}
