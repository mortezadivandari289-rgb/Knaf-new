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
import '../widgets/iransaghf_3d_icons.dart';
import 'notifications_screen.dart';
import '../widgets/iransaghf_logo.dart';

String _customerNavAsset(IranSaghfIconKind kind) {
  switch (kind) {
    case IranSaghfIconKind.tracking: return 'assets/icons/order_tracking.png';
    case IranSaghfIconKind.cart: return 'assets/icons/cart.png';
    case IranSaghfIconKind.home: return 'assets/icons/home.png';
    case IranSaghfIconKind.invoice: return 'assets/icons/my_orders.png';
    case IranSaghfIconKind.profile: return 'assets/icons/profile.png';
    default: return 'assets/icons/tools.png';
  }
}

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

  void _openShop({String? category, String initialQuery = ''}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ShopCatalogPage(
          initialCategory: category,
          initialQuery: initialQuery,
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
            _navItem(0, IranSaghfIconKind.tracking, 'پیگیری سفارش', badge: trackingUnreadCount),
            _navItem(1, IranSaghfIconKind.cart, 'سبد خرید', badge: cartOrderCount),
            Expanded(
              child: GestureDetector(
                onTap: () => _selectTab(2),
                child: Transform.translate(
                  offset: const Offset(0, -13),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset('assets/icons/home.png', width: 66, height: 66, fit: BoxFit.contain),
                      const SizedBox(height: 2),
                      Text('خانه', style: TextStyle(
                        color: _currentIndex == 2 ? const Color(0xFF1686C2) : const Color(0xFF738391),
                        fontSize: 11, fontWeight: FontWeight.w900,
                      )),
                    ],
                  ),
                ),
              ),
            ),
            _navItem(3, IranSaghfIconKind.invoice, 'سفارش‌های من', badge: deliveredInvoiceCount),
            _navItem(4, IranSaghfIconKind.profile, 'پروفایل'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index, IranSaghfIconKind kind, String label, {int badge = 0}) {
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
                  Image.asset(_customerNavAsset(kind), width: 39, height: 39, fit: BoxFit.contain),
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
                color: selected ? const Color(0xFF1686C2) : const Color(0xFF536579),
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
        final customerId = Session.instance.localUserKey.isEmpty
            ? 'customer_demo'
            : Session.instance.localUserKey;
        final customerOrders = OrderStore.instance.ordersForCustomer(customerId);
        final activeOrders = customerOrders
            .where((o) => o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled)
            .toList();
        final products = ProductStore.instance.products
            .where((product) => product.isAvailable).toList();
        final categories = ProductStore.instance.mainCategories.take(5).toList();
        final filteredProducts = ProductStore.instance
            .filtered(main: _main, query: _search.text)
            .where((product) => product.isAvailable).toList();
        final sales = <String, int>{};
        for (final order in OrderStore.instance.orders) {
          if (order.status == OrderStatus.cancelled) continue;
          for (final item in order.items) {
            if (item.productId.isEmpty) continue;
            sales.update(item.productId, (q) => q + item.quantity,
                ifAbsent: () => item.quantity);
          }
        }
        final bestSellers = products
            .where((p) => (sales[p.id] ?? 0) > 0).toList()
          ..sort((a, b) => (sales[b.id] ?? 0).compareTo(sales[a.id] ?? 0));
        final shownProducts = (_search.text.isNotEmpty || _main != null)
            ? filteredProducts : bestSellers;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FBFF),
          body: SafeArea(
            child: Column(
              children: [
                Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          tooltip: 'سبد خرید',
                          onPressed: () => _selectTab(1),
                          icon: Image.asset('assets/icons/cart.png', width: 34, height: 34, fit: BoxFit.contain),
                        ),
                        if (_cart.isNotEmpty)
                          Positioned(
                            top: 1, right: 1,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Color(0xFFE84949), shape: BoxShape.circle),
                              child: Text('${_cart.length}',
                                style: const TextStyle(color: Colors.white,
                                  fontSize: 9, fontWeight: FontWeight.w900)),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Column(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const IranSaghfLogo(size: 42),
                            const SizedBox(width: 6),
                            const Text('ایران سقف',
                              style: TextStyle(color: Color(0xFF174C7E),
                                fontSize: 23, fontWeight: FontWeight.w900)),
                          ],
                        ),
                        const Text('متخصص در فروش کناف و سقف کاذب',
                          style: TextStyle(color: Color(0xFF245E91),
                            fontSize: 10, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const Spacer(),
                    AnimatedBuilder(
                      animation: NotificationInbox.instance,
                      builder: (context, _) {
                        final unread = NotificationInbox.instance.unreadCountForRole('customer');
                        return IconButton(
                          tooltip: 'اعلان‌ها',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                          ),
                          icon: Stack(clipBehavior: Clip.none, children: [
                            const Icon(
                              Icons.notifications_rounded,
                              color: Color(0xFFFFC928),
                              size: 28,
                              shadows: [
                                Shadow(color: Color(0x995C4300), blurRadius: 3, offset: Offset(0, 3)),
                                Shadow(color: Color(0x88FFFFFF), blurRadius: 2, offset: Offset(-1, -1)),
                              ],
                            ),
                            if (unread > 0)
                              Positioned(
                                right: -5,
                                top: -5,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFE84949),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text('$unread', style: const TextStyle(
                                    color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900,
                                  )),
                                ),
                              ),
                          ]),
                        );
                      },
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                const SizedBox(height: 15),
                Material(
                  color: const Color(0xFFEAF2FC),
                  borderRadius: BorderRadius.circular(18),
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (value) => _openShop(initialQuery: value),
                    style: const TextStyle(color: Color(0xFF20384F), fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'جستجو در محصولات ...',
                      hintStyle: const TextStyle(color: Color(0xFF71869A), fontSize: 13),
                      prefixIcon: IconButton(
                        tooltip: 'جستجو',
                        onPressed: () => _openShop(initialQuery: _search.text),
                        icon: const Icon(Icons.search_rounded,
                          color: Color(0xFF176FA8), size: 27),
                      ),
                      suffixIcon: _search.text.isEmpty ? null : IconButton(
                        onPressed: () { _search.clear(); setState(() {}); },
                        icon: const Icon(Icons.close_rounded)),
                      filled: true,
                      fillColor: const Color(0xFFEAF2FC),
                      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFD5E5FA))),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFD5E5FA))),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFF2786B9), width: 1.5)),
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                Material(
                  color: const Color(0xFF176FA8),
                  borderRadius: BorderRadius.circular(22),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openShop,
                    child: SizedBox(
                      height: 154,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned(
                            left: 0, top: 0, bottom: 0, width: 175,
                            child: Image.asset('assets/iransaghf_promo_banner.webp',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                          ),
                          Positioned(
                            left: 130, top: 0, bottom: 0, width: 105,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [const Color(0x00176FA8), const Color(0xE6174F7C), const Color(0xFF0C3D68)],
                                  stops: const [0, .48, 1],
                                  begin: Alignment.centerLeft, end: Alignment.centerRight)),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(15, 10, 17, 10),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: SizedBox(
                                width: 190,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('کیفیت بالا', textAlign: TextAlign.right,
                                      style: TextStyle(color: Colors.white,
                                        fontSize: 22, height: 1.25, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 2),
                                    const Text('قیمت مناسب', textAlign: TextAlign.right,
                                      style: TextStyle(color: Color(0xFFFFD23F),
                                        fontSize: 25, height: 1.2, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 17, vertical: 9),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFC928),
                                        borderRadius: BorderRadius.circular(24)),
                                      child: const Text('مشاهده محصولات  ❯',
                                        style: TextStyle(color: Color(0xFF123C64),
                                          fontSize: 13, fontWeight: FontWeight.w900)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _homeSectionTitle('دسته‌بندی محصولات', action: 'همه دسته‌ها',
                  onTap: _openShop),
                const SizedBox(height: 10),
                SizedBox(
                  height: 142,
                  child: Row(
                    textDirection: TextDirection.rtl,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < categories.length; index++) ...[
                        Expanded(
                          child: _homeCategoryTile(categories[index], categories[index]),
                        ),
                        if (index != categories.length - 1)
                          const SizedBox(width: 5),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 21),
                _homeSectionTitle('پرفروش‌ترین محصولات', action: 'مشاهده همه',
                  onTap: _openShop),
                const SizedBox(height: 10),
                if (shownProducts.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xFFDCE9F8))),
                    child: Text(
                      bestSellers.isEmpty && _search.text.isEmpty && _main == null
                        ? 'با ثبت سفارش‌ها، محصولات پرفروش اینجا نمایش داده می‌شوند.'
                        : 'محصولی با این مشخصات پیدا نشد.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF71869A), fontSize: 12)),
                  )
                else
                  SizedBox(
                    height: 242,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      itemCount: shownProducts.length.clamp(0, 8).toInt(),
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) =>
                        _dashboardProductCard(shownProducts[index]),
                    ),
                  ),
                const SizedBox(height: 18),
                if (activeOrders.isNotEmpty)
                  Material(
                    color: const Color(0xFFE5F1FF),
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => _selectTab(0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
                        child: Row(
                          children: [
                            const Icon(Icons.local_shipping_rounded,
                              color: Color(0xFF1477B7), size: 55),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('وضعیت سفارش شما',
                                    style: TextStyle(color: Color(0xFF174C7E),
                                      fontSize: 17, fontWeight: FontWeight.w900)),
                                  const SizedBox(height: 4),
                                  Text(activeOrders.first.status.label,
                                    style: const TextStyle(color: Color(0xFF42647F),
                                      fontSize: 13, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 9),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1686C2),
                                      borderRadius: BorderRadius.circular(20)),
                                    child: const Text('مشاهده سفارش‌ها  ❯',
                                      style: TextStyle(color: Colors.white,
                                        fontSize: 12, fontWeight: FontWeight.w800)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _homeSectionTitle(String title, {String? action, VoidCallback? onTap}) {
    return Row(
      children: [
        Container(width: 4, height: 25,
          decoration: BoxDecoration(color: const Color(0xFF1686C2),
            borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 9),
        Expanded(child: Text(title,
          style: const TextStyle(color: Color(0xFF183B5B),
            fontSize: 17, fontWeight: FontWeight.w900))),
        if (action != null)
          TextButton(onPressed: onTap, child: Text(action,
            style: const TextStyle(color: Color(0xFF1686C2),
              fontSize: 11, fontWeight: FontWeight.w700))),
      ],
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
          padding: const EdgeInsets.fromLTRB(3, 8, 3, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD9E8FB)),
            boxShadow: const [BoxShadow(color: Color(0x0D29445A), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: ProductPhoto(category: category, name: title, size: 62),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(title, maxLines: 2, textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF344451), fontSize: 12, height: 1.25, fontWeight: FontWeight.w900)),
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
  final String initialQuery;
  final List<CartLine> cart;
  final void Function(Product) onAdd;
  final void Function(Product, int) onQuantityChanged;
  final VoidCallback onCartChanged;
  final VoidCallback onGoToCart;

  const _ShopCatalogPage({
    this.initialCategory,
    this.initialQuery = '',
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
    _search.text = widget.initialQuery;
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
        color: const Color(0xFFEAF2FC),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFD5E5FA)),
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
          Text('$quantity', style: const TextStyle(color: Color(0xFF174C7E), fontWeight: FontWeight.w900, fontSize: 14)),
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
