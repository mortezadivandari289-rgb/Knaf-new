import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../models/product.dart';
import 'notification_service.dart';
import 'order_repository.dart';

class OrderStore extends ChangeNotifier {
  OrderStore._();
  static final OrderStore instance = OrderStore._();

  final List<Order> _orders = [];
  String? _bannerMessage;
  bool _loadedFromCloud = false;

  List<Order> get orders => List.unmodifiable(_orders);
  String? get bannerMessage => _bannerMessage;
  bool get isCloudEnabled => OrderRepository.instance.enabled;

  List<Order> ordersForCustomer(String customerId) =>
      _orders.where((o) => o.customerId == customerId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Order> ordersForSeller() =>
      List<Order>.from(_orders)..sort((a, b) => b.createdAt.compareTo(a.createdAt));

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
    await NotificationService.instance.show(title: title, body: body, orderId: orderId);
  }

  Future<void> _persist(Order order) async {
    if (!OrderRepository.instance.enabled) return;
    await OrderRepository.instance.upsertOrder(order);
  }

  /// بارگذاری سفارش‌ها از ابر (اگر Supabase تنظیم شده باشد)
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
    notifyListeners();
  }

  String _nextOrderNumber() {
    final n = _orders.length + 1;
    return 'KNF-${n.toString().padLeft(4, '0')}';
  }

  Order createOrderFromCart({
    required String customerId,
    required String customerName,
    required List<Product> cartProducts,
    String? customerNote,
  }) {
    final items = <OrderItem>[];
    final grouped = <String, int>{};
    for (final p in cartProducts) {
      grouped[p.id] = (grouped[p.id] ?? 0) + 1;
    }
    for (final entry in grouped.entries) {
      final product = cartProducts.firstWhere((p) => p.id == entry.key);
      items.add(orderItemFromProduct(product, quantity: entry.value));
    }

    double estimated = 0;
    for (final p in cartProducts) {
      estimated += p.price;
    }

    final note = customerNote?.trim();
    final order = Order(
      id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
      orderNumber: _nextOrderNumber(),
      customerId: customerId,
      customerName: customerName,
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
