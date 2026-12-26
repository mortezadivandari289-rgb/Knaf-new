import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/product.dart';
import '../models/cart_line.dart';
import '../services/product_store.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'orders_screen.dart';
import '../widgets/exit_confirmation_scope.dart';
import '../services/session.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} به سبد اضافه شد'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildProductsPage(),
      CartScreen(
        cartItems: _cart,
        onRemove: (index) => setState(() => _cart.removeAt(index)),
        onQuantityChanged: (index, quantity) => setState(() {
          if (quantity <= 0) { _cart.removeAt(index); }
          else { _cart[index] = _cart[index].copyWith(quantity: quantity); }
        }),
        onRequestedAtChanged: (index, date) => setState(() {
          _cart[index] = _cart[index].copyWith(customerRequestedAt: date, clearRequestedAt: date == null);
        }),
        onOrderPlaced: () => setState(() {
          _cart.clear();
          _currentIndex = 0;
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
              label: Text('${_cart.length}'),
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
    ));
  }

  Widget _buildProductsPage() {
    final store = ProductStore.instance;
    final mains = store.mainCategories;
    final subs = _main == null ? <String>[] : store.subCategoriesOf(_main!);
    final products = store.filtered(main: _main, sub: _sub, query: _search.text);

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
                  const SizedBox(width: 6),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text('${products.length} کالا', style: TextStyle(color: AppColors.grey)),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  child: ListTile(
                    title: Text(product.name),
                    subtitle: Text(
                      '${product.code.isEmpty ? '—' : product.code} · ${product.category} / ${product.subCategory}',
                    ),
                    trailing: ElevatedButton(
                      onPressed: () => _addToCart(product),
                      child: const Text('افزودن'),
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
