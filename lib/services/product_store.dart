import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../data/raw_catalog0.dart';
import '../data/raw_catalog10.dart';
import '../data/raw_catalog11.dart';

class ProductStore extends ChangeNotifier {
  ProductStore._() {
    _load();
  }
  static final ProductStore instance = ProductStore._();

  List<Product> _products = [];

  void _load() {
    final rows = <List<String>>[
      ...rawCatalog0(),
      ...rawCatalog10(),
      ...rawCatalog11(),
    ];
    _products = [
      for (final r in rows)
        Product(
          id: r[0],
          name: r[1],
          code: r[2],
          category: r[3].isEmpty ? 'سایر' : r[3],
          subCategory: r[4].isEmpty ? 'عمومی' : r[4],
          price: 0,
          description: '',
          stock: 0,
          isAvailable: true,
        ),
    ];
  }

  List<Product> get products => List.unmodifiable(_products);

  List<String> get mainCategories {
    final set = <String>{for (final p in _products) p.category};
    final list = set.toList()..sort();
    return list;
  }

  List<String> subCategoriesOf(String main) {
    final set = <String>{
      for (final p in _products)
        if (p.category == main) p.subCategory,
    };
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
