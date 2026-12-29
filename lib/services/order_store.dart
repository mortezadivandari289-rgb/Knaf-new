import 'package:flutter/foundation.dart';
import '../models/address.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import 'local_storage.dart';
import 'notification_service.dart';

class OrderStore extends ChangeNotifier {
  OrderStore._();
  static final OrderStore instance = OrderStore._();

  static const _key = 'orders_v1';

  final List<Order> _orders = [];
  String? _bannerMessage;

  List<Order> get orders => List.unmodifiable(_orders);
  String? get bannerMessage => _bannerMessage;

  List<Order> ordersForCustomer(String customerId) =>
      _orders.where((o) => o.customerId == customerId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Order> ordersForSeller({String query = '', OrderStatus? status}) {
    final q = query.trim();
    var list = List<Order>.from(_orders);
    if (status != null) {
      list = list.where((o) => o.status == status).toList();
    }
    if (q.isNotEmpty) {
      list = list.where((o) {
        final hay =
            '${o.orderNumber} ${o.customerName ?? ''} ${o.customerNote ?? ''} ${o.status.sellerLabel}'
                .toLowerCase();
        return hay.contains(q.toLowerCase());
      }).toList();
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> load() async {
    final raw = LocalStorage.instance.getJson(_key);
    _orders.clear();
    if (raw is List) {
      for (final e in raw) {
        _orders.add(Order.fromJson(Map<String, dynamic>.from(e as Map)));
      }
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    await LocalStorage.instance.setJson(
      _key,
      _orders.map((e) => e.toJson()).toList(),
    );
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
    await NotificationService.instance
        .show(title: title, body: body, orderId: orderId);
  }

  String _nextOrderNumber() {
    final n = _orders.length + 1;
    return 'KNF-${n.toString().padLeft(4, '0')}';
  }

  Order createOrderFromCart({
    required String customerId,
    required String customerName,
    required List<CartItem> cartItems,
    String? customerNote,
    DeliveryType deliveryType = DeliveryType.delivery,
    String? deliveryAddressText,
  }) {
    final items = <OrderItem>[];
    for (final c in cartItems) {
      items.add(orderItemFromProduct(c.product, quantity: c.quantity));
    }

    double estimated = 0;
    for (final c in cartItems) {
      estimated += c.product.price * c.quantity;
    }

    final note = customerNote?.trim();
    final order = Order(
      id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
      orderNumber: _nextOrderNumber(),
      customerId: customerId,
      customerName: customerName,
      status: OrderStatus.pendingPrice,
      items: items,
      estimatedTotal: estimated > 0 ? estimated : null,
      customerNote: (note == null || note.isEmpty) ? null : note,
      createdAt: DateTime.now(),
      deliveryType: deliveryType,
      deliveryAddressText:
          deliveryType == DeliveryType.pickup ? null : deliveryAddressText,
    );
    _orders.insert(0, order);
    _notify(
      'سفارش جدید',
      'سفارش ${order.orderNumber} ثبت شد. منتظر قیمت‌گذاری فروشنده.',
      orderId: order.id,
    );
    notifyListeners();
    _persist();
    return order;
  }

  Order? sellerQuote({
    required String orderId,
    required List<OrderItem> pricedItems,
    String? sellerNote,
    String? internalSellerNote,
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
      internalSellerNote: internalSellerNote,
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
    _persist();
    return updated;
  }

  Order? setInternalNote(String orderId, String? note) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final n = note?.trim();
    if (n == null || n.isEmpty) {
      _orders[index] =
          _orders[index].copyWith(clearInternalSellerNote: true);
    } else {
      _orders[index] =
          _orders[index].copyWith(internalSellerNote: n);
    }
    notifyListeners();
    _persist();
    return _orders[index];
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
    _persist();
    return updated;
  }

  Order? customerCancel(String orderId) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (!current.status.customerCanCancel) return null;
    final updated = current.copyWith(status: OrderStatus.cancelled);
    _orders[index] = updated;
    _notify(
      'لغو سفارش',
      'سفارش ${updated.orderNumber} توسط مشتری لغو شد.',
      orderId: orderId,
    );
    notifyListeners();
    _persist();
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
    _persist();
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
