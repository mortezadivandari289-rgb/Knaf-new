import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../login_screen.dart';
import 'seller_pricing_screen.dart';
import 'seller_products_screen.dart';
import '../../widgets/exit_confirmation_scope.dart';
import '../../widgets/app_dialogs.dart';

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

  @override
  Widget build(BuildContext context) {
    return ExitConfirmationScope(
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('پنل فروشنده'),
        actions: [
          IconButton(
            tooltip: 'مدیریت کالاها',
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SellerProductsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirmed = await AppDialogs.confirm(
                context,
                title: 'خروج از حساب فروشنده',
                message: 'آیا مطمئن هستید که می‌خواهید از حساب فروشنده خارج شوید؟',
                confirmText: 'خروج',
                destructive: true,
              );
              if (!confirmed || !context.mounted) return;
              Session.instance.logout();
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
          final waiting = all.where((o) => o.status == OrderStatus.priced).toList();
          final active = all
              .where((o) =>
                  o.status == OrderStatus.confirmed ||
                  o.status == OrderStatus.preparing ||
                  o.status == OrderStatus.ready)
              .toList();
          final lists = [pending, waiting, active];
          final titles = ['نیاز به قیمت', 'منتظر مشتری', 'فعال'];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Row(
                  children: List.generate(3, (i) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text('${titles[i]} (${lists[i].length})'),
                          selected: _tab == i,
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
                    ? const Center(child: Text('موردی نیست'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: lists[_tab].length,
                        itemBuilder: (context, index) {
                          final order = lists[_tab][index];
                          final latest = order.latestReadyAt;
                          return Card(
                            child: ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              title: Text(order.orderNumber,
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '${order.customerName ?? 'مشتری'} · ${order.totalQuantity} قلم\n'
                                '${order.status.sellerLabel}'
                                '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}'
                                '${latest != null ? '\nآماده‌سازی: ${formatJalaliDateTime(latest)}' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: order.status == OrderStatus.pendingPrice
                                  ? ElevatedButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                SellerPricingScreen(orderId: order.id),
                                          ),
                                        );
                                      },
                                      child: const Text('قیمت'),
                                    )
                                  : order.status == OrderStatus.confirmed
                                      ? TextButton(
                                          onPressed: () => OrderStore.instance
                                              .updateStatus(order.id, OrderStatus.preparing),
                                          child: const Text('شروع'),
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
    ));
  }
}
