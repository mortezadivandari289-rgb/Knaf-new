import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../data/raw_catalog0.dart';
import '../data/raw_catalog10.dart';
import '../data/raw_catalog11.dart';
import 'local_storage.dart';

class ProductStore extends ChangeNotifier {
  ProductStore._();
  static final ProductStore instance = ProductStore._();

  static const _overridesKey = 'product_overrides_v1';

  List<Product> _products = [];

  Future<void> load() async {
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

    final raw = LocalStorage.instance.getJson(_overridesKey);
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (var i = 0; i < _products.length; i++) {
        final o = map[_products[i].id];
        if (o is Map) {
          final m = Map<String, dynamic>.from(o);
          _products[i] = _products[i].copyWith(
            name: m['name'] as String?,
            code: m['code'] as String?,
            category: m['category'] as String?,
            subCategory: m['subCategory'] as String?,
            unit: m['unit'] as String?,
            description: m['description'] as String?,
            price: (m['price'] as num?)?.toDouble(),
            stock: (m['stock'] as num?)?.toInt(),
            isAvailable: m['isAvailable'] as bool?,
          );
        }
      }
    }
    notifyListeners();
  }

  Future<void> _persistOverrides() async {
    final map = <String, dynamic>{};
    for (final p in _products) {
      map[p.id] = {
        'name': p.name,
        'code': p.code,
        'category': p.category,
        'subCategory': p.subCategory,
        'unit': p.unit,
        'description': p.description,
        'price': p.price,
        'stock': p.stock,
        'isAvailable': p.isAvailable,
      };
    }
    await LocalStorage.instance.setJson(_overridesKey, map);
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
    await _persistOverrides();
  }

  Future<void> addProduct(Product product) async {
    _products.add(product);
    notifyListeners();
    await _persistOverrides();
  }

  Future<void> removeProduct(String id) async {
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
    await _persistOverrides();
  }
}
