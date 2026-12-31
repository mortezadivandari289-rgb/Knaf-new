import 'package:flutter/material.dart';
import 'three_d_icon.dart';

/// Product and category illustrations use the app's glossy 3D icon language;
/// uploaded product photographs are intentionally not rendered in customer cards.
class ProductPhoto extends StatelessWidget {
  final int? index;
  final String? category;
  final String? name;
  final String? subCategory;

  const ProductPhoto({super.key, this.index, this.category, this.name, this.subCategory});

  IconData _iconFor(String value) {
    final text = value.toLowerCase();
    if (text.contains('ابزار') || text.contains('قیچی') || text.contains('مته') || text.contains('میخ')) return Icons.handyman_rounded;
    if (text.contains('پیچ') || text.contains('اتصال')) return Icons.build_circle_rounded;
    if (text.contains('پروفیل') || text.contains('سازه') || text.contains('رانر') || text.contains('استاد')) return Icons.view_in_ar_rounded;
    if (text.contains('دیوارپوش') || text.contains('چوب') || text.contains('دکور')) return Icons.layers_rounded;
    if (text.contains('رنگ') || text.contains('بتونه')) return Icons.format_paint_rounded;
    if (text.contains('سقف') || text.contains('کناف') || text.contains('پنل') || text.contains('گچ')) return Icons.dashboard_rounded;
    return Icons.inventory_2_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final value = '${category ?? ''} ${subCategory ?? ''} ${name ?? ''}';
    final icon = _iconFor(value);
    return Center(
      child: ThreeDIcon(
        icon: icon,
        size: 58,
        color: const Color(0xFF168F9B),
        emphasized: true,
      ),
    );
  }
}
