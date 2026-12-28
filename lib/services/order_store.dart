import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import '../models/order.dart';
import '../models/cart_line.dart';
import 'notification_service.dart';
import 'order_repository.dart';
import 'supabase_service.dart';
import 'session.dart';
import 'order_local_persist.dart';

class OrderStore extends ChangeNotifier {
  OrderStore._();
  static final OrderStore instance = OrderStore._();

  final List<Order> _orders = [];
  String? _bannerMessage;
  bool _loadedFromCloud = false;
  RealtimeChannel? _realtimeChannel;
  bool _refreshingRealtime = false;
  bool _refreshAgain = false;

  List<Order> get orders => List.unmodifiable(_orders);
  String? get bannerMessage => _bannerMessage;
  bool get isCloudEnabled => OrderRepository.instance.enabled;

  List<Order> ordersForCustomer(String customerId) =>
      _orders.where((o) => o.customerId == customerId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Order> ordersForSeller() =>
      List<Order>.from(_orders)..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> loadLocal() async {
    final loaded = await OrderLocalPersist.load();
    if (loaded.isEmpty) return;
    final byId = {for (final o in _orders) o.id: o};
    for (final o in loaded) {
      byId.putIfAbsent(o.id, () => o);
    }
    _orders
      ..clear()
      ..addAll(byId.values);
    _orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  void clearBanner() {
    _bannerMessage = null;
    notifyListeners();
  }

  void _showBanner(String message) {
    _bannerMessage = message;
    notifyListeners();
  }

  Future<void> _notify(String title, String body, {String? orderId}) async {
    _showBanner(body);
    try {
      await NotificationService.instance.show(
        title: title,
        body: body,
        orderId: orderId,
      );
    } catch (e, st) {
      debugPrint('Notification show failed: $e\n$st');
    }
  }

  void startRealtimeSync() {
    final client = SupabaseService.instance.client;
    if (client == null || _realtimeChannel != null) return;

    _realtimeChannel = client
        .channel('knaf-orders-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (_) => unawaited(_refreshFromRealtime()),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'order_items',
          callback: (_) => unawaited(_refreshFromRealtime()),
        )
        .subscribe();
  }

  Future<void> _refreshFromRealtime() async {
    if (_refreshingRealtime) {
      _refreshAgain = true;
      return;
    }
    _refreshingRealtime = true;
    try {
      do {
        _refreshAgain = false;
        await Future<void>.delayed(const Duration(milliseconds: 300));
        final remote = await OrderRepository.instance.fetchAll();
        if (remote.isEmpty) continue;

        final previous = {for (final order in _orders) order.id: order};
        _orders
          ..clear()
          ..addAll(remote);
        notifyListeners();

        if (!Session.instance.isLoggedIn) continue;
        for (final order in remote) {
          final old = previous[order.id];
          if (old == null) {
            if (Session.instance.isSeller) {
              await NotificationService.instance.show(
                title: 'سفارش جدید',
                body: 'سفارش ${order.orderNumber} از طرف مشتری ثبت شد.',
                orderId: order.id,
              );
            }
            continue;
          }
          var itemStatusChanged = false;
          if (!Session.instance.isSeller) {
            final oldItems = {for (final item in old.items) item.id: item};
            for (final item in order.items) {
              final previousItem = oldItems[item.id];
              if (previousItem != null && previousItem.status != item.status) {
                itemStatusChanged = true;
                final label = switch (item.status) {
                  OrderItemStatus.pending => 'در انتظار آماده‌سازی',
                  OrderItemStatus.preparing => 'در حال آماده‌سازی',
                  OrderItemStatus.ready => 'آماده شده',
                  OrderItemStatus.completed => 'تحویل شده',
                };
                await NotificationService.instance.show(
                  title: 'به‌روزرسانی یک قلم کالا',
                  body: '«${item.productName}» در سفارش ${order.orderNumber}: $label.',
                  orderId: order.id,
                );
              }
            }
          }
          if (old.status == order.status) continue;

          if (Session.instance.isSeller && order.status == OrderStatus.confirmed) {
            await NotificationService.instance.show(
              title: 'تأیید سفارش توسط مشتری',
              body: 'مشتری سفارش ${order.orderNumber} را تأیید کرد.',
              orderId: order.id,
            );
          } else if (!Session.instance.isSeller) {
            final message = switch (order.status) {
              OrderStatus.priced => 'قیمت سفارش ${order.orderNumber} آماده شد.',
              OrderStatus.preparing => 'آماده‌سازی سفارش ${order.orderNumber} شروع شد.',
              OrderStatus.ready => 'سفارش ${order.orderNumber} آماده تحویل است.',
              OrderStatus.delivered => itemStatusChanged ? null : 'سفارش ${order.orderNumber} تحویل شد.',
              _ => null,
            };
            if (message != null) {
              await NotificationService.instance.show(
                title: 'به‌روزرسانی سفارش',
                body: message,
                orderId: order.id,
              );
            }
          }
        }
      } while (_refreshAgain);
    } catch (e, st) {
      debugPrint('OrderStore realtime refresh: $e\n$st');
    } finally {
      _refreshingRealtime = false;
    }
  }

  Future<void> _persist(Order order) async {
    await OrderLocalPersist.save(_orders);
    if (!OrderRepository.instance.enabled) return;
    await OrderRepository.instance.upsertOrder(order);
  }

  Future<void> loadFromCloud() async {
    if (!OrderRepository.instance.enabled) return;
    if (_loadedFromCloud && _orders.isNotEmpty) return;
    final remote = await OrderRepository.instance.fetchAll();
    if (remote.isEmpty) {
      _loadedFromCloud = true;
      return;
    }
    _orders
      ..clear()
      ..addAll(remote);
    _loadedFromCloud = true;
    await OrderLocalPersist.save(_orders);
    notifyListeners();
  }

  String _nextOrderNumber() {
    final n = _orders.length + 1;
    return 'KNF-${n.toString().padLeft(4, '0')}';
  }

  Order createOrderFromCart({
    required String customerId,
    required String customerName,
    String? customerPhone,
    String? customerCompany,
    required List<CartLine> cartItems,
    String? customerNote,
  }) {
    final items = <OrderItem>[];
    for (final line in cartItems) {
      final base = orderItemFromProduct(line.product, quantity: line.quantity);
      items.add(base.copyWith(customerRequestedAt: line.customerRequestedAt));
    }
    final estimated = cartItems.fold<double>(
      0, (sum, line) => sum + line.product.price * line.quantity,
    );

    final note = customerNote?.trim();
    final order = Order(
      id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
      orderNumber: _nextOrderNumber(),
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerCompany: customerCompany,
      status: OrderStatus.pendingPrice,
      items: items,
      estimatedTotal: estimated,
      customerNote: (note == null || note.isEmpty) ? null : note,
      createdAt: DateTime.now(),
    );
    _orders.insert(0, order);
    _notify(
      'سفارش جدید',
      'سفارش ${order.orderNumber} ثبت شد. منتظر قیمت‌گذاری فروشنده.',
      orderId: order.id,
    );
    notifyListeners();
    _persist(order);
    return order;
  }

  Order? sellerEditPendingOrder({
    required String orderId,
    required List<OrderItem> items,
  }) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0 || items.isEmpty) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.pendingPrice) return null;

