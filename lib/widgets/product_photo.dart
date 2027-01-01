import 'package:flutter/material.dart';
import 'product_category_3d_icon.dart';

/// Uses the supplied, original PNG illustrations wherever an exact category
/// match exists. Categories without a matching PNG retain their approved art.
class ProductPhoto extends StatelessWidget {
  final int? index;
  final String? category;
  final String? name;
  final String? subCategory;
  final double size;

  const ProductPhoto({
    super.key,
    this.index,
    this.category,
    this.name,
    this.subCategory,
    this.size = 92,
  });

  ProductCategoryArt _kindFor(String value) {
    final text = value.toLowerCase();
    if (text.contains('میخ') || text.contains('پیچ') || text.contains('رولپلاک') || text.contains('واشر') || text.contains('مهره')) return ProductCategoryArt.fasteners;
    if (text.contains('رنگ') || text.contains('بتونه') || text.contains('غلطک') || text.contains('قلم مو')) return ProductCategoryArt.paint;
    if (text.contains('پروفیل') || text.contains('سازه') || text.contains('رانر') || text.contains('استاد') || text.contains('سپری') || text.contains('نبشی')) return ProductCategoryArt.profiles;
    if (text.contains('دیوارپوش') || text.contains('چوب') || text.contains('دکور') || text.contains('ام دی اف') || text.contains('لمینت') || text.contains('پارکت')) return ProductCategoryArt.wood;
    if (text.contains('سقف') || text.contains('کناف') || text.contains('پنل') || text.contains('گچ') || text.contains('صفحه')) return ProductCategoryArt.boards;
    return ProductCategoryArt.tools;
  }

  String? _assetFor(String value) {
    // Use the supplied original images for nails and screws; keep the approved artwork for other fasteners.
    if (value.contains('میخ')) return 'assets/icons/nails.png';
    if (value.contains('پیچ')) return 'assets/icons/screws.png';
    if (value.contains('رولپلاک') || value.contains('واشر') || value.contains('مهره')) return null;
    if (value.contains('رنگ') || value.contains('بتونه') || value.contains('غلطک') || value.contains('قلم مو')) return 'assets/icons/paint.png';
    if (value.contains('پروفیل') || value.contains('سازه') || value.contains('رانر') || value.contains('استاد') || value.contains('سپری') || value.contains('نبشی')) return 'assets/icons/metal_profile.png';
    if (value.contains('دیوارپوش') || value.contains('چوب') || value.contains('دکور') || value.contains('ام دی اف') || value.contains('لمینت') || value.contains('پارکت')) return 'assets/icons/wall_panel.png';
    if (value.contains('سقف') || value.contains('کناف') || value.contains('پنل') || value.contains('گچ') || value.contains('صفحه')) return 'assets/icons/ceiling.png';
    if (value.contains('ابزار') || value.contains('دریل') || value.contains('مته') || value.contains('قیچی') || value.contains('انبر')) return 'assets/icons/tools.png';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final value = '${category ?? ''} ${subCategory ?? ''} ${name ?? ''}';
    final asset = _assetFor(value);
    if (asset != null) {
      return Center(
        child: Image.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => ProductCategory3DIcon(art: _kindFor(value), size: size),
        ),
      );
    }
    return Center(child: ProductCategory3DIcon(art: _kindFor(value), size: size));
  }
}
