import 'package:flutter/material.dart';
import 'seller_pricing_screen.dart';

/// مسیر قدیمی «ویرایش سفارش» به صفحهٔ قیمت‌گذاری هدایت می‌شود.
class SellerEditOrderScreen extends StatelessWidget {
  final String orderId;
  const SellerEditOrderScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SellerPricingScreen(orderId: orderId),
        ),
      );
    });
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
