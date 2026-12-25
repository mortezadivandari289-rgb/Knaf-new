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
import '../order_detail_screen.dart';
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
          toolbarHeight: 68,
          backgroundColor: const Color(0xFF07172D),
          foregroundColor: Colors.white,
          title: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF5AD6E8), width: 1.4),
                  color: const Color(0xFF0A2B4B),
                ),
                alignment: Alignment.center,
                child: const Text('IS', textDirection: TextDirection.ltr,
                  style: TextStyle(color: Color(0xFFB7F5F8), fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: -1)),
              ),
              const SizedBox(width: 11),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ایران سقف', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                  Text(['پنل فروشنده · سفارش‌ها', 'پنل فروشنده · کالاها', 'پنل فروشنده · گزارش‌ها'][_selectedPage],
                    style: const TextStyle(fontSize: 10, color: Color(0xFFB7DCE8), fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(tooltip: 'خروج از حساب فروشنده', icon: const Icon(Icons.logout_rounded), onPressed: _logout),
            const SizedBox(width: 4),
          ],
        ),
        body: IndexedStack(
          index: _selectedPage,
          children: [
            _buildOrdersTab(),
            SellerProductsScreen(key: ValueKey('seller-products-$_selectedPage'), embedded: true),
            const SellerReportsScreen(embedded: true),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedPage,
          onTap: (index) => setState(() {
            if (index != _selectedPage) _query = '';
            _selectedPage = index;
          }),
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
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 5),
              padding: const EdgeInsets.fromLTRB(17, 15, 17, 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
                  colors: [Color(0xFF0A3556), Color(0xFF07172D)]),
                boxShadow: [BoxShadow(color: Color(0xFF07172D).withOpacity(.16), blurRadius: 16, offset: Offset(0, 7))],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('مدیریت سفارش‌ها', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        const Text('مدیریت هوشمند سفارش و فروش', style: TextStyle(color: Color(0xFFB7DCE8), fontSize: 11)),
                        const SizedBox(height: 9),
                        Row(children: [
                          const Icon(Icons.receipt_long_rounded, color: Color(0xFF5AD6E8), size: 15),
                          const SizedBox(width: 5),
                          Text('مجموع ' + all.length.toString() + ' سفارش',
                            style: const TextStyle(color: Color(0xFFB7F5F8), fontSize: 11, fontWeight: FontWeight.w700)),
                        ]),
                      ],
                    ),
                  ),
                  Container(width: 54, height: 54,
                    decoration: BoxDecoration(color: const Color(0xFF5AD6E8).withOpacity(.12),
                      borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF5AD6E8).withOpacity(.42))),
                    child: const Icon(Icons.dashboard_customize_rounded, color: Color(0xFF5AD6E8), size: 28)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'جستجوی مشتری، شماره سفارش یا تاریخ شمسی',
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF1686A5)),
                  isDense: true, filled: true, fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFD8E6EC))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFD8E6EC))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF1686A5), width: 1.5)),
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
                  childAspectRatio: 1.85,
                ),
                itemBuilder: (context, index) {
                  final selected = _statusTab == index;
                  final color = colors[index];
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => setState(() => _statusTab = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: selected
                                ? [color.withOpacity(0.19), Colors.white.withOpacity(0.94)]
                                : [Colors.white.withOpacity(0.96), color.withOpacity(0.055)],
                          ),
                          border: Border.all(
                            color: selected ? color.withOpacity(0.65) : color.withOpacity(0.20),
                            width: selected ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withOpacity(selected ? 0.13 : 0.055),
                              blurRadius: selected ? 16 : 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.13),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(icons[index], color: color, size: 23),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 27, minHeight: 27),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(horizontal: 7),
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(color: color.withOpacity(0.22), blurRadius: 8, offset: const Offset(0, 3)),
                                  ],
                                ),
                                child: Text(
                                  '${lists[index].length}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 0,
                              left: 0,
                              bottom: 0,
                              child: Text(
                                titles[index],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                                  color: AppColors.textPrimary,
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
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
                            ),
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
                            trailing: const Icon(Icons.chevron_left_rounded),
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
