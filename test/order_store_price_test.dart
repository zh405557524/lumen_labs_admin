import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/formatters.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';

void main() {
  const snapshot = {'amountCents': 999, 'currency': 'CNY'};
  for (final parse in [
    (Map<String, dynamic> json) => BackendOrder.fromJson(json).storePrice,
    (Map<String, dynamic> json) =>
        AdminPaymentOrderRecord.fromJson(json).storePrice,
  ]) {
    test('订单和用户详情用商店原币，明确区分历史参考价和未查到价格', () {
      String display(Map<String, dynamic>? price) =>
          formatStorePrice(parse({...snapshot, 'storePrice': price}));
      const cny = {'amountCents': 6800, 'currency': 'CNY', 'historical': false};
      expect(display(cny), '¥68.00');
      expect(display({...cny, 'historical': true}), '历史参考价 ¥68.00');
      expect(
        display({...cny, 'currency': 'USD', 'amountCents': 999}),
        r'$9.99',
      );
      expect(display(null), '—');
      expect(display(snapshot), '—');
      expect(display({...cny, 'currency': ''}), '—');
    });
  }
}
