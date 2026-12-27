import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/product.dart';
import '../models/cart_line.dart';
import '../models/order.dart';
import '../services/product_store.dart';
import '../services/order_store.dart';
import '../services/session.dart';
import '../utils/jalali_format.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'orders_screen.dart';
import 'order_detail_screen.dart';
import '../widgets/exit_confirmation_scope.dart';
import '../widgets/app_dialogs.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final List<CartLine> _cart = [];
  String? _main;
  String? _sub;
  final _search = TextEditingController();

  Future<void> _logout() async {
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'خروج از حساب مشتری',
      message: 'آیا مطمئن هستید که می‌خواهید از حساب مشتری خارج شوید؟',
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

  void _addToCart(Product product) {
    setState(() {
      final i = _cart.indexWhere((line) => line.product.id == product.id);
      if (i >= 0) {
        _cart[i] = _cart[i].copyWith(quantity: _cart[i].quantity + 1);
      } else {
        _cart.add(CartLine(product: product));
      }
    });
  }

  void _openShop() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ShopCatalogPage(
          cart: _cart,
          onAdd: (p) {
            _addToCart(p);
          },
          onCartChanged: () => setState(() {}),
          onGoToCart: () {
            Navigator.of(context).pop();
            setState(() => _currentIndex = 1);
          },
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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
    final pages = [
      _buildDashboard(),
      CartScreen(
        cartItems: _cart,
        onRemove: (index) => setState(() => _cart.removeAt(index)),
        onQuantityChanged: (index, quantity) => setState(() {
          if (quantity <= 0) {
            _cart.removeAt(index);
          } else {
            _cart[index] = _cart[index].copyWith(quantity: quantity);
          }
        }),
        onRequestedAtChanged: (index, date) => setState(() {
          _cart[index] = _cart[index].copyWith(
            customerRequestedAt: date,
            clearRequestedAt: date == null,
          );
        }),
        onOrderPlaced: () => setState(() {
          _cart.clear();
          _currentIndex = 2;
        }),
      ),
      const OrdersScreen(),
      const ProfileScreen(),
    ];

    return ExitConfirmationScope(
      child: Scaffold(
        body: pages[_currentIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() {
            if (index != _currentIndex) {
              _main = null;
              _sub = null;
              _search.clear();
            }
            _currentIndex = index;
          }),
          type: BottomNavigationBarType.fixed,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'خانه',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: _cart.isNotEmpty,
                label: Text('${_cart.fold<int>(0, (sum, line) => sum + line.quantity)}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: _cart.isNotEmpty,
                label: Text('${_cart.fold<int>(0, (sum, line) => sum + line.quantity)}'),
                child: const Icon(Icons.shopping_cart_rounded),
              ),
              label: 'سبد خرید',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'سفارش‌های من',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'پروفایل',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    final customerId = Session.instance.localUserKey.isEmpty
        ? 'customer_demo'
        : Session.instance.localUserKey;
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final orders = OrderStore.instance.ordersForCustomer(customerId);
        final awaiting = orders.where((o) => o.status == OrderStatus.priced).toList();
        final active = orders
            .where((o) =>
                o.status == OrderStatus.confirmed ||
                o.status == OrderStatus.preparing ||
                o.status == OrderStatus.ready)
            .toList();
        final done = orders.where((o) => o.status == OrderStatus.delivered).toList();
        final pendingSeller = orders.where((o) => o.status == OrderStatus.pendingPrice).toList();

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('ایران سقف'),
            actions: [
              IconButton(
                tooltip: 'خروج از حساب',
                icon: const Icon(Icons.logout),
                onPressed: _logout,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _openShop,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [Color(0xFF1A6B8A), Color(0xFF0E3D55)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF5AD6E8).withOpacity(0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.add_rounded, color: Colors.white, size: 34),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سفارش جدید خود را ثبت کنید',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'انتخاب کالا از فهرست و ارسال برای قیمت‌گذاری',
                                style: TextStyle(color: Color(0xFFB7EAF2), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (awaiting.isNotEmpty) ...[
                _sectionTitle('منتظر تأیید شما', count: awaiting.length, color: const Color(0xFF00838F)),
                const SizedBox(height: 8),
                ...awaiting.map((o) => _orderCard(
                      order: o,
                      highlight: true,
                      badge: 'پاسخ فروشنده آماده است',
                      badgeColor: const Color(0xFF00838F),
                    )),
                const SizedBox(height: 12),
              ],
              if (pendingSeller.isNotEmpty) ...[
                _sectionTitle('در انتظار قیمت فروشنده', count: pendingSeller.length, color: AppColors.warning),
                const SizedBox(height: 8),
                ...pendingSeller.map((o) => _orderCard(order: o)),
                const SizedBox(height: 12),
              ],
              if (active.isNotEmpty) ...[
                _sectionTitle('در حال آماده‌سازی', count: active.length, color: AppColors.primaryDark),
                const SizedBox(height: 8),
                ...active.map((o) => _orderCard(order: o)),
                const SizedBox(height: 12),
              ],
              if (done.isNotEmpty) ...[
                _sectionTitle('تکمیل‌شده', count: done.length, color: AppColors.success),
                const SizedBox(height: 8),
                ...done.take(5).map((o) => _orderCard(order: o)),
                if (done.length > 5)
                  TextButton(
                    onPressed: () => setState(() => _currentIndex = 2),
                    child: const Text('مشاهده همه سفارش‌ها'),
                  ),
              ],
              if (orders.isEmpty) ...[
                const SizedBox(height: 40),
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 56, color: AppColors.grey.withOpacity(0.6)),
                      const SizedBox(height: 12),
                      const Text('هنوز سفارشی ندارید', style: TextStyle(fontSize: 15)),
                      const SizedBox(height: 8),
                      const Text('از کارت بالا سفارش جدید ثبت کنید', style: TextStyle(fontSize: 13, color: Color(0xFF7A90A0))),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title, {required int count, required Color color}) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text('$count', style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _orderCard({
    required Order order,
    bool highlight = false,
    String? badge,
    Color? badgeColor,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: highlight ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: highlight ? (badgeColor ?? AppColors.primary) : Colors.transparent,
          width: highlight ? 1.5 : 0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                  Text(
                    formatJalaliDateTime(order.createdAt),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF7A90A0)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${order.status.label} · ${order.totalQuantity} قلم'
                '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}',
                style: const TextStyle(fontSize: 13),
              ),
              if (badge != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: (badgeColor ?? AppColors.primary).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: badgeColor ?? AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              if (order.status == OrderStatus.priced) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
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
  }
}

class _ShopCatalogPage extends StatefulWidget {
  final List<CartLine> cart;
  final void Function(Product) onAdd;
  final VoidCallback onCartChanged;
  final VoidCallback onGoToCart;

  const _ShopCatalogPage({
    required this.cart,
    required this.onAdd,
    required this.onCartChanged,
    required this.onGoToCart,
  });

  @override
  State<_ShopCatalogPage> createState() => _ShopCatalogPageState();
}

class _ShopCatalogPageState extends State<_ShopCatalogPage> {
  String? _main;
  String? _sub;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ProductStore.instance;
    final mains = store.mainCategories;
    final subs = _main == null ? <String>[] : store.subCategoriesOf(_main!);
    final products = store.filtered(main: _main, sub: _sub, query: _search.text);
    final qty = widget.cart.fold<int>(0, (s, l) => s + l.quantity);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('ثبت سفارش جدید'),
        actions: [
          if (qty > 0)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Center(
                child: Text('$qty قلم در سبد', style: const TextStyle(fontSize: 12)),
              ),
            ),
        ],
      ),
      floatingActionButton: qty > 0
          ? FloatingActionButton.extended(
              onPressed: widget.onGoToCart,
              icon: const Icon(Icons.shopping_cart_checkout),
              label: Text('سبد خرید ($qty)'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'جستجوی کالا یا کد',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              children: [
                ChoiceChip(
                  label: const Text('همه'),
                  selected: _main == null,
                  onSelected: (_) => setState(() {
                    _main = null;
                    _sub = null;
                  }),
                ),
                const SizedBox(width: 6),
                ...mains.map((m) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: Text(m),
                        selected: _main == m,
                        onSelected: (_) => setState(() {
                          _main = m;
                          _sub = null;
                        }),
                      ),
                    )),
              ],
            ),
          ),
          if (_main != null)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  ChoiceChip(
                    label: const Text('همه زیرگروه‌ها'),
                    selected: _sub == null,
                    onSelected: (_) => setState(() => _sub = null),
                  ),
                  ...subs.map((s) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(s),
                          selected: _sub == s,
                          onSelected: (_) => setState(() => _sub = s),
                        ),
                      )),
                ],
              ),
            ),
          Expanded(
            child: products.isEmpty
                ? const Center(child: Text('کالایی یافت نشد'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final p = products[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${p.category} · ${p.subCategory}'
                            '${p.code.isNotEmpty ? ' · ${p.code}' : ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.add_shopping_cart_rounded),
                            color: AppColors.primary,
                            onPressed: () {
                              widget.onAdd(p);
                              widget.onCartChanged();
                              setState(() {});
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
