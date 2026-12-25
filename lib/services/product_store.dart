import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../data/raw_catalog0.dart';
import '../data/raw_catalog10.dart';
import '../data/raw_catalog11.dart';
import 'product_repository.dart';

class ProductStore extends ChangeNotifier {
  ProductStore._() {
    _initialize();
  }
  static final ProductStore instance = ProductStore._();

  List<Product> _products = [];

  static const String _storageKey = 'knaf_products_v1';

  Future<void> _initialize() async {
    _load();
    await _loadLocal();
    await _loadCloud();
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final rows = jsonDecode(raw) as List<dynamic>;
      final saved = rows.map((row) {
        final m = Map<String, dynamic>.from(row as Map);
        final id = m['id'] as String;
        final matches = _products.where((p) => p.id == id);
        final Product? base = matches.isEmpty ? null : matches.first;
        return Product(
          id: id,
          name: m['name'] as String? ?? base?.name ?? '',
          description: m['description'] as String? ?? base?.description ?? '',
          price: (m['price'] as num?)?.toDouble() ?? base?.price ?? 0,
          imageUrl: m['imageUrl'] as String? ?? base?.imageUrl ?? '',
          category: m['category'] as String? ?? base?.category ?? 'سایر',
          subCategory: m['subCategory'] as String? ?? base?.subCategory ?? 'عمومی',
          code: m['code'] as String? ?? base?.code ?? '',
          stock: (m['stock'] as num?)?.toInt() ?? 0,
          lowStockThreshold: (m['lowStockThreshold'] as num?)?.toInt() ?? 5,
          isAvailable: m['isAvailable'] as bool? ?? true,
          unit: m['unit'] as String? ?? base?.unit ?? 'عدد',
        );
      }).toList();
      final byId = {for (final p in saved) p.id: p};
      _products = [
        for (final p in _products) byId[p.id] ?? p,
        for (final p in saved)
          if (!_products.any((local) => local.id == p.id)) p,
      ];
      notifyListeners();
    } catch (e) {
      debugPrint('ProductStore local load error: $e');
    }
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final rows = _products.map((p) => {
      'id': p.id,
      'name': p.name,
      'description': p.description,
      'price': p.price,
      'imageUrl': p.imageUrl,
      'category': p.category,
      'subCategory': p.subCategory,
      'code': p.code,
      'stock': p.stock,
      'lowStockThreshold': p.lowStockThreshold,
      'isAvailable': p.isAvailable,
      'unit': p.unit,
    }).toList();
    await prefs.setString(_storageKey, jsonEncode(rows));
  }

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
    await _saveLocal();
    notifyListeners();
  }

  List<Product> get products => List.unmodifiable(_products);
  bool get isCloudEnabled => ProductRepository.instance.enabled;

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
    await _saveLocal();
    await ProductRepository.instance.upsert(updated);
  }

  Future<void> addProduct(Product product) async {
    _products.add(product);
    notifyListeners();
    await _saveLocal();
    await ProductRepository.instance.upsert(product);
  }

  void removeProduct(String id) {
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
  }
}
