import 'product.dart';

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
        return 'منتظر قیمت‌گذاری';
      case OrderStatus.priced:
        return 'منتظر تأیید شما';
      case OrderStatus.confirmed:
        return 'تأیید شده';
      case OrderStatus.preparing:
        return 'در حال آماده‌سازی';
      case OrderStatus.ready:
        return 'آماده تحویل';
      case OrderStatus.delivered:
        return 'تحویل شده';
      case OrderStatus.cancelled:
        return 'لغو شده';
    }
  }

  String get sellerLabel {
    switch (this) {
      case OrderStatus.pendingPrice:
        return 'نیاز به قیمت‌گذاری';
      case OrderStatus.priced:
        return 'منتظر تأیید مشتری';
      case OrderStatus.confirmed:
        return 'تأیید شده توسط مشتری';
      case OrderStatus.preparing:
        return 'در حال آماده‌سازی';
      case OrderStatus.ready:
        return 'آماده تحویل';
      case OrderStatus.delivered:
        return 'تحویل شده';
      case OrderStatus.cancelled:
        return 'لغو شده';
    }
  }

  String get code {
    switch (this) {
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

  static OrderStatus fromCode(String code) {
    switch (code) {
      case 'pending_price':
        return OrderStatus.pendingPrice;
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
      default:
        return OrderStatus.pendingPrice;
    }
  }
}

class OrderItem {
  final String id;
  final String productId;
  final String productName;
  final int quantity;
  final double? unitPrice;
  final double? lineTotal;

  const OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    this.unitPrice,
    this.lineTotal,
  });

  OrderItem copyWith({int? quantity, double? unitPrice, double? lineTotal}) {
    return OrderItem(
      id: id,
      productId: productId,
      productName: productName,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      lineTotal: lineTotal ?? this.lineTotal,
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
  final int? prepHours;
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
    this.prepHours,
    this.sellerNote,
    this.quotedAt,
    this.customerConfirmedAt,
    this.customerNote,
    required this.createdAt,
  });

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  Order copyWith({
    OrderStatus? status,
    double? quotedTotal,
    int? prepHours,
    String? sellerNote,
    DateTime? quotedAt,
    DateTime? customerConfirmedAt,
    String? customerNote,
    List<OrderItem>? items,
  }) {
    return Order(
      id: id,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      sellerId: sellerId,
      status: status ?? this.status,
      items: items ?? this.items,
      estimatedTotal: estimatedTotal,
      quotedTotal: quotedTotal ?? this.quotedTotal,
      prepHours: prepHours ?? this.prepHours,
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
