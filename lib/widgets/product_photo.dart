import 'package:flutter/material.dart';
import 'product_category_3d_icon.dart';

/// Product and category illustrations use the app's glossy 3D icon language;
/// uploaded product photographs are intentionally not rendered in customer cards.
class ProductPhoto extends StatelessWidget {
  final int? index;
  final String? category;
  final String? name;
  final String? subCategory;

  const ProductPhoto({super.key, this.index, this.category, this.name, this.subCategory});

  ProductCategoryArt _kindFor(String value) {
    final text = value.toLowerCase();
    // Specific fasteners must win over the broad tools category.
    if (text.contains('میخ') || text.contains('پیچ') || text.contains('رولپلاک') || text.contains('واشر') || text.contains('مهره')) return ProductCategoryArt.fasteners;
    if (text.contains('رنگ') || text.contains('بتونه') || text.contains('غلطک') || text.contains('قلم مو')) return ProductCategoryArt.paint;
    if (text.contains('پروفیل') || text.contains('سازه') || text.contains('رانر') || text.contains('استاد') || text.contains('سپری') || text.contains('نبشی')) return ProductCategoryArt.profiles;
    if (text.contains('دیوارپوش') || text.contains('چوب') || text.contains('دکور') || text.contains('ام دی اف') || text.contains('لمینت') || text.contains('پارکت')) return ProductCategoryArt.wood;
    if (text.contains('سقف') || text.contains('کناف') || text.contains('پنل') || text.contains('گچ') || text.contains('صفحه') || text.contains('کناف')) return ProductCategoryArt.boards;
    return ProductCategoryArt.tools;
  }

  @override
  Widget build(BuildContext context) {
    final value = '${category ?? ''} ${subCategory ?? ''} ${name ?? ''}';
    final kind = _kindFor(value);
    return Center(child: ProductCategory3DIcon(art: kind, size: 92));
  }
}
