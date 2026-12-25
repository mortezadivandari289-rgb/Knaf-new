import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../models/product.dart';

/// ذخیره موقت سفارش‌ها (تا اتصال کامل Supabase)
/// بعداً همین API را به Supabase وصل می‌کنیم.
class OrderStore extends ChangeNotifier {
  OrderStore._();
  static final OrderStore instance = OrderStore._();

  final List<Order> _orders = [];
  String? _bannerMessage;

  List<Order> get orders => List.unmodifiable(_orders);
  String? get bannerMessage => _bannerMessage;

  List<Order> ordersForCustomer(String customerId) =>
      _orders.where((o) => o.customerId == customerId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Order> ordersForSeller() =>
      List<Order>.from(_orders)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Order> get pendingPricing =>
      _orders.where((o) => o.status == OrderStatus.pendingPrice).toList();

  void clearBanner() {
    _bannerMessage = null;
    notifyListeners();
  }

  void _showBanner(String message) {
    _bannerMessage = message;
    notifyListeners();
  }

  String _nextOrderNumber() {
    final n = _orders.length + 1;
    return 'KNF-${n.toString().padLeft(4, '0')}';
  }

  /// ۱. مشتری سفارش ثبت می‌کند → pending_price
  Order createOrderFromCart({
    required String customerId,
    required String customerName,
    required List<Product> cartProducts,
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

    final order = Order(
      id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
      orderNumber: _nextOrderNumber(),
      customerId: customerId,
      customerName: customerName,
      status: OrderStatus.pendingPrice,
      items: items,
      estimatedTotal: cartProducts.fold(0.0, (s, p) => s + p.price),
      createdAt: DateTime.now(),
    );
    _orders.insert(0, order);
    _showBanner('سفارش ${order.orderNumber} ثبت شد. منتظر قیمت‌گذاری فروشنده باشید.');
    notifyListeners();
    return order;
  }

  /// ۲ و ۳. فروشنده قیمت و زمان می‌دهد و تأیید می‌کند → priced
  Order? sellerQuote({
    required String orderId,
    required double quotedTotal,
    required int prepHours,
    String? sellerNote,
    String? sellerId,
  }) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.pendingPrice) return null;

    final updated = current.copyWith(
      status: OrderStatus.priced,
      quotedTotal: quotedTotal,
      prepHours: prepHours,
      sellerNote: sellerNote,
      quotedAt: DateTime.now(),
    );
    _orders[index] = Order(
      id: updated.id,
      orderNumber: updated.orderNumber,
      customerId: updated.customerId,
      customerName: updated.customerName,
      sellerId: sellerId ?? updated.sellerId,
      status: updated.status,
      items: updated.items,
      estimatedTotal: updated.estimatedTotal,
      quotedTotal: updated.quotedTotal,
      prepHours: updated.prepHours,
      sellerNote: updated.sellerNote,
      quotedAt: updated.quotedAt,
      customerConfirmedAt: updated.customerConfirmedAt,
      customerNote: updated.customerNote,
      createdAt: updated.createdAt,
    );
    _showBanner(
      'سفارش ${updated.orderNumber}: قیمت ${quotedTotal.toStringAsFixed(0)} تومان — منتظر تأیید مشتری',
    );
    notifyListeners();
    return _orders[index];
  }

  /// ۵. مشتری تأیید نهایی می‌زند → confirmed
  Order? customerConfirm({
    required String orderId,
    String? customerNote,
  }) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.priced) return null;

    final updated = current.copyWith(
      status: OrderStatus.confirmed,
      customerConfirmedAt: DateTime.now(),
      customerNote: customerNote,
    );
    _orders[index] = updated;
    _showBanner('سفارش ${updated.orderNumber} تأیید نهایی شد.');
    notifyListeners();
    return updated;
  }

  Order? updateStatus(String orderId, OrderStatus status) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    _orders[index] = _orders[index].copyWith(status: status);
    _showBanner('وضعیت سفارش ${_orders[index].orderNumber}: ${status.sellerLabel}');
    notifyListeners();
    return _orders[index];
  }

  Order? getById(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }
}
