import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../services/notification_inbox.dart';
import '../../services/session.dart';
import '../../services/biometric_auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../login_screen.dart';
import '../biometric_settings_screen.dart';
import 'seller_pricing_screen.dart';
import 'seller_confirmed_order_screen.dart';
import 'seller_products_screen.dart';
import 'seller_reports_screen.dart';
import 'seller_customers_screen.dart';
import '../order_detail_screen.dart';
import '../notifications_screen.dart';
import '../../widgets/exit_confirmation_scope.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/three_d_icon.dart';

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
        backgroundColor: const Color(0xFFF6F7FB),
        appBar: AppBar(
          toolbarHeight: 68,
          backgroundColor: const Color(0xFFFFFFFF),
          foregroundColor: AppColors.textPrimary,
          title: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF159B68), width: 1.4),
                  color: const Color(0xFFE5F5F0),
                ),
                alignment: Alignment.center,
                child: const _IranSaghfMark(compact: true),
              ),
              const SizedBox(width: 11),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ایران سقف', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  Text(
                    ['پنل فروشنده · سفارش‌ها', 'پنل فروشنده · کالاها', 'پنل فروشنده · مشتریان', 'پنل فروشنده · گزارش‌ها'][_selectedPage],
                    style: const TextStyle(fontSize: 10, color: Color(0xFF788794), fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            AnimatedBuilder(
              animation: NotificationInbox.instance,
              builder: (context, _) {
                final unread = NotificationInbox.instance.unreadCountForRole('seller');
                return IconButton(
                  tooltip: 'اعلان‌های مشتریان',
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                  icon: Stack(clipBehavior: Clip.none, children: [
                    const Icon(Icons.notifications_outlined),
                    if (unread > 0) Positioned(right: -6, top: -5, child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: const BoxDecoration(color: Color(0xFFE84949), shape: BoxShape.circle),
                      child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                    )),
                  ]),
                );
              },
            ),
            IconButton(
              tooltip: 'ورود با اثر انگشت',
              icon: const Icon(Icons.fingerprint_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BiometricSettingsScreen()),
              ),
            ),
            IconButton(tooltip: 'خروج از حساب فروشنده', icon: const Icon(Icons.logout_rounded), onPressed: _logout),
            const SizedBox(width: 4),
          ],
        ),
        body: IndexedStack(
          index: _selectedPage,
          children: [
            _buildOrdersTab(),
            SellerProductsScreen(key: ValueKey('seller-products-$_selectedPage'), embedded: true),
            const SellerCustomersScreen(embedded: true),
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
          backgroundColor: const Color(0xFFFFFFFF),
          selectedItemColor: const Color(0xFF159B68),
          unselectedItemColor: const Color(0xFF8996A1),
          elevation: 12,
          selectedFontSize: 13,
          unselectedFontSize: 12,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800, height: 1.35),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, height: 1.35),
          items: const [
            BottomNavigationBarItem(icon: ThreeDIcon(icon: Icons.assignment_turned_in_rounded, size: 26, color: Color(0xFF159B68)), activeIcon: ThreeDIcon(icon: Icons.assignment_turned_in_rounded, size: 29, color: Color(0xFF159B68), emphasized: true), label: 'سفارش‌ها'),
            BottomNavigationBarItem(icon: ThreeDIcon(icon: Icons.shopping_cart_rounded, size: 26, color: Color(0xFF159B68)), activeIcon: ThreeDIcon(icon: Icons.shopping_cart_rounded, size: 29, color: Color(0xFF159B68), emphasized: true), label: 'کالاها'),
            BottomNavigationBarItem(icon: ThreeDIcon(icon: Icons.account_circle_rounded, size: 26, color: Color(0xFF159B68)), activeIcon: ThreeDIcon(icon: Icons.account_circle_rounded, size: 29, color: Color(0xFF159B68), emphasized: true), label: 'مشتریان'),
            BottomNavigationBarItem(icon: ThreeDIcon(icon: Icons.receipt_long_rounded, size: 26, color: Color(0xFF159B68)), activeIcon: ThreeDIcon(icon: Icons.receipt_long_rounded, size: 29, color: Color(0xFF159B68), emphasized: true), label: 'گزارش‌ها'),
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
              (o.customerPhone ?? '').contains(q) ||
              formatJalaliDate(o.createdAt).contains(q);
        }).toList();
        final pending = all.where((o) => o.status == OrderStatus.pendingPrice).toList();
        final waiting = all.where((o) => o.status == OrderStatus.priced).toList();
        final active = all
            .where((o) =>
                o.status == OrderStatus.confirmed ||
                o.status == OrderStatus.preparing ||
                o.status == OrderStatus.ready)
            .toList();
        final delivered = all.where((o) => o.status == OrderStatus.delivered).toList();
        final lists = [pending, waiting, active, delivered];
        final titles = ['سفارش‌های جدید', 'منتظر تأیید مشتری', 'سفارش‌های تأییدشده', 'سفارش‌های تحویل‌شده'];
        final icons = [
          Icons.mark_email_unread_rounded,
          Icons.price_check_rounded,
          Icons.handyman_rounded,
          Icons.verified_rounded,
        ];

        return Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 5),
              padding: const EdgeInsets.fromLTRB(17, 15, 17, 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFFEAF7F2), Color(0xFFFFFFFF)],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('مدیریت سفارش‌ها', style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        const Text('مدیریت هوشمند سفارش و فروش', style: TextStyle(color: Color(0xFF788794), fontSize: 11)),
                        const SizedBox(height: 9),
                        Text('مجموع ${all.length} سفارش', style: const TextStyle(color: Color(0xFF159B68), fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: const Color(0xFF159B68).withOpacity(.12),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: const _IranSaghfMark(compact: true),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'جستجوی مشتری، شماره سفارش یا تاریخ شمسی',
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF159B68)),
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFFFFFFF),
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
                  childAspectRatio: 1.38,
                ),
                itemBuilder: (context, index) {
                  final selected = _statusTab == index;
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _SellerOrderStatusScreen(title: titles[index], orders: lists[index], formatPrice: _formatPrice))),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: selected ? const Color(0xFFE5F5F0) : const Color(0xFFFFFFFF),
                          border: Border.all(
                            color: selected ? const Color(0xFF159B68) : const Color(0xFFE7EBEF),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF159B68).withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: ThreeDIcon(icon: icons[index], color: const Color(0xFF159B68), size: 39, emphasized: selected),
                              ),
                            ),
                            if (index != 3 && lists[index].isNotEmpty)
                              Positioned(
                                top: 2,
                                right: 2,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: const BoxDecoration(color: Color(0xFFFF4D5E), shape: BoxShape.circle),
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
                                style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w800, color: Color(0xFF172B3A)),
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
                  ? const Center(child: Text('موردی نیست', style: TextStyle(color: AppColors.textSecondary)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: lists[_statusTab].length,
                      itemBuilder: (context, index) {
                        final order = lists[_statusTab][index];
                        final latest = order.latestReadyAt;
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(19),
                            border: Border.all(color: const Color(0xFFE8EDF1)),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(19),
                            onTap: () {
                              if (order.status == OrderStatus.pendingPrice || order.status == OrderStatus.priced) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => SellerPricingScreen(orderId: order.id)),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF159B68).withOpacity(.13),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF159B68), size: 26),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(order.orderNumber, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
                                            if (order.items.any((e) => e.customerRequestedAt != null)) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                decoration: BoxDecoration(color: const Color(0xFFFF9800), borderRadius: BorderRadius.circular(8)),
                                                child: const Text('تاریخ خاص', style: TextStyle(color: AppColors.textPrimary, fontSize: 10, fontWeight: FontWeight.w900)),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          '${order.customerName ?? 'مشتری'}${(order.customerPhone != null && order.customerPhone!.isNotEmpty) ? ' · ${order.customerPhone}' : ''} · ${order.totalQuantity} قلم',
                                          style: const TextStyle(color: Color(0xFF526574), fontSize: 13, fontWeight: FontWeight.w600),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${order.status.sellerLabel}'
                                          '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}'
                                          '${latest != null ? ' · آماده‌سازی: ${formatJalaliDateTime(latest)}' : ''}',
                                          style: const TextStyle(color: Color(0xFF788794), fontSize: 11, height: 1.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF159B68), size: 17),
                                ],
                              ),
                            ),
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

