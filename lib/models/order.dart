import 'product.dart';

enum OrderItemStatus { pending, preparing, ready, completed }

/// وضعیت تأمین قلم از نظر فروشنده هنگام قیمت‌گذاری
enum ItemSupplyMode {
  /// موجود — با زمان آماده‌سازی کل سفارش
  available,
  /// فعلاً در انبار نیست؛ در تاریخ مشخص تأمین می‌شود
  delayed,
  /// قابل تأمین نیست (به مشتری اعلام می‌شود، حذف خاموش نیست)
  unavailable,
}

extension ItemSupplyModeX on ItemSupplyMode {
  String get label {
    switch (this) {
      case ItemSupplyMode.available:
        return 'موجود';
      case ItemSupplyMode.delayed:
        return 'تأمین در تاریخ دیگر';
      case ItemSupplyMode.unavailable:
        return 'غیرقابل تأمین';
    }
  }

  String get customerLabel {
    switch (this) {
      case ItemSupplyMode.available:
        return 'موجود';
      case ItemSupplyMode.delayed:
        return 'تأمین با تأخیر';
      case ItemSupplyMode.unavailable:
        return 'غیرقابل تأمین (در انبار موجود نیست)';
    }
  }
}

enum OrderStatus {
  pendingPrice,
  priced,
  confirmed,
  preparing,
  ready,
  delivered,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.pendingPrice:
        return 'سفارش جدید';
      case OrderStatus.priced:
        return 'منتظر تأیید شما';
      case OrderStatus.confirmed:
        return 'تأیید شده';
      case OrderStatus.preparing:
        return 'در حال آماده‌سازی';
      case OrderStatus.ready:
        return 'آماده تحویل';
      case OrderStatus.delivered:
        return 'تکمیل شده';
      case OrderStatus.cancelled:
        return 'لغو شده';
    }
  }

  String get sellerLabel {
    switch (this) {
      case OrderStatus.pendingPrice:
        return 'سفارش جدید';
      case OrderStatus.priced:
        return 'منتظر تأیید مشتری';
      case OrderStatus.confirmed:
        return 'تأیید شده توسط مشتری';
      case OrderStatus.preparing:
        return 'در حال آماده‌سازی';
      case OrderStatus.ready:
        return 'آماده تحویل';
      case OrderStatus.delivered:
        return 'تکمیل شده';
      case OrderStatus.cancelled:
        return 'لغو شده';
    }
  }
}

class OrderItem {
  final String id;
  final String productId;
  final String productName;
  final int quantity;
  final double? unitPrice;
  /// زمان آماده‌سازی/تحویل این قلم (ممکن است با بقیه فرق کند)
  final DateTime? readyAt;
  final DateTime? customerRequestedAt;
  final OrderItemStatus status;
  final ItemSupplyMode supplyMode;
  /// توضیح اختیاری برای مشتری (مثلاً علت عدم تأمین)
  final String? supplyNote;

  const OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    this.unitPrice,
    this.readyAt,
    this.customerRequestedAt,
    this.status = OrderItemStatus.pending,
    this.supplyMode = ItemSupplyMode.available,
    this.supplyNote,
  });

  double? get lineTotal {
    if (supplyMode == ItemSupplyMode.unavailable) return null;
    if (unitPrice == null) return null;
    return unitPrice! * quantity;
  }

  OrderItem copyWith({
    int? quantity,
    double? unitPrice,
    bool clearUnitPrice = false,
    DateTime? readyAt,
    bool clearReadyAt = false,
    DateTime? customerRequestedAt,
    bool clearCustomerRequestedAt = false,
    OrderItemStatus? status,
    ItemSupplyMode? supplyMode,
    String? supplyNote,
    bool clearSupplyNote = false,
  }) {
    return OrderItem(
      id: id,
      productId: productId,
      productName: productName,
      quantity: quantity ?? this.quantity,
      unitPrice: clearUnitPrice ? null : (unitPrice ?? this.unitPrice),
      readyAt: clearReadyAt ? null : (readyAt ?? this.readyAt),
      customerRequestedAt: clearCustomerRequestedAt
          ? null
          : customerRequestedAt ?? this.customerRequestedAt,
      status: status ?? this.status,
      supplyMode: supplyMode ?? this.supplyMode,
      supplyNote: clearSupplyNote ? null : (supplyNote ?? this.supplyNote),
    );
  }
}

class Order {
  final String id;
  final String orderNumber;
  final String customerId;
  final String? customerName;
  final String? sellerId;
  final OrderStatus status;
  final List<OrderItem> items;
  final double? estimatedTotal;
  final double? quotedTotal;
  final String? sellerNote;
  final DateTime? quotedAt;
  final DateTime? customerConfirmedAt;
  final String? customerNote;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    this.customerName,
    this.sellerId,
    required this.status,
    required this.items,
    this.estimatedTotal,
    this.quotedTotal,
    this.sellerNote,
    this.quotedAt,
    this.customerConfirmedAt,
    this.customerNote,
    required this.createdAt,
  });

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  /// دیرترین زمان آماده‌سازی بین اقلام قابل تأمین
  DateTime? get latestReadyAt {
    DateTime? latest;
    for (final item in items) {
      if (item.supplyMode == ItemSupplyMode.unavailable) continue;
      if (item.readyAt == null) continue;
      if (latest == null || item.readyAt!.isAfter(latest)) {
        latest = item.readyAt;
      }
    }
    return latest;
  }

  Order copyWith({
    OrderStatus? status,
    List<OrderItem>? items,
    double? quotedTotal,
    bool clearEstimatedTotal = false,
    String? sellerNote,
    DateTime? quotedAt,
    DateTime? customerConfirmedAt,
    String? customerNote,
    String? sellerId,
  }) {
    return Order(
      id: id,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      sellerId: sellerId ?? this.sellerId,
      status: status ?? this.status,
      items: items ?? this.items,
      estimatedTotal: clearEstimatedTotal ? null : estimatedTotal ?? this.estimatedTotal,
      quotedTotal: quotedTotal ?? this.quotedTotal,
      sellerNote: sellerNote ?? this.sellerNote,
      quotedAt: quotedAt ?? this.quotedAt,
      customerConfirmedAt: customerConfirmedAt ?? this.customerConfirmedAt,
      customerNote: customerNote ?? this.customerNote,
      createdAt: createdAt,
    );
  }
}

OrderItem orderItemFromProduct(Product product, {int quantity = 1}) {
  return OrderItem(
    id: 'tmp_${product.id}_${DateTime.now().millisecondsSinceEpoch}',
    productId: product.id,
    productName: product.name,
    quantity: quantity,
  );
}
