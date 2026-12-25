import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/product.dart';
import '../services/order_store.dart';
import 'orders_screen.dart';

class CartScreen extends StatefulWidget {
  final List<Product> cartItems;
  final void Function(int index) onRemove;
  final VoidCallback? onOrderPlaced;

  const CartScreen({
    super.key,
    required this.cartItems,
    required this.onRemove,
    this.onOrderPlaced,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _formatPrice(double price) {
    final str = price.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(',');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  double get _total {
    return widget.cartItems.fold(0.0, (sum, item) => sum + item.price);
  }

  void _submitOrder() {
    if (widget.cartItems.isEmpty) return;
    final note = _noteCtrl.text.trim();
    final order = OrderStore.instance.createOrderFromCart(
      customerId: 'customer_demo',
      customerName: 'مشتری نمونه',
      cartProducts: List.from(widget.cartItems),
      customerNote: note.isEmpty ? null : note,
    );
    _noteCtrl.clear();
    widget.onOrderPlaced?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('سفارش ${order.orderNumber} ثبت شد — منتظر قیمت فروشنده'),
        backgroundColor: AppColors.success,
        action: SnackBarAction(
          label: 'سفارش‌ها',
          textColor: Colors.white,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const OrdersScreen()),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = widget.cartItems;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('سبد خرید')),
      body: cartItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 80, color: AppColors.greyLight),
                  const SizedBox(height: 16),
                  Text(
                    'سبد خرید شما خالی است',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'محصولات مورد نظر خود را اضافه کنید',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.inventory_2_outlined, color: AppColors.primaryDark),
                          ),
                          title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            item.code.isEmpty ? item.category : '${item.code} · ${item.category}',
                            style: TextStyle(color: AppColors.grey, fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.error),
                            onPressed: () => widget.onRemove(index),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        TextField(
                          controller: _noteCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'یادداشت برای فروشنده (اختیاری)',
                            hintText: 'مثلاً آدرس، توضیحات خاص، زمان ترجیحی…',
                            prefixIcon: Icon(Icons.note_alt_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('تعداد اقلام', style: Theme.of(context).textTheme.titleMedium),
                            Text(
                              '${cartItems.length} قلم',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'قیمت نهایی پس از تأیید فروشنده اعلام می‌شود',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.grey),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _submitOrder,
                            child: const Text('ثبت سفارش و ارسال به فروشنده'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