class _IranSaghfMark extends StatelessWidget {
  final bool compact;
  const _IranSaghfMark({this.compact = false});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: compact ? 28 : 220,
      height: compact ? 28 : 168,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: compact ? 4 : 19),
            child: Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('I', style: TextStyle(fontSize: compact ? 19 : 86, height: .98, fontWeight: FontWeight.w900, color: const Color(0xFF159B68), letterSpacing: -3)),
                Text('S', style: TextStyle(fontSize: compact ? 19 : 86, height: .98, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: -3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
 
class _SellerOrderStatusScreen extends StatelessWidget {
  final String title;
  final List<Order> orders;
  final String Function(double?) formatPrice;

  const _SellerOrderStatusScreen({
    required this.title,
    required this.orders,
    required this.formatPrice,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
      ),
      body: orders.isEmpty
          ? const Center(child: Text('موردی در این بخش نیست', style: TextStyle(color: AppColors.textSecondary)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final latest = order.latestReadyAt;
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: const Color(0xFFE8EDF1)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(19),
                    onTap: () {
                      if (order.status == OrderStatus.pendingPrice) {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => SellerPricingScreen(orderId: order.id),
                        ));
                      } else {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => (order.status == OrderStatus.confirmed || order.status == OrderStatus.preparing || order.status == OrderStatus.ready)
                                      ? SellerConfirmedOrderScreen(orderId: order.id)
                                      : OrderDetailScreen(orderId: order.id),
                        ));
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFF159B68).withOpacity(.13),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const ThreeDIcon(
                              icon: Icons.receipt_long_rounded,
                              color: Color(0xFF159B68),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(order.orderNumber, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 5),
                                Text(
                                  '${order.customerName ?? 'مشتری'}${(order.customerPhone != null && order.customerPhone!.isNotEmpty) ? ' · ${order.customerPhone}' : ''} · ${order.totalQuantity} قلم',
                                  style: const TextStyle(color: Color(0xFF526574), fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${order.status.sellerLabel}${order.quotedTotal != null ? ' · ${formatPrice(order.quotedTotal)}' : ''}${latest != null ? ' · آماده‌سازی: ${formatJalaliDateTime(latest)}' : ''}',
                                  style: const TextStyle(color: Color(0xFF788794), fontSize: 11, height: 1.5),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF159B68), size: 17),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
