import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/pages/common/users_page.dart';

class _Repository extends Fake implements AdminRepository {
  @override
  final _Api api = _Api();
  @override
  String get selectedAppCode => 'solfeggio';
  @override
  bool get isSuperAdmin => false;
}

class _Api extends Fake implements ApiClient {
  final calls = <(int, String?)>[];
  @override
  Future<PageResult<BackendUserListItem>> users({
    required int page,
    required int pageSize,
    String? keyword,
    String? status,
    String? createdFrom,
    String? createdTo,
    String? osType,
  }) async {
    calls.add((page, osType));
    return PageResult(
      items: const [],
      page: page,
      pageSize: pageSize,
      total: osType == null ? 10 : 8,
      hasMore: false,
    );
  }

  @override
  Future<AdminUserSummary> userSummary() async => AdminUserSummary.fromJson({});
  @override
  Future<AdminReviewAccount> reviewAccount() async =>
      AdminReviewAccount.fromJson({});
  @override
  Future<PageResult<BackendTestUserItem>> testUsers({
    int page = 1,
    int pageSize = 100,
  }) async => PageResult(
    items: const [],
    page: page,
    pageSize: pageSize,
    total: 0,
    hasMore: false,
  );
}

void main() {
  testWidgets('删除系统标签重新请求全部系统第一页', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: UsersPage(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('os-type-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('未知').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('搜索').first);
    await tester.pumpAndSettle();
    expect(repository.api.calls.last, (1, 'UNKNOWN'));
    final chip = find.byType(InputChip);
    await tester.tapAt(
      tester.getTopRight(chip) + Offset(-18, tester.getSize(chip).height / 2),
    );
    await tester.pumpAndSettle();
    expect(chip, findsNothing);
    expect(repository.api.calls, [(1, null), (1, 'UNKNOWN'), (1, null)]);
  });
}
