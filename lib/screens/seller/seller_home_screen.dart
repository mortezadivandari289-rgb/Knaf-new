import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../login_screen.dart';
import 'seller_pricing_screen.dart';
import 'seller_products_screen.dart';
import 'seller_reports_screen.dart';
import '../../widgets/exit_confirmation_scope.dart';
import '../../widgets/app_dialogs.dart';

class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  int _selectedPage = 0;
  int _statusTab = 0;
  String _query = '';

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

  Future<void> _logout() async {
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'خروج از حساب فروشنده',
      message: 'آیا مطمئن هستید که می‌خواهید از حساب فروشنده خارج شوید؟',
      confirmText: 'خروج',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    Session.instance.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmationScope(
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(['سفارش‌ها', 'مدیریت کالاها', 'گزارش‌ها'][_selectedPage]),
          actions: [
            IconButton(
              tooltip: 'خروج از حساب فروشنده',
              icon: const Icon(Icons.logout),
              onPressed: _logout,
            ),
          ],
        ),
        body: IndexedStack(
          index: _selectedPage,
          children: [
            _buildOrdersTab(),
            const SellerProductsScreen(embedded: true),
            const SellerReportsScreen(embedded: true),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedPage,
          onTap: (index) => setState(() => _selectedPage = index),
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'سفارش‌ها',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.category_outlined),
              activeIcon: Icon(Icons.category),
              label: 'کالاها',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined),
              activeIcon: Icon(Icons.analytics),
              label: 'گزارش‌ها',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersTab() {
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final all = OrderStore.instance.ordersForSeller().where((o) {
          final q = _query.trim().toLowerCase();
          if (q.isEmpty) return true;
          return o.orderNumber.toLowerCase().contains(q) ||
              (o.customerName ?? '').toLowerCase().contains(q) ||
              formatJalaliDate(o.createdAt).contains(q);
        }).toList();
        final pending = all.where((o) => o.status == OrderStatus.pendingPrice).toList();
        final waiting = all.where((o) => o.status == OrderStatus.priced).toList();
        final active = all.where((o) =>
            o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.preparing ||
            o.status == OrderStatus.ready).toList();
        final delivered = all.where((o) => o.status == OrderStatus.delivered).toList();
        final lists = [pending, waiting, active, delivered];
        final titles = [
          'سفارش‌های جدید',
          'منتظر تأیید مشتری',
          'سفارش‌های تأییدشده',
          'سفارش‌های تکمیل‌شده',
        ];
        final icons = [
          Icons.fiber_new_rounded,
          Icons.hourglass_top_rounded,
          Icons.inventory_2_outlined,
          Icons.task_alt_rounded,
        ];
        final colors = [
          AppColors.primary,
          AppColors.warning,
          AppColors.info,
          AppColors.success,
        ];

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'جستجو نام مشتری، شماره سفارش یا تاریخ شمسی',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: titles.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.7,
                ),
                itemBuilder: (context, index) {
                  final selected = _statusTab == index;
                  final color = colors[index];
                  return Material(
                    color: selected
                        ? color.withOpacity(0.13)
                        : Theme.of(context).cardColor.withOpacity(0.72),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _statusTab = index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? color : color.withOpacity(0.22),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(icons[index], color: color, size: 23),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                titles[index],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              constraints: const BoxConstraints(minWidth: 25, minHeight: 25),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${lists[index].length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: lists[_statusTab].isEmpty
                  ? const Center(child: Text('موردی نیست'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: lists[_statusTab].length,
                      itemBuilder: (context, index) {
                        final order = lists[_statusTab][index];
                        final latest = order.latestReadyAt;
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => SellerPricingScreen(orderId: order.id)),
                                    ),
                                    child: const Text('قیمت'),
                                  )
                                : order.status == OrderStatus.confirmed
                                    ? TextButton(
                                        onPressed: () async {
                                          final ok = await AppDialogs.confirm(
                                            context,
                                            title: 'شروع آماده‌سازی',
                                            message: 'آماده‌سازی این سفارش شروع شود؟',
                                            confirmText: 'شروع',
                                          );
                                          if (ok && context.mounted) {
                                            OrderStore.instance.updateStatus(order.id, OrderStatus.preparing);
                                          }
                                        },
                                        child: const Text('شروع آماده‌سازی'),
                                      )
                                    : order.status == OrderStatus.preparing
                                        ? TextButton(
                                            onPressed: () async {
                                              final ok = await AppDialogs.confirm(
                                                context,
                                                title: 'آماده تحویل',
                                                message: 'این سفارش آماده تحویل است؟',
                                                confirmText: 'تأیید',
                                              );
                                              if (ok && context.mounted) {
                                                OrderStore.instance.updateStatus(order.id, OrderStatus.ready);
                                              }
                                            },
                                            child: const Text('آماده تحویل'),
                                          )
                                        : order.status == OrderStatus.ready
                                            ? TextButton(
                                                onPressed: () async {
                                                  final ok = await AppDialogs.confirm(
                                                    context,
                                                    title: 'ثبت تحویل سفارش',
                                                    message: 'تحویل این سفارش به مشتری ثبت شود؟',
                                                    confirmText: 'ثبت تحویل',
                                                  );
                                                  if (ok && context.mounted) {
                                                    OrderStore.instance.updateStatus(order.id, OrderStatus.delivered);
                                                  }
                                                },
                                                child: const Text('تکمیل شد'),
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
    );
  }
}
