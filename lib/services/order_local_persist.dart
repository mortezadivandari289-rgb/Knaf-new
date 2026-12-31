import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order.dart';

/// ذخیره و بارگذاری محلی سفارش‌ها (بدون سرور)
class OrderLocalPersist {
  OrderLocalPersist._();
  static const _key = 'knaf_orders_local_v1';

  static Future<List<Order>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Order.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e, st) {
      debugPrint('OrderLocalPersist.load: $e\n$st');
      return const [];
    }
  }

  static Future<void> save(List<Order> orders) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode(orders.map((o) => o.toJson()).toList()),
      );
    } catch (e, st) {
      debugPrint('OrderLocalPersist.save: $e\n$st');
    }
  }
}
