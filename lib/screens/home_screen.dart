import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/product.dart';
import '../models/cart_line.dart';
import '../models/order.dart';
import '../services/product_store.dart';
import '../services/order_store.dart';
import '../services/notification_inbox.dart';
import '../services/session.dart';
import '../utils/jalali_format.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'orders_screen.dart';
import 'order_detail_screen.dart';
import '../widgets/exit_confirmation_scope.dart';
import '../widgets/app_dialogs.dart';
import 'login_screen.dart';
import 'biometric_settings_screen.dart';
import '../widgets/product_photo.dart';
import '../widgets/three_d_icon.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 2;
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

  void _openShop({String? category}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ShopCatalogPage(
          initialCategory: category,
          cart: _cart,
          onAdd: (p) {
            _addToCart(p);
          },
          onQuantityChanged: (p, quantity) {
            setState(() {
              final i = _cart.indexWhere((line) => line.product.id == p.id);
              if (quantity <= 0) {
                if (i >= 0) _cart.removeAt(i);
              } else if (i >= 0) {
                _cart[i] = _cart[i].copyWith(quantity: quantity);
              } else {
                _cart.add(CartLine(product: p, quantity: quantity));
              }
            });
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
    final customerId = Session.instance.localUserKey.isEmpty
        ? 'customer_demo'
        : Session.instance.localUserKey;
    final pages = [
      OrdersScreen(customerId: customerId, trackingOnly: true),
      CartScreen(
        customerId: customerId,
        onAddMoreProducts: () => _openShop(),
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
          _currentIndex = 0;
        }),
      ),
      _buildDashboard(),
      OrdersScreen(customerId: customerId),
      const ProfileScreen(),
    ];

    return ExitConfirmationScope(
      child: Scaffold(
        body: pages[_currentIndex],
        bottomNavigationBar: AnimatedBuilder(
          animation: Listenable.merge([OrderStore.instance, NotificationInbox.instance]),
          builder: (context, _) => _buildCustomerNavBar(),
        ),
      ),
    );
  }

  Widget _buildCustomerNavBar() {
    final cartLineCount = _cart.length;
    final customerId = Session.instance.localUserKey.isEmpty ? 'customer_demo' : Session.instance.localUserKey;
    final customerOrders = OrderStore.instance.ordersForCustomer(customerId);
    final activeOrders = customerOrders.where((o) => o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled).toList();
    final trackingUnreadCount = NotificationInbox.instance.unreadCountForOrders(activeOrders.map((o) => o.id), role: 'customer');
    final cartOrderCount = activeOrders.length + cartLineCount;
    final deliveredInvoiceCount = customerOrders.where((o) => o.status == OrderStatus.delivered).length;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFE6ECF1)),
          boxShadow: const [
            BoxShadow(color: Color(0x1A31516A), blurRadius: 22, offset: Offset(0, 7)),
            BoxShadow(color: Colors.white, blurRadius: 4, offset: Offset(0, -2)),
          ],
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            _navItem(0, Icons.assignment_turned_in_rounded, 'پیگیری سفارش', badge: trackingUnreadCount),
            _navItem(1, Icons.shopping_cart_rounded, 'سبد خرید', badge: cartOrderCount),
            Expanded(
              child: GestureDetector(
                onTap: () => _selectTab(2),
                child: Transform.translate(
                  offset: const Offset(0, -13),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF36D5C0), Color(0xFF079B88), Color(0xFF087D75)],
                          ),
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Color(0x5530B9AA), blurRadius: 18, offset: Offset(0, 7)),
                            BoxShadow(color: Color(0xFF08786F), blurRadius: 2, offset: Offset(0, 4)),
                          ],
                        ),
                        child: const Icon(Icons.home_rounded, color: Colors.white, size: 34, shadows: [
                          Shadow(color: Color(0x66004F49), blurRadius: 5, offset: Offset(0, 3)),
                        ]),
                      ),
                      const SizedBox(height: 2),
                      Text('خانه', style: TextStyle(
                        color: _currentIndex == 2 ? const Color(0xFF078B7C) : const Color(0xFF738391),
                        fontSize: 11, fontWeight: FontWeight.w900,
                      )),
                    ],
                  ),
                ),
              ),
            ),
            _navItem(3, Icons.receipt_long_rounded, 'سفارش‌های من', badge: deliveredInvoiceCount),
            _navItem(4, Icons.account_circle_rounded, 'پروفایل'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label, {int badge = 0}) {
    final selected = _currentIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectTab(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ThreeDIcon(
                    icon: icon,
                    size: 29,
                    color: selected ? const Color(0xFF168F9B) : const Color(0xFF557CA5),
                  ),
                  if (badge > 0)
                    Positioned(
                      top: -5, right: -8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFE84949), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 1.5)),
                        child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(
                color: selected ? const Color(0xFF078B7C) : const Color(0xFF536579),
                fontSize: 9, fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
              )),
            ],
          ),
        ),
      ),
    );
  }

  void _selectTab(int index) {
    if (index == 0) {
      final customerId = Session.instance.localUserKey.isEmpty ? 'customer_demo' : Session.instance.localUserKey;
      final activeIds = OrderStore.instance.ordersForCustomer(customerId)
          .where((o) => o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled)
          .map((o) => o.id);
      NotificationInbox.instance.markOrdersRead(activeIds, role: 'customer');
    }
    setState(() {
      if (index != _currentIndex) {
        _main = null;
        _sub = null;
        _search.clear();
      }
      _currentIndex = index;
    });
  }

  Widget _buildDashboard() {
    return AnimatedBuilder(
      animation: Listenable.merge([OrderStore.instance, ProductStore.instance]),
      builder: (context, _) {
        final products = ProductStore.instance.products
            .where((product) => product.isAvailable)
            .toList();
        final categories = ProductStore.instance.mainCategories;
        final filteredProducts = ProductStore.instance
            .filtered(main: _main, query: _search.text)
            .where((product) => product.isAvailable)
            .toList();

        final sales = <String, int>{};
        for (final order in OrderStore.instance.orders) {
          if (order.status == OrderStatus.cancelled) continue;
          for (final item in order.items) {
            if (item.productId.isEmpty) continue;
            sales.update(
              item.productId,
              (quantity) => quantity + item.quantity,
              ifAbsent: () => item.quantity,
            );
          }
        }
        final bestSellers = products
            .where((product) => (sales[product.id] ?? 0) > 0)
            .toList()
          ..sort((a, b) =>
              (sales[b.id] ?? 0).compareTo(sales[a.id] ?? 0));

        return Scaffold(
          backgroundColor: const Color(0xFFF6F7FB),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F5F0),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.roofing_rounded, color: Color(0xFF159B68), size: 27),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ایران‌سقف', style: TextStyle(color: Color(0xFF172B3A), fontSize: 19, fontWeight: FontWeight.w900)),
                          SizedBox(height: 2),
                          Text('فروشگاه تخصصی کناف و سقف کاذب', style: TextStyle(color: Color(0xFF788794), fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'ورود با اثر انگشت',
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BiometricSettingsScreen())),
                      icon: const Icon(Icons.fingerprint_rounded, color: Color(0xFF526574)),
                    ),
                    IconButton(
                      tooltip: 'خروج از حساب',
                      onPressed: _logout,
                      icon: const Icon(Icons.logout_rounded, color: Color(0xFF526574)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _openShop(),
                    style: const TextStyle(color: Color(0xFF253746), fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'جستجوی کالا، کد یا دسته‌بندی',
                      hintStyle: const TextStyle(color: Color(0xFF9AA6B1), fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF159B68), size: 25),
                      suffixIcon: _search.text.isEmpty ? null : IconButton(
                        onPressed: () { _search.clear(); setState(() {}); },
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF8A98A4)),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFE7EBEF))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFE7EBEF))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFF159B68), width: 1.4)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: const Color(0xFF123B56),
                  borderRadius: BorderRadius.circular(22),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openShop,
                    child: SizedBox(
                      height: 154,
                      child: Stack(
                        children: [
                          Positioned(left: -18, bottom: -35, child: Icon(Icons.roofing_rounded, size: 180, color: Colors.white.withOpacity(.07))),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text('همه ملزومات سقف کاذب، یک‌جا', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, height: 1.5)),
                                      const SizedBox(height: 7),
                                      const Text('محصولات موردنیازت را راحت‌تر پیدا کن', style: TextStyle(color: Color(0xFFD4E7EF), fontSize: 11)),
                                      const SizedBox(height: 13),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        decoration: BoxDecoration(color: const Color(0xFF20A66F), borderRadius: BorderRadius.circular(22)),
                                        child: const Text('مشاهده محصولات  ←', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 86,
                                  height: 86,
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(.10), borderRadius: BorderRadius.circular(24)),
                                  child: const Icon(Icons.construction_rounded, color: Color(0xFFBCEBD8), size: 54),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 23),
                Row(
                  children: [
                    const Expanded(child: Text('دسته‌بندی کالاها', style: TextStyle(color: Color(0xFF1F303D), fontSize: 16, fontWeight: FontWeight.w900))),
                    TextButton(onPressed: _openShop, child: const Text('همه کالاها', style: TextStyle(color: Color(0xFF159B68), fontSize: 11))),
                  ],
                ),
                const SizedBox(height: 9),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: .86,
                  children: categories.take(5).map((category) => _homeCategoryTile(category, category)).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(child: Text('پرفروش‌ترین کالاها', style: TextStyle(color: Color(0xFF1F303D), fontSize: 16, fontWeight: FontWeight.w900))),
                    TextButton(onPressed: _openShop, child: const Text('مشاهده همه', style: TextStyle(color: Color(0xFF159B68), fontSize: 11))),
                  ],
                ),
                const SizedBox(height: 8),
                if (bestSellers.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFEBEEF2))),
                    child: const Text('با ثبت سفارش‌ها، کالاهای پرفروش اینجا نمایش داده می‌شوند.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF7D8B96), fontSize: 12)),
                  )
                else
                  SizedBox(
                    height: 224,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: (_search.text.isNotEmpty || _main != null) ? filteredProducts.length.clamp(0, 8).toInt() : bestSellers.length.clamp(0, 8).toInt(),
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final list = (_search.text.isNotEmpty || _main != null) ? filteredProducts : bestSellers;
                        return _dashboardProductCard(list[index]);
                      },
                    ),
                  ),

              ],
            ),
          ),
        );      },
    );
  }

  Widget _homeCategoryTile(String title, String? category) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openShop(category: category),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5EBF0)),
            boxShadow: const [BoxShadow(color: Color(0x0D29445A), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(child: Center(child: ProductPhoto(category: category, name: title))),
              const SizedBox(height: 5),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF344451), fontSize: 11, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dashboardSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
    );
  }


  Widget _dashboardProductCard(Product product) {
    return SizedBox(
      width: 158,
      child: Card(
        color: Colors.white,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE9EDF1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: Padding(
              padding: const EdgeInsets.all(8),
              child: ProductPhoto(category: product.category, name: product.name, subCategory: product.subCategory),
            )),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 4),
              child: Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                product.price > 0 ? _formatPrice(product.price) : 'استعلام قیمت',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                height: 34,
                child: ElevatedButton.icon(
                  onPressed: () => setState(() => _addToCart(product)),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
                  label: const Text('افزودن', style: TextStyle(fontSize: 11)),
                ),
              ),
            ),
          ],
        ),
      ),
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
                      style: const TextStyle(color: Color(0xFF243542), fontWeight: FontWeight.w900, fontSize: 15),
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
  final String? initialCategory;
  final List<CartLine> cart;
  final void Function(Product) onAdd;
  final void Function(Product, int) onQuantityChanged;
  final VoidCallback onCartChanged;
  final VoidCallback onGoToCart;

  const _ShopCatalogPage({
    this.initialCategory,
    required this.cart,
    required this.onAdd,
    required this.onQuantityChanged,
    required this.onCartChanged,
    required this.onGoToCart,
  });

  @override
  State<_ShopCatalogPage> createState() => _ShopCatalogPageState();
}

