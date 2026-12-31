import '../models/product.dart';

/// Local-only repository. Cloud synchronization is intentionally disabled.
class ProductRepository {
  ProductRepository._();
  static final ProductRepository instance = ProductRepository._();

  bool get enabled => false;

  Future<List<Product>> fetchAll() async => const [];

  Future<void> upsert(Product product) async {}

  Future<void> delete(String id) async {}
}
