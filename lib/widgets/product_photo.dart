import 'package:flutter/material.dart';
import 'iransaghf_3d_icons.dart';

/// Product and category illustrations use the app's glossy 3D icon language;
/// uploaded product photographs are intentionally not rendered in customer cards.
class ProductPhoto extends StatelessWidget {
  final int? index;
  final String? category;
  final String? name;
  final String? subCategory;

  const ProductPhoto({super.key, this.index, this.category, this.name, this.subCategory});

  IranSaghfIconKind _kindFor(String value) {
    final text = value.toLowerCase();
    if (text.contains('ابزار') || text.contains('قیچی') || text.contains('مته') || text.contains('میخ') || text.contains('پیچ') || text.contains('اتصال')) return IranSaghfIconKind.tools;
    if (text.contains('پروفیل') || text.contains('سازه') || text.contains('رانر') || text.contains('استاد') || text.contains('سپری')) return IranSaghfIconKind.profiles;
    if (text.contains('دیوارپوش') || text.contains('چوب') || text.contains('دکور') || text.contains('ام دی اف') || text.contains('لمینت')) return IranSaghfIconKind.wood;
    if (text.contains('رنگ') || text.contains('بتونه') || text.contains('غلطک')) return IranSaghfIconKind.paint;
    if (text.contains('سقف') || text.contains('کناف') || text.contains('پنل') || text.contains('گچ') || text.contains('صفحه')) return IranSaghfIconKind.boards;
    return IranSaghfIconKind.tools;
  }

  @override
  Widget build(BuildContext context) {
    final value = '${category ?? ''} ${subCategory ?? ''} ${name ?? ''}';
    final kind = _kindFor(value);
    return Center(child: IranSaghf3DIcon(kind: kind, size: 76));
  }
}