    final updated = current.copyWith(items: List<OrderItem>.unmodifiable(items), clearEstimatedTotal: true);
    _orders[index] = updated;
    _showBanner('جزئیات سفارش ${updated.orderNumber} ویرایش شد.');
    _persist(updated);
    notifyListeners();
    return updated;
  }

  Order? sellerQuote({
    required String orderId,
    required List<OrderItem> pricedItems,
    String? sellerNote,
    String? sellerId,
  }) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.pendingPrice) return null;

    double total = 0;
    for (final item in pricedItems) {
      if (item.supplyMode == ItemSupplyMode.unavailable) continue;
      total += (item.unitPrice ?? 0) * item.quantity;
    }

    final updated = current.copyWith(
      status: OrderStatus.priced,
      items: pricedItems,
      quotedTotal: total,
      sellerNote: sellerNote,
      quotedAt: DateTime.now(),
      sellerId: sellerId,
    );
    _orders[index] = updated;
    _notify(
      'قیمت سفارش آماده شد',
      'سفارش ${updated.orderNumber}: ${total.toStringAsFixed(0)} تومان — منتظر تأیید مشتری',
      orderId: updated.id,
    );
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? customerConfirm({required String orderId, String? customerNote}) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.priced) return null;

    final extra = customerNote?.trim();
    String? merged = current.customerNote;
    if (extra != null && extra.isNotEmpty) {
      if (merged == null || merged.isEmpty) {
        merged = extra;
      } else {
        merged = '$merged\n—\n$extra';
      }
    }

    final updated = current.copyWith(
      status: OrderStatus.confirmed,
      customerConfirmedAt: DateTime.now(),
      customerNote: merged,
    );
    _orders[index] = updated;
    _notify(
      'تأیید نهایی',
      'سفارش ${updated.orderNumber} توسط مشتری تأیید شد.',
      orderId: updated.id,
    );
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? updateItemStatus({
    required String orderId,
    required String itemId,
    required OrderItemStatus status,
  }) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    final itemIndex = current.items.indexWhere((item) => item.id == itemId);
    if (itemIndex < 0) return null;
    final updatedItems = List<OrderItem>.from(current.items);
    updatedItems[itemIndex] = updatedItems[itemIndex].copyWith(status: status);
    final allCompleted = updatedItems.isNotEmpty &&
        updatedItems.every((item) => item.status == OrderItemStatus.completed);
    final updated = current.copyWith(
      items: updatedItems,
      status: allCompleted ? OrderStatus.delivered : current.status,
    );
    _orders[index] = updated;
    _showBanner('وضعیت «${updatedItems[itemIndex].productName}» ثبت شد.');
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? updateStatus(String orderId, OrderStatus status) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final updated = _orders[index].copyWith(status: status);
    _orders[index] = updated;
    _notify(
      'وضعیت سفارش',
      '${updated.orderNumber}: ${status.sellerLabel}',
      orderId: orderId,
    );
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? getById(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }
}
