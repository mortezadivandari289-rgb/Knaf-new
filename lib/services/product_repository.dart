import 'package:flutter/foundation.dart';
import '../models/product.dart';
import 'supabase_service.dart';

class ProductRepository {
  ProductRepository._();
  static final ProductRepository instance = ProductRepository._();

  bool get enabled => SupabaseService.instance.isReady;

  Future<List<Product>> fetchAll() async {
    final client = SupabaseService.instance.client;
    if (client == null) return [];
    try {
      final rows = await client.from('products').select();
      return (rows as List).map((row) {
        final m = Map<String, dynamic>.from(row as Map);
        return Product(
          id: m['id'] as String,
          name: m['name'] as String? ?? '',
          code: m['code'] as String? ?? '',
          category: m['category'] as String? ?? 'سایر',
          subCategory: m['subcategory'] as String? ?? 'عمومی',
          unit: m['unit'] as String? ?? 'عدد',
          isAvailable: m['is_active'] as bool? ?? true,
          imageUrl: m['image_url'] as String? ?? '',
          price: (m['price'] as num?)?.toDouble() ?? 0,
        );
      }).toList();
    } catch (e, st) {
      debugPrint('ProductRepository.fetchAll: $e\n$st');
      return [];
    }
  }

  Future<void> upsert(Product p) async {
    final client = SupabaseService.instance.client;
    if (client == null) return;
    try {
      await client.from('products').upsert({
        'id': p.id,
        'code': p.code,
        'name': p.name,
        'category': p.category,
        'subcategory': p.subCategory,
        'unit': p.unit,
        'price': p.price,
        'is_active': p.isAvailable,
        'image_url': p.imageUrl,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e, st) {
      debugPrint('ProductRepository.upsert: $e\n$st');
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    final client = SupabaseService.instance.client;
    if (client == null) return;
    try {
      await client.from('products').delete().eq('id', id);
    } catch (e, st) {
      debugPrint('ProductRepository.delete: $e\\n$st');
      rethrow;
    }
  }
}
