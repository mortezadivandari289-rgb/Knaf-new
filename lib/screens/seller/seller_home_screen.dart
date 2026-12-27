import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../services/session.dart';
import '../../services/biometric_auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../login_screen.dart';
import '../biometric_settings_screen.dart';
import 'seller_pricing_screen.dart';
import 'seller_products_screen.dart';
import 'seller_reports_screen.dart';
import 'seller_customers_screen.dart';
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
        backgroundColor: const Color(0xFF061426),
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
                child: const _IranSaghfMark(compact: true),
              ),
              const SizedBox(width: 11),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ایران سقف', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                  Text(['پنل فروشنده · سفارش‌ها', 'پنل فروشنده · کالاها', 'پنل فروشنده · مشتریان', 'پنل فروشنده · گزارش‌ها'][_selectedPage],
                    style: const TextStyle(fontSize: 10, color: Color(0xFFB7DCE8), fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          ),
          actions: [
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
          backgroundColor: const Color(0xFF0A2038),
          selectedItemColor: const Color(0xFF62D9E8),
          unselectedItemColor: const Color(0xFF8DA8BC),
          elevation: 12,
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
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'مشتریان',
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
              (o.customerPhone ?? '').contains(q) ||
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
                gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
                  colors: [Color(0xFF103B5B), Color(0xFF0A2038)]),
                boxShadow: [BoxShadow(color: Color(0xFF000000).withOpacity(.22), blurRadius: 18, offset: Offset(0, 8))],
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
                  Container(width: 62, height: 62,
                    decoration: BoxDecoration(color: const Color(0xFF5AD6E8).withOpacity(.12),
                      borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF5AD6E8).withOpacity(.42))),
                    child: const _IranSaghfMark(compact: true)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'جستجوی مشتری، شماره سفارش یا تاریخ شمسی',
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF65DCEB)),
                  isDense: true, filled: true, fillColor: const Color(0xFF102B45),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF28506A))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFD8E6EC))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF5AD6E8), width: 1.5)),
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
                  childAspectRatio: 1.48,
                ),
                itemBuilder: (context, index) {
                  final selected = _statusTab == index;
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
                                ? [Color(0xFF174866), Color(0xFF102B45)]
                                : [Color(0xFF102B45), Color(0xFF0B2037)],
                          ),
                          border: Border.all(
                            color: selected ? const Color(0xFF62D9E8).withOpacity(0.88) : const Color(0xFF37617A).withOpacity(0.72),
                            width: selected ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF000000).withOpacity(selected ? 0.24 : 0.15),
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
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF5AD6E8).withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(15),
                                  child: Icon(icons[index], color: const Color(0xFF70E1EC), size: 34),
                                ),
                              ),
                            ),
                            if (index != 3 && lists[index].isNotEmpty)
                              Positioned(
                                top: 2,
                                right: 2,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF4D5E),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: const Color(0xFF102B45), width: 1.5),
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
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.4,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFEAF7FC),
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
                  ? const Center(child: Text('موردی نیست', style: TextStyle(color: Colors.white70)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: lists[_statusTab].length,
                      itemBuilder: (context, index) {
                        final order = lists[_statusTab][index];
                        final latest = order.latestReadyAt;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFF102B45),
                            borderRadius: BorderRadius.circular(19),
                            border: Border.all(color: const Color(0xFF28516B)),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(19),
                            onTap: () {
                              if (order.status == OrderStatus.pendingPrice) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SellerPricingScreen(orderId: order.id),
                                  ),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => OrderDetailScreen(orderId: order.id),
                                  ),
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              child: Row(children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF5AD6E8).withOpacity(.13),
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF70E1EC), size: 26),
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Text(order.orderNumber, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                                        if (order.items.any((e) => e.customerRequestedAt != null)) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFF9800),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Text('تاریخ خاص', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                                          ),
                                        ],
                                      ]),
                                      const SizedBox(height: 5),
                                      Text(
                                        '${order.customerName ?? 'مشتری'}${(order.customerPhone != null && order.customerPhone!.isNotEmpty) ? ' · ${order.customerPhone}' : ''} · ${order.totalQuantity} قلم',
                                        style: const TextStyle(color: Color(0xFFD0E4EF), fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${order.status.sellerLabel}'
                                        '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}'
                                        '${latest != null ? ' · آماده‌سازی: ${formatJalaliDateTime(latest)}' : ''}',
                                        style: const TextStyle(color: Color(0xFF8FB6C9), fontSize: 11, height: 1.5),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF62D9E8), size: 17),
                              ]),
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(compact ? 8 : 20),
          color: compact ? Colors.transparent : const Color(0xFF0A2B4B),
        ),
        child: Stack(alignment: Alignment.center, children: [
          if (!compact) Positioned.fill(child: CustomPaint(painter: _SellerLogoGridPainter())),
          Positioned(top: compact ? 2 : 22, child: CustomPaint(painter: _SellerRoofPainter(compact: compact))),
          Padding(
            padding: EdgeInsets.only(top: compact ? 4 : 19),
            child: Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('I', style: TextStyle(fontSize: compact ? 19 : 86, height: .98, fontWeight: FontWeight.w900, color: const Color(0xFF5AD6E8), letterSpacing: -3)),
                Text('S', style: TextStyle(fontSize: compact ? 19 : 86, height: .98, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -3)),
              ],
            ),
          ),
          if (!compact)
            const Positioned(
              bottom: 17,
              child: Text('IRAN SAGHF', style: TextStyle(color: Color(0xFFBFEFF4), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.8)),
            ),
        ]),
      ),
    );
  }
}

class _SellerRoofPainter extends CustomPainter {
  final bool compact;
  const _SellerRoofPainter({required this.compact});
  @override
  void paint(Canvas canvas, Size size) {
    final roof = Paint()
      ..color = const Color(0xFF70DCEB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (compact ? 1.1 : 3.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * .27, size.height * .72)
      ..lineTo(size.width * .50, size.height * .20)
      ..lineTo(size.width * .73, size.height * .72);
    canvas.drawPath(path, roof);
  }

  @override
  bool shouldRepaint(covariant _SellerRoofPainter oldDelegate) => oldDelegate.compact != compact;
}

class _SellerLogoGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF5DD6E6).withOpacity(.09)
      ..strokeWidth = 1;
    for (var i = -size.height; i < size.width + size.height; i += 22) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i - size.height, size.height), p);
    }
  }

  @override
  bool shouldRepaint(covariant _SellerLogoGridPainter oldDelegate) => false;
}
