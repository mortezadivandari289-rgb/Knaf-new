import '../models/order.dart';

/// Local-only repository. Cloud synchronization is intentionally disabled.
class OrderRepository {
  OrderRepository._();
  static final OrderRepository instance = OrderRepository._();

  bool get enabled => false;

  Future<List<Order>> fetchAll() async => const [];

  Future<void> upsertOrder(Order order) async {}
}
