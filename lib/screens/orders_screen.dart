import 'package:flutter/material.dart';
import '../models/order.dart';
import '../services/order_store.dart';
import '../theme/app_theme.dart';
import '../utils/jalali_format.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatelessWidget {
  final String customerId;

  const OrdersScreen({super.key, this.customerId = 'customer_demo'});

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

  Color _statusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pendingPrice:
        return AppColors.warning;
      case OrderStatus.priced:
        return AppColors.info;
      case OrderStatus.confirmed:
      case OrderStatus.preparing:
        return AppColors.primaryDark;
      case OrderStatus.ready:
      case OrderStatus.delivered:
        return AppColors.success;
      case OrderStatus.cancelled:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('سفارش‌های من')),
      body: AnimatedBuilder(
        animation: OrderStore.instance,
        builder: (context, _) {
          final orders = OrderStore.instance
              .ordersForCustomer(customerId)
              .where((order) =>
                  order.status == OrderStatus.confirmed ||
                  order.status == OrderStatus.preparing ||
                  order.status == OrderStatus.ready ||
                  order.status == OrderStatus.delivered)
              .toList();
          if (orders.isEmpty) {
            return const Center(child: Text('هنوز سفارشی ندارید'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              return Card(
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(orderId: order.id),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(order.orderNumber,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _statusColor(order.status).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                order.status.label,
                                style: TextStyle(
                                  color: _statusColor(order.status),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (order.status == OrderStatus.priced) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00838F).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'پاسخ فروشنده آماده است — نیاز به تأیید شما',
                              style: TextStyle(color: Color(0xFF00838F), fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        ...order.items.map((item) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${item.productName} × ${item.quantity}'
                              '${item.unitPrice != null ? ' · ${_formatPrice(item.lineTotal)}' : ''}'
                              '${item.readyAt != null ? '\n  آماده‌سازی: ${formatJalaliDateTime(item.readyAt!)}' : ''}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        }),
                        if (order.customerNote != null && order.customerNote!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'یادداشت شما: ${order.customerNote}',
                            style: TextStyle(fontSize: 12, color: AppColors.grey),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          'جمع: ${_formatPrice(order.quotedTotal ?? order.estimatedTotal)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        if (order.status == OrderStatus.priced) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => OrderDetailScreen(orderId: order.id),
                                  ),
                                );
                              },
                              child: const Text('مشاهده و تأیید نهایی'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
