import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import 'local_storage.dart';
import 'product_store.dart';

class CartStore extends ChangeNotifier {
  CartStore._();
  static final CartStore instance = CartStore._();

  static const _key = 'cart_items_v1';

  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);

  int get totalQuantity => _items.fold(0, (s, e) => s + e.quantity);

  Future<void> load() async {
    final raw = LocalStorage.instance.getJson(_key);
    if (raw is! List) return;
    _items.clear();
    for (final e in raw) {
      final m = Map<String, dynamic>.from(e as Map);
      final id = m['productId'] as String? ?? '';
      final qty = (m['quantity'] as num?)?.toInt() ?? 1;
      final p = ProductStore.instance.getById(id);
      if (p != null && qty > 0) {
        _items.add(CartItem(product: p, quantity: qty));
      }
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    await LocalStorage.instance.setJson(
      _key,
      _items.map((e) => e.toJson()).toList(),
    );
  }

  void add(Product product, {int quantity = 1}) {
    final i = _items.indexWhere((e) => e.product.id == product.id);
    if (i >= 0) {
      _items[i] = _items[i].copyWith(quantity: _items[i].quantity + quantity);
    } else {
      _items.add(CartItem(product: product, quantity: quantity));
    }
    notifyListeners();
    _persist();
  }

  void setQuantity(String productId, int quantity) {
    final i = _items.indexWhere((e) => e.product.id == productId);
    if (i < 0) return;
    if (quantity <= 0) {
      _items.removeAt(i);
    } else {
      _items[i] = _items[i].copyWith(quantity: quantity);
    }
    notifyListeners();
    _persist();
  }

  void remove(String productId) {
    _items.removeWhere((e) => e.product.id == productId);
    notifyListeners();
    _persist();
  }

  void clear() {
    _items.clear();
    notifyListeners();
    _persist();
  }
}
