import 'package:flutter/foundation.dart';
import 'product.dart';

@immutable
class CartLine {
  final Product product;
  final int quantity;
  final DateTime? customerRequestedAt;
  const CartLine({required this.product, this.quantity = 1, this.customerRequestedAt});
  CartLine copyWith({int? quantity, DateTime? customerRequestedAt, bool clearRequestedAt = false}) =>
    CartLine(product: product, quantity: quantity ?? this.quantity,
      customerRequestedAt: clearRequestedAt ? null : (customerRequestedAt ?? this.customerRequestedAt));
}
