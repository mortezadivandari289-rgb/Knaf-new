import 'package:flutter/material.dart';

/// Displays one relevant tile from the supplied product-photo atlas.
/// Crop coordinates are explicit so neighboring tiles never leak into a photo.
class ProductPhoto extends StatelessWidget {
  final int? index;
  final String? category;
  final String? name;
  final String? subCategory;

  const ProductPhoto({
    super.key,
    this.index,
    this.category,
    this.name,
    this.subCategory,
  });

  static int? resolveIndex({
    String? category,
    String? name,
    String? subCategory,
  }) {
    final text = '${category ?? ''} ${subCategory ?? ''} ${name ?? ''}'.toLowerCase();
    if (text.contains('آسمان') || text.contains('مجازی') || text.contains('virtual')) return 6;
    if (text.contains('دیوارپوش') || text.contains('wall') || text.contains('ماربل')) return 7;
    if (text.contains('بتونه') || text.contains('ماستیک') || text.contains('درزگیر') || text.contains('joint')) return 2;
    if (text.contains('پیچ') || text.contains('screw')) return 3;
    if (text.contains('تایل') || text.contains('tile')) return 4;
    if (text.contains('پروفیل') || text.contains('رانر') || text.contains('استاد') || text.contains('سازه') || text.contains('metal')) return 0;
    if (text.contains('پنل') || text.contains('گچ برگ') || text.contains('کناف') || text.contains('board')) return 1;
    if (text.contains('ابزار') || text.contains('قیچی') || text.contains('مته') || text.contains('tools') || text.contains('میخ') || text.contains('nail')) return 5;
    return switch (category) {
      'سقف' => 1,
      'ابزارآلات' => 5,
      'پیچ' => 3,
      'میخ' => 5,
      'دیوارپوش' => 7,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tile = index ?? resolveIndex(
      category: category,
      name: name,
      subCategory: subCategory,
    );
    if (tile == null || tile < 0 || tile > 7) {
      return Container(
        color: const Color(0xFFEAF2F5),
        alignment: Alignment.center,
        child: const Icon(Icons.inventory_2_outlined, size: 38, color: Color(0xFF087F8C)),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final side = width.isFinite && height.isFinite
            ? (width < height ? width : height)
            : (width.isFinite ? width : height);
        if (!side.isFinite || side <= 0) return const SizedBox.shrink();

        final column = tile % 4;
        final row = tile ~/ 4;
        return SizedBox(
          width: side,
          height: side,
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: -column * side,
                  top: -row * side,
                  width: side * 4,
                  height: side * 2,
                  child: Image.asset(
                    'assets/product_catalog_atlas.webp',
                    width: side * 4,
                    height: side * 2,
                    fit: BoxFit.fill,
                    errorBuilder: (_, __, ___) => const ColoredBox(
                      color: Color(0xFFEAF2F5),
                      child: Icon(Icons.broken_image_outlined, color: Color(0xFF087F8C)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
