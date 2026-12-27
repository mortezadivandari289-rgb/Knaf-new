import 'package:flutter/foundation.dart';
import '../models/order.dart';
import 'supabase_service.dart';

class OrderRepository {
  OrderRepository._();
  static final OrderRepository instance = OrderRepository._();

  bool get enabled => false; // offline until backend configured

  Future<void> upsertOrder(Order order) async {}

  Future<List<Order>> fetchAll() async => [];

  Map<String, dynamic> _orderRow(Order o) => {
        'id': o.id,
        'order_number': o.orderNumber,
        'customer_id': o.customerId,
        'customer_name': o.customerName,
        'seller_id': o.sellerId,
        'status': o.status.name,
        'estimated_total': o.estimatedTotal,
        'quoted_total': o.quotedTotal,
        'seller_note': o.sellerNote,
        'customer_note': o.customerNote,
        'quoted_at': o.quotedAt?.toUtc().toIso8601String(),
        'customer_confirmed_at': o.customerConfirmedAt?.toUtc().toIso8601String(),
        'created_at': o.createdAt.toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  List<Map<String, dynamic>> _itemRows(Order o) {
    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < o.items.length; i++) {
      final it = o.items[i];
      rows.add({
        'id': it.id,
        'order_id': o.id,
        'product_id': it.productId,
        'product_name': it.productName,
        'quantity': it.quantity,
        'unit_price': it.unitPrice,
        'ready_at': it.readyAt?.toUtc().toIso8601String(),
        'customer_requested_at': it.customerRequestedAt?.toUtc().toIso8601String(),
        'status': it.status.name,
        'supply_mode': it.supplyMode.name,
        'supply_note': it.supplyNote,
        'sort_order': i,
      });
    }
    return rows;
  }

  Order _fromRows(Map<String, dynamic> order, List<Map<String, dynamic>> items) {
    final sorted = List<Map<String, dynamic>>.from(items)
      ..sort((a, b) => ((a['sort_order'] as int?) ?? 0).compareTo((b['sort_order'] as int?) ?? 0));
    return Order(
      id: order['id'] as String,
      orderNumber: order['order_number'] as String? ?? '',
      customerId: order['customer_id'] as String? ?? '',
      customerName: order['customer_name'] as String?,
      sellerId: order['seller_id'] as String?,
      status: _statusFromDb(order['status'] as String?),
      items: sorted
          .map(
            (it) => OrderItem(
              id: it['id'] as String,
              productId: it['product_id'] as String? ?? '',
              productName: it['product_name'] as String? ?? '',
              quantity: (it['quantity'] as num?)?.toInt() ?? 1,
              unitPrice: (it['unit_price'] as num?)?.toDouble(),
              readyAt: it['ready_at'] != null
                  ? DateTime.tryParse(it['ready_at'] as String)?.toLocal()
                  : null,
              customerRequestedAt: it['customer_requested_at'] != null
                  ? DateTime.tryParse(it['customer_requested_at'] as String)?.toLocal()
                  : null,
              status: OrderItemStatus.values.firstWhere(
                (s) => s.name == (it['status'] as String? ?? 'pending'),
                orElse: () => OrderItemStatus.pending,
              ),
              supplyMode: ItemSupplyMode.values.firstWhere(
                (s) => s.name == (it['supply_mode'] as String? ?? 'available'),
                orElse: () => ItemSupplyMode.available,
              ),
              supplyNote: it['supply_note'] as String?,
            ),
          )
          .toList(),
      estimatedTotal: (order['estimated_total'] as num?)?.toDouble(),
      quotedTotal: (order['quoted_total'] as num?)?.toDouble(),
      sellerNote: order['seller_note'] as String?,
      customerNote: order['customer_note'] as String?,
      quotedAt: order['quoted_at'] != null
          ? DateTime.tryParse(order['quoted_at'] as String)?.toLocal()
          : null,
      customerConfirmedAt: order['customer_confirmed_at'] != null
          ? DateTime.tryParse(order['customer_confirmed_at'] as String)?.toLocal()
          : null,
      createdAt: DateTime.tryParse(order['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  OrderStatus _statusFromDb(String? name) {
    return OrderStatus.values.firstWhere(
      (s) => s.name == (name ?? 'pendingPrice'),
      orElse: () => OrderStatus.pendingPrice,
    );
  }
}
