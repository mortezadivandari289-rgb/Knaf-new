import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../data/catalog_products.dart';

class ProductStore extends ChangeNotifier {
  ProductStore._() {
    _products = List<Product>.from(catalogProducts);
  }
  static final ProductStore instance = ProductStore._();

  late List<Product> _products;

  List<Product> get products => List.unmodifiable(_products);

  List<String> get mainCategories {
    final set = <String>{};
    for (final p in _products) {
      set.add(p.category);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> subCategoriesOf(String main) {
    final set = <String>{};
    for (final p in _products) {
      if (p.category == main) set.add(p.subCategory);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<Product> filtered({String? main, String? sub, String query = ''}) {
    final q = query.trim();
    return _products.where((p) {
      if (main != null && main.isNotEmpty && p.category != main) return false;
      if (sub != null && sub.isNotEmpty && p.subCategory != sub) return false;
      if (q.isEmpty) return true;
      return p.name.contains(q) || p.code.contains(q);
    }).toList();
  }

  Product? getById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  void updateProduct(Product updated) {
    final i = _products.indexWhere((p) => p.id == updated.id);
    if (i < 0) return;
    _products[i] = updated;
    notifyListeners();
  }

  void addProduct(Product product) {
    _products.add(product);
    notifyListeners();
  }

  void removeProduct(String id) {
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
  }
}
