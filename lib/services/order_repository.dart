import 'package:flutter/foundation.dart';
import '../models/order.dart';
import 'supabase_service.dart';

class OrderRepository {
  OrderRepository._();
  static final OrderRepository instance = OrderRepository._();

  bool get enabled => SupabaseService.instance.isReady;

  String _statusToDb(OrderStatus s) {
    switch (s) {
      case OrderStatus.pendingPrice:
        return 'pending_price';
      case OrderStatus.priced:
        return 'priced';
      case OrderStatus.confirmed:
        return 'confirmed';
      case OrderStatus.preparing:
        return 'preparing';
      case OrderStatus.ready:
        return 'ready';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  OrderStatus _statusFromDb(String? s) {
    switch (s) {
      case 'priced':
        return OrderStatus.priced;
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'preparing':
        return OrderStatus.preparing;
      case 'ready':
        return OrderStatus.ready;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      case 'pending_price':
      default:
        return OrderStatus.pendingPrice;
    }
  }

  Map<String, dynamic> _orderRow(Order o) => {
        'id': o.id,
        'order_number': o.orderNumber,
        'customer_id': o.customerId,
        'customer_name': o.customerName,
        'seller_id': o.sellerId,
        'status': _statusToDb(o.status),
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
      quotedAt: order['quoted_at'] != null
          ? DateTime.tryParse(order['quoted_at'] as String)?.toLocal()
          : null,
      customerConfirmedAt: order['customer_confirmed_at'] != null
          ? DateTime.tryParse(order['customer_confirmed_at'] as String)?.toLocal()
          : null,
      customerNote: order['customer_note'] as String?,
      createdAt: DateTime.tryParse(order['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  Future<List<Order>> fetchAll() async {
    final client = SupabaseService.instance.client;
    if (client == null) return [];
    try {
      final ordersRes = await client
          .from('orders')
          .select()
          .order('created_at', ascending: false);
      final List<Order> result = [];
      for (final row in ordersRes as List) {
        final map = Map<String, dynamic>.from(row as Map);
        final itemsRes = await client
            .from('order_items')
            .select()
            .eq('order_id', map['id']);
        final items = (itemsRes as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        result.add(_fromRows(map, items));
      }
      return result;
    } catch (e, st) {
      debugPrint('OrderRepository.fetchAll: $e\n$st');
      return [];
    }
  }

  Future<void> upsertOrder(Order order) async {
    final client = SupabaseService.instance.client;
    if (client == null) return;
    try {
      await client.from('orders').upsert(_orderRow(order));
      await client.from('order_items').delete().eq('order_id', order.id);
      final items = _itemRows(order);
      if (items.isNotEmpty) {
        await client.from('order_items').insert(items);
      }
    } catch (e, st) {
      debugPrint('OrderRepository.upsertOrder: $e\n$st');
    }
  }
}
