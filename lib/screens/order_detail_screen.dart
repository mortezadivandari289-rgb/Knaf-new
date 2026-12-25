import 'package:flutter/material.dart';
import '../models/order.dart';
import '../services/order_store.dart';
import '../theme/app_theme.dart';
import '../utils/jalali_format.dart';

class OrderDetailScreen extends StatelessWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  String _formatPrice(double? price) {
    if (price == null) return '—';
    final str = price.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(',');
      buffer.write(str[i]);
    }
    return '${buffer.toString()} تومان';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final order = OrderStore.instance.getById(orderId);
        if (order == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('سفارش')),
            body: const Center(child: Text('سفارش پیدا نشد یا منقضی شده است')),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text(order.orderNumber)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  title: Text(order.status.label),
                  subtitle: Text('ثبت: ${formatJalaliDateTime(order.createdAt)}'),
                ),
              ),
              const SizedBox(height: 8),
              ...order.items.map((item) {
                return Card(
                  child: ListTile(
                    title: Text(item.productName),
                    subtitle: Text(
                      'تعداد: ${item.quantity}'
                      '${item.unitPrice != null ? '\nقیمت واحد: ${_formatPrice(item.unitPrice)}' : ''}'
                      '${item.lineTotal != null ? '\nجمع قلم: ${_formatPrice(item.lineTotal)}' : ''}'
                      '${item.readyAt != null ? '\nآماده‌سازی: ${formatJalaliDateTime(item.readyAt!)}' : ''}',
                    ),
                    isThreeLine: true,
                  ),
                );
              }),
              if (order.quotedTotal != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'جمع کل: ${_formatPrice(order.quotedTotal)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              if (order.sellerNote != null && order.sellerNote!.isNotEmpty)
                Text('یادداشت فروشنده: ${order.sellerNote}'),
              if (order.status == OrderStatus.priced) ...[
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    OrderStore.instance.customerConfirm(orderId: order.id);
                  },
                  child: const Text('تأیید نهایی سفارش'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
