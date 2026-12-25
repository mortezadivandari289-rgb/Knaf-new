import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../screens/order_detail_screen.dart';
import '../screens/home_screen.dart';
import '../screens/seller/seller_home_screen.dart';
import '../services/session.dart';

/// کلید ناوبری سراسری برای باز کردن صفحه از نوتیفیکیشن
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// اگر کاربر لاگین نباشد، بعد از ورود به این سفارش می‌رود
String? pendingOrderId;

void handleNotificationTap(String? orderId) {
  if (orderId == null || orderId.isEmpty) return;

  final nav = appNavigatorKey.currentState;
  if (nav == null) {
    pendingOrderId = orderId;
    return;
  }

  if (!Session.instance.isLoggedIn) {
    pendingOrderId = orderId;
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    return;
  }

  _openOrder(orderId);
}

void consumePendingOrderAfterLogin() {
  final id = pendingOrderId;
  if (id == null) return;
  pendingOrderId = null;
  // کمی تأخیر تا صفحه اصلی ساخته شود
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _openOrder(id);
  });
}

void _openOrder(String orderId) {
  final nav = appNavigatorKey.currentState;
  if (nav == null) {
    pendingOrderId = orderId;
    return;
  }
  nav.push(
    MaterialPageRoute(
      builder: (_) => OrderDetailScreen(orderId: orderId),
    ),
  );
}

/// ورود موفق: رفتن به پنل مناسب + مصرف pending
void goHomeAfterLogin({required bool asSeller}) {
  Session.instance.setLoggedIn(asSeller: asSeller);
  final nav = appNavigatorKey.currentState;
  if (nav == null) return;
  nav.pushAndRemoveUntil(
    MaterialPageRoute(
      builder: (_) => asSeller ? const SellerHomeScreen() : const HomeScreen(),
    ),
    (_) => false,
  );
  consumePendingOrderAfterLogin();
}
