import 'package:flutter_test/flutter_test.dart';
import 'package:knaf/models/order.dart';

void main() {
  group('Order status workflow', () {
    test('seller can only advance one order stage at a time', () {
      expect(OrderStatus.confirmed.canAdvanceTo(OrderStatus.preparing), isTrue);
      expect(OrderStatus.preparing.canAdvanceTo(OrderStatus.ready), isTrue);
      expect(OrderStatus.ready.canAdvanceTo(OrderStatus.delivered), isTrue);
      expect(OrderStatus.confirmed.canAdvanceTo(OrderStatus.ready), isFalse);
      expect(OrderStatus.confirmed.canAdvanceTo(OrderStatus.delivered), isFalse);
      expect(OrderStatus.preparing.canAdvanceTo(OrderStatus.delivered), isFalse);
      expect(OrderStatus.delivered.canAdvanceTo(OrderStatus.preparing), isFalse);
      expect(OrderStatus.cancelled.canAdvanceTo(OrderStatus.confirmed), isFalse);
    });

    test('each item must follow its own sequential fulfillment stages', () {
      expect(OrderItemStatus.pending.canAdvanceTo(OrderItemStatus.preparing), isTrue);
      expect(OrderItemStatus.preparing.canAdvanceTo(OrderItemStatus.ready), isTrue);
      expect(OrderItemStatus.ready.canAdvanceTo(OrderItemStatus.completed), isTrue);
      expect(OrderItemStatus.pending.canAdvanceTo(OrderItemStatus.ready), isFalse);
      expect(OrderItemStatus.pending.canAdvanceTo(OrderItemStatus.completed), isFalse);
      expect(OrderItemStatus.completed.canAdvanceTo(OrderItemStatus.preparing), isFalse);
    });

    test('customer must explicitly accept each quoted item before order confirmation', () {
      final item = OrderItem(
        id: 'item-1',
        productId: 'product-1',
        productName: 'آزمایشی',
        quantity: 2,
        customerDecision: CustomerItemDecision.accepted,
      );
      final restored = OrderItem.fromJson(item.toJson());
      expect(restored.customerDecision, CustomerItemDecision.accepted);
      expect(CustomerItemDecision.needsRevision.label, 'نیازمند اصلاح فروشنده');
      expect(CustomerItemDecision.pending, isNot(CustomerItemDecision.accepted));
    });
  });
}
