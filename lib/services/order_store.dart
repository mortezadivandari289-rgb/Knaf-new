import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../models/address.dart';
import '../models/cart_line.dart';
import 'notification_service.dart';
import 'order_local_persist.dart';
import 'notification_inbox.dart';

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

  Future<void> _notify(String title, String body, {String? orderId, String recipientRole = 'all'}) async {
    _showBanner(body);
    await NotificationInbox.instance.add(title: title, body: body, orderId: orderId, recipientRole: recipientRole);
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

  Future<void> _persist(Order order) async {
    await OrderLocalPersist.save(_orders);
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
    DeliveryType deliveryType = DeliveryType.delivery,
    String? deliveryAddressText,
    String? deliveryAddressTitle,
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
      deliveryType: deliveryType,
      deliveryAddressText: deliveryAddressText,
      deliveryAddressTitle: deliveryAddressTitle,
    );
    _orders.insert(0, order);
    _notify(
      'سفارش جدید برای فروشنده',
      'سفارش ${order.orderNumber} توسط مشتری ثبت شد و منتظر بررسی شماست.',
      orderId: order.id,
      recipientRole: 'seller',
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
    _notify('ویرایش سفارش', 'جزئیات سفارش ${updated.orderNumber} توسط فروشنده ویرایش شد.', orderId: updated.id, recipientRole: 'customer');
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
    if (current.status != OrderStatus.pendingPrice && current.status != OrderStatus.priced) return null;

    double total = 0;
    for (final item in pricedItems) {
      if (item.supplyMode == ItemSupplyMode.unavailable) continue;
      total += (item.unitPrice ?? 0) * item.quantity;
    }

    final updated = current.copyWith(
      status: OrderStatus.priced,
      items: pricedItems.map((item) => item.copyWith(customerDecision: CustomerItemDecision.pending)).toList(growable: false),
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
      recipientRole: 'customer',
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
    if (current.items.isEmpty) return null;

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
      'تأیید مشتری',
      'مشتری سفارش ${updated.orderNumber} را تأیید کرد.',
      orderId: updated.id,
      recipientRole: 'seller',
    );
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? customerRemovePendingItem({required String orderId, required String itemId}) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.pendingPrice || !current.items.any((item) => item.id == itemId)) return null;
    final removed = current.items.firstWhere((item) => item.id == itemId);
    final remaining = current.items.where((item) => item.id != itemId).toList(growable: false);
    final updated = current.copyWith(items: remaining, status: remaining.isEmpty ? OrderStatus.cancelled : current.status, clearEstimatedTotal: true);
    _orders[index] = updated;
    _notify('ویرایش سفارش توسط مشتری', remaining.isEmpty
        ? 'مشتری سفارش ${updated.orderNumber} را حذف کرد.'
        : 'مشتری قلم «${removed.productName}» را از سفارش ${updated.orderNumber} حذف کرد.', orderId: updated.id, recipientRole: 'seller');
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? customerEditPendingItem({required String orderId, required String itemId, required int quantity, DateTime? requestedAt, bool clearRequestedAt = false}) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0 || quantity < 1) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.pendingPrice) return null;
    final itemIndex = current.items.indexWhere((item) => item.id == itemId);
    if (itemIndex < 0) return null;
    final old = current.items[itemIndex];
    final items = List<OrderItem>.from(current.items);
    items[itemIndex] = old.copyWith(quantity: quantity, customerRequestedAt: requestedAt, clearCustomerRequestedAt: clearRequestedAt);
    final updated = current.copyWith(items: items, clearEstimatedTotal: true);
    _orders[index] = updated;
    _notify('ویرایش سفارش توسط مشتری', 'مشتری تعداد یا تاریخ موردنیاز «${old.productName}» را در سفارش ${updated.orderNumber} تغییر داده است.', orderId: updated.id, recipientRole: 'seller');
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? customerSetItemNote({required String orderId, required String itemId, required String? note}) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.pendingPrice && current.status != OrderStatus.priced) return null;
    final itemIndex = current.items.indexWhere((item) => item.id == itemId);
    if (itemIndex < 0) return null;
    final clean = note?.trim() ?? '';
    final old = current.items[itemIndex];
    if ((old.customerItemNote ?? '') == clean) return current;
    final items = List<OrderItem>.from(current.items);
    items[itemIndex] = old.copyWith(customerItemNote: clean.isEmpty ? null : clean, clearCustomerItemNote: clean.isEmpty);
    final updated = current.copyWith(items: items);
    _orders[index] = updated;
    if (clean.isNotEmpty) {
      _notify('توضیح مشتری درباره یک قلم', 'مشتری درباره «${old.productName}» در سفارش ${updated.orderNumber} توضیحی ثبت کرده است.', orderId: updated.id, recipientRole: 'seller');
    }
    notifyListeners();
    _persist(updated);
    return updated;
  }

  Order? customerSetItemDecision({required String orderId, required String itemId, required CustomerItemDecision decision}) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.priced) return null;
    final itemIndex = current.items.indexWhere((item) => item.id == itemId);
    if (itemIndex < 0) return null;
    final oldItem = current.items[itemIndex];
    if (oldItem.customerDecision == decision) return current;
    final items = List<OrderItem>.from(current.items);
    items[itemIndex] = oldItem.copyWith(customerDecision: decision);
    final updated = current.copyWith(items: items);
    _orders[index] = updated;
    _notify('پاسخ مشتری درباره کالا', 'مشتری درباره «${oldItem.productName}» در سفارش ${updated.orderNumber}: ${decision.label}.', orderId: updated.id, recipientRole: 'seller');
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
    if (current.status != OrderStatus.confirmed &&
        current.status != OrderStatus.preparing &&
        current.status != OrderStatus.ready) return null;
    final itemIndex = current.items.indexWhere((item) => item.id == itemId);
    if (itemIndex < 0) return null;
    final currentItem = current.items[itemIndex];
    if (currentItem.status == status) return current;
    if (!currentItem.status.canAdvanceTo(status)) return null;
    final updatedItems = List<OrderItem>.from(current.items);
    updatedItems[itemIndex] = currentItem.copyWith(status: status);
    // Item completion never silently completes the whole order. The seller
    // must advance the order itself through the final "delivered" step.
    final updated = current.copyWith(items: updatedItems);
    _orders[index] = updated;
    _notify(
      'تغییر وضعیت سفارش',
      '${updated.orderNumber}: وضعیت «${updatedItems[itemIndex].productName}» به «${status.label}» تغییر کرد.',
      orderId: updated.id,
      recipientRole: 'customer',
    );
    notifyListeners();
    _persist(updated);
    return updated;
  }


  /// ویرایش مستقل یک قلم در سفارش تأییدشده؛ وضعیت کلی سفارش حفظ می‌شود.
  Order? sellerUpdateConfirmedItem({
    required String orderId,
    required OrderItem updatedItem,
  }) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.confirmed &&
        current.status != OrderStatus.preparing &&
        current.status != OrderStatus.ready) return null;
    final itemIndex = current.items.indexWhere((item) => item.id == updatedItem.id);
    if (itemIndex < 0) return null;
    final existingItem = current.items[itemIndex];
    if (existingItem.status != updatedItem.status &&
        !existingItem.status.canAdvanceTo(updatedItem.status)) return null;

    final updatedItems = List<OrderItem>.from(current.items);
    // Quantity is customer-owned: never accept a seller-side quantity change.
    updatedItems[itemIndex] = updatedItem.copyWith(quantity: current.items[itemIndex].quantity);
    final total = updatedItems.fold<double>(0, (sum, item) {
      if (item.supplyMode == ItemSupplyMode.unavailable) return sum;
      return sum + (item.unitPrice ?? 0) * item.quantity;
    });
    final updated = current.copyWith(
      items: updatedItems,
      quotedTotal: total,
    );
    _orders[index] = updated;
    _notify('به‌روزرسانی سفارش', 'جزئیات «${updatedItem.productName}» در سفارش ${updated.orderNumber} تغییر کرد.', orderId: updated.id, recipientRole: 'customer');
    notifyListeners();
    _persist(updated);
    return updated;
  }


  /// Updates seller-level scheduling and note without changing customer quantities.
  Order? sellerUpdateConfirmedOrder({
    required String orderId,
    required String sellerNote,
    required DateTime defaultReadyAt,
  }) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (current.status != OrderStatus.confirmed &&
        current.status != OrderStatus.preparing &&
        current.status != OrderStatus.ready) return null;

    final items = current.items.map((item) {
      if (item.supplyMode != ItemSupplyMode.available) return item;
      // Respect an individually selected delayed date; apply the order date
      // to the standard available items, retaining any customer quantity/date.
      final requested = item.customerRequestedAt;
      final readyAt = requested == null
          ? defaultReadyAt
          : DateTime(requested.year, requested.month, requested.day,
              defaultReadyAt.hour, defaultReadyAt.minute);
      return item.copyWith(readyAt: readyAt);
    }).toList(growable: false);
    final note = sellerNote.trim();
    final updated = current.copyWith(
      items: items,
      sellerNote: note.isEmpty ? null : note,
      clearSellerNote: note.isEmpty,
    );
    _orders[index] = updated;
    _notify('به‌روزرسانی سفارش', 'زمان‌بندی یا یادداشت سفارش ${updated.orderNumber} تغییر کرد.', orderId: updated.id, recipientRole: 'customer');
    notifyListeners();
    _persist(updated);
    return updated;
  }


  Order? updateStatus(String orderId, OrderStatus status) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return null;
    final current = _orders[index];
    if (!current.status.canAdvanceTo(status)) return null;
    final updated = current.copyWith(status: status);
    _orders[index] = updated;
    _notify(
      'وضعیت سفارش',
      '${updated.orderNumber}: ${status.sellerLabel}',
      orderId: orderId,
      recipientRole: 'customer',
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
