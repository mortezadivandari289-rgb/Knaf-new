import 'address.dart';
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

  static OrderStatus fromCode(String? s) {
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

  /// مشتری فقط تا قبل از تأیید نهایی می‌تواند لغو کند
  bool get customerCanCancel =>
      this == OrderStatus.pendingPrice || this == OrderStatus.priced;
}

class OrderItem {
  final String id;
  final String productId;
  final String productName;
  final int quantity;
  final double? unitPrice;
  final DateTime? readyAt;

  const OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    this.unitPrice,
    this.readyAt,
  });

  double? get lineTotal => unitPrice == null ? null : unitPrice! * quantity;

  OrderItem copyWith({
    int? quantity,
    double? unitPrice,
    DateTime? readyAt,
  }) {
    return OrderItem(
      id: id,
      productId: productId,
      productName: productName,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      readyAt: readyAt ?? this.readyAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'productName': productName,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'readyAt': readyAt?.toIso8601String(),
      };

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        id: j['id'] as String? ?? '',
        productId: j['productId'] as String? ?? '',
        productName: j['productName'] as String? ?? '',
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        unitPrice: (j['unitPrice'] as num?)?.toDouble(),
        readyAt: j['readyAt'] != null
            ? DateTime.tryParse(j['readyAt'] as String)?.toLocal()
            : null,
      );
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
  /// یادداشت داخلی فقط برای فروشنده
  final String? internalSellerNote;
  final DateTime? quotedAt;
  final DateTime? customerConfirmedAt;
  final String? customerNote;
  final DateTime createdAt;
  final DeliveryType deliveryType;
  final String? deliveryAddressText;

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
    this.internalSellerNote,
    this.quotedAt,
    this.customerConfirmedAt,
    this.customerNote,
    required this.createdAt,
    this.deliveryType = DeliveryType.delivery,
    this.deliveryAddressText,
  });

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  DateTime? get latestReadyAt {
    DateTime? latest;
    for (final item in items) {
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
    String? sellerNote,
    String? internalSellerNote,
    DateTime? quotedAt,
    DateTime? customerConfirmedAt,
    String? customerNote,
    String? sellerId,
    DeliveryType? deliveryType,
    String? deliveryAddressText,
  }) {
    return Order(
      id: id,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      sellerId: sellerId ?? this.sellerId,
      status: status ?? this.status,
      items: items ?? this.items,
      estimatedTotal: estimatedTotal,
      quotedTotal: quotedTotal ?? this.quotedTotal,
      sellerNote: sellerNote ?? this.sellerNote,
      internalSellerNote: internalSellerNote ?? this.internalSellerNote,
      quotedAt: quotedAt ?? this.quotedAt,
      customerConfirmedAt: customerConfirmedAt ?? this.customerConfirmedAt,
      customerNote: customerNote ?? this.customerNote,
      createdAt: createdAt,
      deliveryType: deliveryType ?? this.deliveryType,
      deliveryAddressText: deliveryAddressText ?? this.deliveryAddressText,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderNumber': orderNumber,
        'customerId': customerId,
        'customerName': customerName,
        'sellerId': sellerId,
        'status': status.code,
        'items': items.map((e) => e.toJson()).toList(),
        'estimatedTotal': estimatedTotal,
        'quotedTotal': quotedTotal,
        'sellerNote': sellerNote,
        'internalSellerNote': internalSellerNote,
        'quotedAt': quotedAt?.toIso8601String(),
        'customerConfirmedAt': customerConfirmedAt?.toIso8601String(),
        'customerNote': customerNote,
        'createdAt': createdAt.toIso8601String(),
        'deliveryType': deliveryType.code,
        'deliveryAddressText': deliveryAddressText,
      };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String? ?? '',
        orderNumber: j['orderNumber'] as String? ?? '',
        customerId: j['customerId'] as String? ?? '',
        customerName: j['customerName'] as String?,
        sellerId: j['sellerId'] as String?,
        status: OrderStatusX.fromCode(j['status'] as String?),
        items: ((j['items'] as List?) ?? [])
            .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        estimatedTotal: (j['estimatedTotal'] as num?)?.toDouble(),
        quotedTotal: (j['quotedTotal'] as num?)?.toDouble(),
        sellerNote: j['sellerNote'] as String?,
        internalSellerNote: j['internalSellerNote'] as String?,
        quotedAt: j['quotedAt'] != null
            ? DateTime.tryParse(j['quotedAt'] as String)?.toLocal()
            : null,
        customerConfirmedAt: j['customerConfirmedAt'] != null
            ? DateTime.tryParse(j['customerConfirmedAt'] as String)?.toLocal()
            : null,
        customerNote: j['customerNote'] as String?,
        createdAt:
            DateTime.tryParse(j['createdAt'] as String? ?? '')?.toLocal() ??
                DateTime.now(),
        deliveryType: DeliveryTypeX.fromCode(j['deliveryType'] as String?),
        deliveryAddressText: j['deliveryAddressText'] as String?,
      );
}

OrderItem orderItemFromProduct(Product product, {int quantity = 1}) {
  return OrderItem(
    id: 'tmp_${product.id}_${DateTime.now().millisecondsSinceEpoch}',
    productId: product.id,
    productName: product.name,
    quantity: quantity,
  );
}
