import 'product.dart';
import 'address.dart';

enum OrderItemStatus { pending, preparing, ready, completed }

enum CustomerItemDecision { pending, accepted, needsRevision }

extension CustomerItemDecisionX on CustomerItemDecision {
  String get label => switch (this) {
    CustomerItemDecision.pending => 'هنوز بررسی نشده',
    CustomerItemDecision.accepted => 'مورد تأیید مشتری',
    CustomerItemDecision.needsRevision => 'نیازمند اصلاح فروشنده',
  };
}

extension OrderItemStatusWorkflowX on OrderItemStatus {
  String get label {
    switch (this) {
      case OrderItemStatus.pending:
        return 'در انتظار آماده‌سازی';
      case OrderItemStatus.preparing:
        return 'در حال آماده‌سازی';
      case OrderItemStatus.ready:
        return 'آماده شده';
      case OrderItemStatus.completed:
        return 'تحویل شده';
    }
  }

  bool canAdvanceTo(OrderItemStatus next) {
    switch (this) {
      case OrderItemStatus.pending:
        return next == OrderItemStatus.preparing;
      case OrderItemStatus.preparing:
        return next == OrderItemStatus.ready;
      case OrderItemStatus.ready:
        return next == OrderItemStatus.completed;
      case OrderItemStatus.completed:
        return false;
    }
  }
}

/// وضعیت تأمین قلم از نظر فروشنده هنگام قیمت‌گذاری
enum ItemSupplyMode {
  available,
  delayed,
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
  /// Only the seller's next sequential fulfillment step is allowed.
  bool canAdvanceTo(OrderStatus next) {
    switch (this) {
      case OrderStatus.confirmed:
        return next == OrderStatus.preparing;
      case OrderStatus.preparing:
        return next == OrderStatus.ready;
      case OrderStatus.ready:
        return next == OrderStatus.delivered;
      case OrderStatus.pendingPrice:
      case OrderStatus.priced:
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
        return false;
    }
  }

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
        return 'تحویل شده';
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
        return 'تحویل شده';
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
  final DateTime? readyAt;
  final DateTime? customerRequestedAt;
  final OrderItemStatus status;
  final CustomerItemDecision customerDecision;
  final String? customerItemNote;
  final ItemSupplyMode supplyMode;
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
    this.customerDecision = CustomerItemDecision.pending,
    this.customerItemNote,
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
    CustomerItemDecision? customerDecision,
    String? customerItemNote,
    bool clearCustomerItemNote = false,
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
      customerDecision: customerDecision ?? this.customerDecision,
      customerItemNote: clearCustomerItemNote ? null : (customerItemNote ?? this.customerItemNote),
      supplyMode: supplyMode ?? this.supplyMode,
      supplyNote: clearSupplyNote ? null : (supplyNote ?? this.supplyNote),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'productName': productName,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'readyAt': readyAt?.toIso8601String(),
        'customerRequestedAt': customerRequestedAt?.toIso8601String(),
        'status': status.name,
        'customerDecision': customerDecision.name,
        'customerItemNote': customerItemNote,
        'supplyMode': supplyMode.name,
        'supplyNote': supplyNote,
      };

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] as String,
      productId: json['productId'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble(),
      readyAt: json['readyAt'] != null ? DateTime.tryParse(json['readyAt'] as String) : null,
      customerRequestedAt: json['customerRequestedAt'] != null
          ? DateTime.tryParse(json['customerRequestedAt'] as String)
          : null,
      status: OrderItemStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => OrderItemStatus.pending,
      ),
      customerDecision: CustomerItemDecision.values.firstWhere(
        (e) => e.name == json['customerDecision'],
        orElse: () => CustomerItemDecision.pending,
      ),
      customerItemNote: json['customerItemNote'] as String?,
      supplyMode: ItemSupplyMode.values.firstWhere(
        (e) => e.name == json['supplyMode'],
        orElse: () => ItemSupplyMode.available,
      ),
      supplyNote: json['supplyNote'] as String?,
    );
  }
}

class Order {
  final String id;
  final String orderNumber;
  final String customerId;
  final String? customerName;
  final String? customerPhone;
  final String? customerCompany;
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
  final DeliveryType deliveryType;
  final String? deliveryAddressText;
  final String? deliveryAddressTitle;

  const Order({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    this.customerName,
    this.customerPhone,
    this.customerCompany,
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
    this.deliveryType = DeliveryType.delivery,
    this.deliveryAddressText,
    this.deliveryAddressTitle,
  });

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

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
    bool clearSellerNote = false,
    DateTime? quotedAt,
    DateTime? customerConfirmedAt,
    String? customerNote,
    String? sellerId,
    DeliveryType? deliveryType,
    String? deliveryAddressText,
    String? deliveryAddressTitle,
  }) {
    return Order(
      id: id,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerCompany: customerCompany,
      sellerId: sellerId ?? this.sellerId,
      status: status ?? this.status,
      items: items ?? this.items,
      estimatedTotal: clearEstimatedTotal ? null : estimatedTotal ?? this.estimatedTotal,
      quotedTotal: quotedTotal ?? this.quotedTotal,
      sellerNote: clearSellerNote ? null : sellerNote ?? this.sellerNote,
      quotedAt: quotedAt ?? this.quotedAt,
      customerConfirmedAt: customerConfirmedAt ?? this.customerConfirmedAt,
      customerNote: customerNote ?? this.customerNote,
      createdAt: createdAt,
      deliveryType: deliveryType ?? this.deliveryType,
      deliveryAddressText: deliveryAddressText ?? this.deliveryAddressText,
      deliveryAddressTitle: deliveryAddressTitle ?? this.deliveryAddressTitle,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderNumber': orderNumber,
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerCompany': customerCompany,
        'sellerId': sellerId,
        'status': status.name,
        'items': items.map((e) => e.toJson()).toList(),
        'estimatedTotal': estimatedTotal,
        'quotedTotal': quotedTotal,
        'sellerNote': sellerNote,
        'quotedAt': quotedAt?.toIso8601String(),
        'customerConfirmedAt': customerConfirmedAt?.toIso8601String(),
        'customerNote': customerNote,
        'createdAt': createdAt.toIso8601String(),
        'deliveryType': deliveryType.code,
        'deliveryAddressText': deliveryAddressText,
        'deliveryAddressTitle': deliveryAddressTitle,
      };

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      customerCompany: json['customerCompany'] as String?,
      sellerId: json['sellerId'] as String?,
      status: OrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => OrderStatus.pendingPrice,
      ),
      items: (json['items'] as List? ?? [])
          .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      estimatedTotal: (json['estimatedTotal'] as num?)?.toDouble(),
      quotedTotal: (json['quotedTotal'] as num?)?.toDouble(),
      sellerNote: json['sellerNote'] as String?,
      quotedAt: json['quotedAt'] != null ? DateTime.tryParse(json['quotedAt'] as String) : null,
      customerConfirmedAt: json['customerConfirmedAt'] != null
          ? DateTime.tryParse(json['customerConfirmedAt'] as String)
          : null,
      customerNote: json['customerNote'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      deliveryType: deliveryTypeFromCode(json['deliveryType'] as String?),
      deliveryAddressText: json['deliveryAddressText'] as String?,
      deliveryAddressTitle: json['deliveryAddressTitle'] as String?,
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