class _ShopCatalogPageState extends State<_ShopCatalogPage> {
  late String? _main;
  String? _sub;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _main = widget.initialCategory;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _productPhoto(Product product) => ProductPhoto(
    category: product.category,
    name: product.name,
    subCategory: product.subCategory,
  );

  Widget _quantityControl(Product product) {
    final index = widget.cart.indexWhere((line) => line.product.id == product.id);
    final quantity = index < 0 ? 0 : widget.cart[index].quantity;
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFF102B45),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFF31566E)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: quantity <= 0 ? null : () {
              widget.onQuantityChanged(product, quantity - 1);
              widget.onCartChanged();
              setState(() {});
            },
            icon: const Icon(Icons.remove_circle_outline_rounded, size: 21),
            color: AppColors.primary,
          ),
          Text('$quantity', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: () {
              if (quantity == 0) {
                widget.onAdd(product);
              } else {
                widget.onQuantityChanged(product, quantity + 1);
              }
              widget.onCartChanged();
              setState(() {});
            },
            icon: const Icon(Icons.add_circle_outline_rounded, size: 21),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ProductStore.instance;
    final mains = store.mainCategories;
    final subs = _main == null ? <String>[] : store.subCategoriesOf(_main!);
    final products = store.filtered(main: _main, sub: _sub, query: _search.text)
        .where((p) => p.isAvailable).toList();
    final qty = widget.cart.fold<int>(0, (s, l) => s + l.quantity);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_main ?? 'همه کالاها'),
        actions: [
          if (qty > 0)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Center(child: Text('$qty قلم در سبد', style: const TextStyle(fontSize: 12))),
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
          Container(
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            height: 82,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFF12334A),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFF31566E)),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_main == null)
                  const _AllCategoriesCollage()
                else
                  Center(child: ProductPhoto(category: _main, name: _main)),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0x11061726), Color(0xD9061726)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      _main ?? 'همه کالاها',
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'جستجوی کالا یا کد',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              children: [
                ChoiceChip(
                  label: const Text('همه دسته‌ها'),
                  selected: _main == null,
                  onSelected: (_) => setState(() { _main = null; _sub = null; }),
                ),
                ...mains.map((m) => Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(m),
                    selected: _main == m,
                    onSelected: (_) => setState(() { _main = m; _sub = null; }),
                  ),
                )),
              ],
            ),
          ),
          if (_main != null && subs.isNotEmpty)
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
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                    itemCount: products.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: .70,
                    ),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        margin: EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 6, child: _productPhoto(product)),
                            Expanded(
                              flex: 5,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      product.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${product.subCategory}${product.code.isNotEmpty ? ' · ${product.code}' : ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                    ),
                                    const Spacer(),
                                    _quantityControl(product),
                                  ],
                                ),
                              ),
                            ),
                          ],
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


class _AllCategoriesCollage extends StatelessWidget {
  const _AllCategoriesCollage();

  @override
  Widget build(BuildContext context) => const Center(
    child: ThreeDIcon(icon: Icons.widgets_rounded, size: 54, color: Color(0xFF8FD9D0), emphasized: true),
  );
}
