import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/pages/common/membership_action_dialog.dart';

void main() {
  testWidgets('非会员默认开通且必须填写结束时间和原因', (tester) async {
    MembershipAction? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                submitted = await showDialog<MembershipAction>(
                  context: context,
                  builder: (_) => const MembershipActionDialog(
                    member: AdminMembershipRecord(
                      userId: '4',
                      phoneMasked: '-',
                      nickname: 'steven dev',
                      entitlementCode: 'VIP',
                      status: 'NONE',
                    ),
                  ),
                );
              },
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('开通'), findsOneWidget);

    await tester.tap(find.text('确认提交'));
    await tester.pump();
    expect(find.text('请填写有效的结束时间和原因'), findsOneWidget);
    expect(submitted, isNull);

    await tester.enterText(find.byType(TextField).at(0), '2030-12-31T23:59:59');
    await tester.enterText(find.byType(TextField).at(1), '客服补偿');
    await tester.tap(find.text('确认提交'));
    await tester.pumpAndSettle();

    expect(submitted?.action, 'OPEN');
    expect(submitted?.reason, '客服补偿');
    expect(submitted?.endAt, DateTime(2030, 12, 31, 23, 59, 59));
  });
}
