import 'package:flutter/material.dart';
import '../models/order.dart';
import '../screens/login_screen.dart';
import '../screens/order_detail_screen.dart';
import '../screens/home_screen.dart';
import '../screens/seller/seller_home_screen.dart';
import '../screens/seller/seller_pricing_screen.dart';
import '../services/session.dart';
import '../utils/phone_format.dart';
import '../services/order_store.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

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

  _openForRole(orderId);
}

void consumePendingOrderAfterLogin() {
  final id = pendingOrderId;
  if (id == null) return;
  pendingOrderId = null;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _openForRole(id);
  });
}

void _openForRole(String orderId) {
  final nav = appNavigatorKey.currentState;
  if (nav == null) {
    pendingOrderId = orderId;
    return;
  }

  final order = OrderStore.instance.getById(orderId);

  if (Session.instance.isSeller) {
    if (order != null && order.status == OrderStatus.pendingPrice) {
      nav.push(MaterialPageRoute(
        builder: (_) => SellerPricingScreen(orderId: orderId),
      ));
    } else {
      nav.push(MaterialPageRoute(
        builder: (_) => OrderDetailScreen(orderId: orderId),
      ));
    }
  } else {
    nav.push(MaterialPageRoute(
      builder: (_) => OrderDetailScreen(orderId: orderId),
    ));
  }
}

void goHomeAfterLogin({
  required bool asSeller,
  String phone = '',
  String displayName = '',
  String companyName = '',
}) {
  // ignore: discarded_futures
  final normalizedPhone = phone.trim().isEmpty ? phone : PhoneFormat.normalize(phone);
  Session.instance.setLoggedIn(
    asSeller: asSeller,
    phone: normalizedPhone,
    displayName: displayName,
    companyName: companyName,
  );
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
