import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../login_screen.dart';

class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  int _tab = 0;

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

  Future<void> _openPricing(Order order) async {
    final priceController = TextEditingController(
      text: order.estimatedTotal?.toStringAsFixed(0) ?? '',
    );
    final hoursController = TextEditingController(text: '24');
    final noteController = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'قیمت‌گذاری ${order.orderNumber}',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                order.items.map((e) => '${e.productName} × ${e.quantity}').join(' | '),
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'قیمت نهایی (تومان)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: hoursController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'زمان آماده‌سازی (ساعت)',
                  prefixIcon: Icon(Icons.schedule),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'یادداشت برای مشتری (اختیاری)',
                  prefixIcon: Icon(Icons.note_outlined),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('تأیید و ارسال به مشتری'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('انصراف'),
              ),
            ],
          ),
        );
      },
    );

    if (ok == true) {
      final price = double.tryParse(priceController.text.replaceAll(',', '')) ?? 0;
      final hours = int.tryParse(hoursController.text) ?? 24;
      if (price <= 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('قیمت معتبر وارد کنید'), backgroundColor: AppColors.error),
          );
        }
        return;
      }
      OrderStore.instance.sellerQuote(
        orderId: order.id,
        quotedTotal: price,
        prepHours: hours,
        sellerNote: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
        sellerId: 'seller_demo',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('پنل فروشنده'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: OrderStore.instance,
        builder: (context, _) {
          final all = OrderStore.instance.ordersForSeller();
          final pending = all.where((o) => o.status == OrderStatus.pendingPrice).toList();
          final waitingCustomer = all.where((o) => o.status == OrderStatus.priced).toList();
          final active = all
              .where((o) =>
                  o.status == OrderStatus.confirmed ||
                  o.status == OrderStatus.preparing ||
                  o.status == OrderStatus.ready)
              .toList();

          final lists = [pending, waitingCustomer, active];
          final titles = ['نیاز به قیمت', 'منتظر مشتری', 'فعال'];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Row(
                  children: List.generate(3, (i) {
                    final selected = _tab == i;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text('${titles[i]} (${lists[i].length})'),
                          selected: selected,
                          onSelected: (_) => setState(() => _tab = i),
                          selectedColor: AppColors.primaryLight,
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: lists[_tab].isEmpty
                    ? Center(
                        child: Text(
                          'موردی نیست',
                          style: TextStyle(color: AppColors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: lists[_tab].length,
                        itemBuilder: (context, index) {
                          final order = lists[_tab][index];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              title: Text(
                                order.orderNumber,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '${order.customerName ?? 'مشتری'} · ${order.totalQuantity} قلم\n'
                                '${order.status.sellerLabel}'
                                '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: order.status == OrderStatus.pendingPrice
                                  ? ElevatedButton(
                                      onPressed: () => _openPricing(order),
                                      child: const Text('قیمت'),
                                    )
                                  : order.status == OrderStatus.confirmed
                                      ? TextButton(
                                          onPressed: () {
                                            OrderStore.instance
                                                .updateStatus(order.id, OrderStatus.preparing);
                                          },
                                          child: const Text('شروع آماده‌سازی'),
                                        )
                                      : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
