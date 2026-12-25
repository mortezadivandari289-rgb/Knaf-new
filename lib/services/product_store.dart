import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/product.dart';

class ProductStore extends ChangeNotifier {
  ProductStore._();
  static final ProductStore instance = ProductStore._();

  List<Product> _products = [];
  bool loaded = false;

  List<Product> get products => List.unmodifiable(_products);

  Future<void> ensureLoaded() async {
    if (loaded) return;
    final parts = [
      'assets/catalog/part0.csv',
      'assets/catalog/part1.csv',
      'assets/catalog/part2.csv',
      'assets/catalog/part3.csv',
    ];
    final buffer = StringBuffer();
    for (var i = 0; i < parts.length; i++) {
      final raw = await rootBundle.loadString(parts[i]);
      final lines = raw.split('\n');
      for (final line in lines) {
        final t = line.trim();
        if (t.isEmpty) continue;
        if (i > 0 && t.startsWith('id,')) continue; // skip header on later parts if present
        buffer.writeln(t);
      }
    }
    _products = _parseCsv(buffer.toString());
    loaded = true;
    notifyListeners();
  }

  List<Product> _parseCsv(String raw) {
    final out = <Product>[];
    final lines = raw.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty || line.startsWith('id,')) continue;
      final cols = _splitCsv(line);
      if (cols.length < 5) continue;
      out.add(Product(
        id: cols[0],
        name: cols[1],
        code: cols[2],
        category: cols[3].isEmpty ? 'سایر' : cols[3],
        subCategory: cols[4].isEmpty ? 'عمومی' : cols[4],
        price: 0,
        description: '',
        stock: 0,
        isAvailable: true,
      ));
    }
    return out;
  }

  List<String> _splitCsv(String line) {
    // simple CSV (no quoted commas in our data)
    return line.split(',');
  }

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
