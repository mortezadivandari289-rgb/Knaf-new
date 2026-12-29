import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../login_screen.dart';
import 'seller_order_list_screen.dart';
import 'seller_products_screen.dart';

class SellerHomeScreen extends StatelessWidget {
  const SellerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              await Session.instance.logout();
              if (!context.mounted) return;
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
          final pending =
              all.where((o) => o.status == OrderStatus.pendingPrice).length;
          final waiting =
              all.where((o) => o.status == OrderStatus.priced).length;
          final active = all
              .where((o) =>
                  o.status == OrderStatus.confirmed ||
                  o.status == OrderStatus.preparing ||
                  o.status == OrderStatus.ready)
              .length;
          final done = all
              .where((o) =>
                  o.status == OrderStatus.delivered ||
                  o.status == OrderStatus.cancelled)
              .length;

          Widget card({
            required String title,
            required int count,
            required IconData icon,
            required Color color,
            required SellerOrderBucket bucket,
          }) {
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SellerOrderListScreen(
                        bucket: bucket,
                        title: title,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: color, size: 32),
                      const Spacer(),
                      Text('$count',
                          style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: color)),
                      const SizedBox(height: 4),
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('مشاهده لیست',
                          style: TextStyle(fontSize: 12, color: AppColors.grey)),
                    ],
                  ),
                ),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(12),
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
              children: [
                card(
                  title: 'نیاز به قیمت',
                  count: pending,
                  icon: Icons.price_change_outlined,
                  color: AppColors.warning,
                  bucket: SellerOrderBucket.pendingPrice,
                ),
                card(
                  title: 'منتظر مشتری',
                  count: waiting,
                  icon: Icons.hourglass_top_outlined,
                  color: AppColors.info,
                  bucket: SellerOrderBucket.waitingCustomer,
                ),
                card(
                  title: 'فعال',
                  count: active,
                  icon: Icons.local_shipping_outlined,
                  color: AppColors.primaryDark,
                  bucket: SellerOrderBucket.active,
                ),
                card(
                  title: 'تحویل / لغو',
                  count: done,
                  icon: Icons.check_circle_outline,
                  color: AppColors.success,
                  bucket: SellerOrderBucket.cancelled,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
