import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../data/raw_catalog_0.dart';
import '../data/raw_catalog_1.dart';
import '../data/raw_catalog_2.dart';
import '../data/raw_catalog_3.dart';
import 'product_repository.dart';

class ProductStore extends ChangeNotifier {
  ProductStore._() {
    _initialize();
  }
  static final ProductStore instance = ProductStore._();

  List<Product> _products = [];
  final List<String> _extraCategories = [];
  final Map<String, List<String>> _extraSubCategories = {};

  static const String _storageKey = 'knaf_products_v2';
  static const String _categoriesKey = 'knaf_product_categories_v2';
  static const String _subCategoriesKey = 'knaf_product_subcategories_v2';

  Future<void> _initialize() async {
    _load();
    await _loadLocal();
    await _loadCloud();
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _extraCategories
        ..clear()
        ..addAll(prefs.getStringList(_categoriesKey) ?? const <String>[]);
      _extraSubCategories
        ..clear()
        ..addAll({
          for (final entry in (jsonDecode(prefs.getString(_subCategoriesKey) ?? '{}') as Map).entries)
            entry.key.toString(): List<String>.from(entry.value as List),
        });
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        notifyListeners();
        return;
      }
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
          isAvailable: m['isAvailable'] as bool? ?? true,
          unit: m['unit'] as String? ?? base?.unit ?? 'عدد',
        );
      }).toList();
      final byId = {for (final p in saved) p.id: p};
      _products = [for (final p in _products) byId[p.id] ?? p];
      notifyListeners();
    } catch (e) {
      debugPrint('ProductStore local load error: $e');
    }
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final rows = _products
        .map((p) => {
              'id': p.id,
              'name': p.name,
              'description': p.description,
              'price': p.price,
              'imageUrl': p.imageUrl,
              'category': p.category,
              'subCategory': p.subCategory,
              'code': p.code,
              'isAvailable': p.isAvailable,
              'unit': p.unit,
            })
        .toList();
    await prefs.setString(_storageKey, jsonEncode(rows));
    await prefs.setStringList(_categoriesKey, _extraCategories);
    await prefs.setString(_subCategoriesKey, jsonEncode(_extraSubCategories));
  }

  void _load() {
    final rows = <List<String>>[
      ...rawCatalog0(),
      ...rawCatalog1(),
      ...rawCatalog2(),
      ...rawCatalog3(),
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
    final set = <String>{..._extraCategories, for (final p in _products) p.category};
    final list = set.toList()..sort();
    return list;
  }

  List<String> subCategoriesOf(String main) {
    final set = <String>{
      ...?_extraSubCategories[main],
      for (final p in _products)
        if (p.category == main) p.subCategory,
    };
    final list = set.toList()..sort();
    return list;
  }

  List<Product> filtered({String? main, String? sub, String query = ''}) {
    final q = query.trim().toLowerCase();
    return _products.where((p) {
      if (main != null && p.category != main) return false;
      if (sub != null && p.subCategory != sub) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.code.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.subCategory.toLowerCase().contains(q);
    }).toList();
  }

  Product? getById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> upsertProduct(Product product) async {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      _products[index] = product;
    } else {
      _products.add(product);
    }
    await _saveLocal();
    notifyListeners();
    if (ProductRepository.instance.enabled) {
      await ProductRepository.instance.upsert(product);
    }
  }

  Future<void> deleteProduct(String id) async {
    _products.removeWhere((p) => p.id == id);
    await _saveLocal();
    notifyListeners();
  }

  Future<void> addCategory(String name) async {
    final n = name.trim();
    if (n.isEmpty) return;
    if (!_extraCategories.contains(n) && !_products.any((p) => p.category == n)) {
      _extraCategories.add(n);
      await _saveLocal();
      notifyListeners();
    }
  }

  Future<void> addSubCategory(String main, String sub) async {
    final m = main.trim();
    final s = sub.trim();
    if (m.isEmpty || s.isEmpty) return;
    final list = _extraSubCategories.putIfAbsent(m, () => <String>[]);
    if (!list.contains(s)) {
      list.add(s);
      await _saveLocal();
      notifyListeners();
    }
  }
}
