import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/formatters.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/models/solfeggio_overview_models.dart';

void main() {
  test('overview parses the 2.11.3 sample', () {
    final overview = SolfeggioOverview.fromJson({
      'range': 'LAST_7_DAYS',
      'fromDate': '2026-12-09',
      'toDate': '2026-12-15',
      'users': {
        'total': 1260,
        'guests': 980,
        'registered': 280,
        'newUsers': 64,
        'activeUsers': 210,
        'osIos': 320,
        'osAndroid': 610,
        'osUnknown': 330,
      },
      'members': {
        'active': 12,
        'paidOrders': {'monthly': 2, 'quarterly': 1, 'yearly': 0, 'total': 3},
        'refunds': 0,
      },
      'imports': {
        'created': 41,
        'succeeded': 35,
        'failed': 3,
        'waitingConfirm': 6,
      },
      'practice': {
        'note': 820,
        'sightReading': 95,
        'chord': 140,
        'song': 260,
        'total': 1315,
      },
      'generatedAt': '2026-12-15T20:00:05Z',
    });

    expect(overview.range, SolfeggioOverviewRange.last7Days);
    expect(overview.fromDate, '2026-12-09');
    expect(overview.toDate, '2026-12-15');
    expect(overview.generatedAt, '2026-12-15T20:00:05Z');
    expect(overview.users.total, 1260);
    expect(overview.users.osUnknown, 330);
    expect(overview.members.quarterly, 1);
    expect(overview.members.paidTotal, 3);
    expect(overview.imports.waitingConfirm, 6);
    expect(overview.practice.sightReading, 95);
    expect(overview.practice.total, 1315);
  });

  test('missing groups and numbers default to zero', () {
    final overview = SolfeggioOverview.fromJson({
      'users': {'total': 3},
      'members': {'active': 1},
    }, requested: SolfeggioOverviewRange.last30Days);

    expect(overview.range, SolfeggioOverviewRange.last30Days);
    expect(overview.fromDate, isNull);
    expect(overview.users.total, 3);
    expect(overview.users.osIos, 0);
    expect(overview.members.paidTotal, 0);
    expect(overview.imports.created, 0);
    expect(overview.practice.total, 0);
  });

  test('range api values match the contract', () {
    expect(SolfeggioOverviewRange.values.map((item) => item.apiValue), [
      'TODAY',
      'LAST_7_DAYS',
      'LAST_30_DAYS',
    ]);
  });

  test('share is null when total is zero', () {
    expect(share(0, 0), isNull);
    expect(share(5, 0), isNull);
    expect(share(1, 4), 0.25);
  });

  test('os type label', () {
    expect(osTypeLabel('IOS'), 'iOS');
    expect(osTypeLabel('android'), 'Android');
    expect(osTypeLabel('UNKNOWN'), '未知');
    expect(osTypeLabel(null), '未知');
  });

  test('user client parses and is null for other apps', () {
    final item = BackendUserListItem.fromJson({
      'id': 1042,
      'vipStatus': 'NONE',
      'client': {
        'osType': 'ANDROID',
        'appVersion': '2.3.0',
        'lastActiveAt': '2026-12-15T19:40:12Z',
      },
    });
    expect(item.client?.osType, 'ANDROID');
    expect(item.client?.appVersion, '2.3.0');
    expect(item.client?.lastActiveAt, '2026-12-15T19:40:12Z');

    final unknown = BackendUserListItem.fromJson({
      'id': 988,
      'client': {'osType': 'UNKNOWN', 'appVersion': null, 'lastActiveAt': null},
    });
    expect(unknown.client?.osType, 'UNKNOWN');
    expect(unknown.client?.appVersion, isNull);
    expect(unknown.client?.lastActiveAt, isNull);

    final other = BackendUserListItem.fromJson({'id': 7, 'client': null});
    expect(other.client, isNull);
    expect(BackendUserListItem.fromJson({'id': 8}).client, isNull);
  });
}
