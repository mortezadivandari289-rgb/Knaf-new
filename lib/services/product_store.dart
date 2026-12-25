import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../data/raw_catalog0.dart';
import '../data/raw_catalog10.dart';
import '../data/raw_catalog11.dart';
import 'product_repository.dart';

class ProductStore extends ChangeNotifier {
  ProductStore._() {
    _load();
    _loadCloud();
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

  Future<void> _loadCloud() async {
    final remote = await ProductRepository.instance.fetchAll();
    if (remote.isEmpty) return;
    final byId = {for (final p in remote) p.id: p};
    _products = [
      for (final local in _products)
        if (byId.containsKey(local.id))
          local.copyWith(
            name: byId[local.id]!.name,
            code: byId[local.id]!.code,
            category: byId[local.id]!.category,
            subCategory: byId[local.id]!.subCategory,
            unit: byId[local.id]!.unit,
            stock: byId[local.id]!.stock,
            lowStockThreshold: byId[local.id]!.lowStockThreshold,
            isAvailable: byId[local.id]!.isAvailable,
            imageUrl: byId[local.id]!.imageUrl,
            price: byId[local.id]!.price,
          )
        else
          local,
      for (final p in remote)
        if (!_products.any((local) => local.id == p.id)) p,
    ];
    notifyListeners();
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

  Future<void> updateProduct(Product updated) async {
    final i = _products.indexWhere((p) => p.id == updated.id);
    if (i < 0) return;
    _products[i] = updated;
    notifyListeners();
    await ProductRepository.instance.upsert(updated);
  }

  Future<void> addProduct(Product product) async {
    _products.add(product);
    notifyListeners();
    await ProductRepository.instance.upsert(product);
  }

  void removeProduct(String id) {
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
  }
}
