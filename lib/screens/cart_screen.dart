import 'package:flutter/material.dart';
import '../models/address.dart';
import '../services/address_store.dart';
import '../services/cart_store.dart';
import '../services/order_store.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import 'addresses_screen.dart';
import 'orders_screen.dart';

class CartScreen extends StatefulWidget {
  final VoidCallback? onOrderPlaced;

  const CartScreen({super.key, this.onOrderPlaced});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _noteCtrl = TextEditingController();
  DeliveryType _deliveryType = DeliveryType.delivery;
  String? _selectedAddressId;

  @override
  void initState() {
    super.initState();
    _selectedAddressId = AddressStore.instance.defaultAddress?.id;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _submitOrder() {
    final cart = CartStore.instance.items;
    if (cart.isEmpty) return;

    String? addressText;
    if (_deliveryType == DeliveryType.delivery) {
      final list = AddressStore.instance.addresses;
      if (list.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'لطفاً یک آدرس تحویل اضافه کنید یا تحویل حضوری را انتخاب کنید')),
        );
        return;
      }
      DeliveryAddress? addr;
      for (final a in list) {
        if (a.id == _selectedAddressId) {
          addr = a;
          break;
        }
      }
      addr ??= AddressStore.instance.defaultAddress;
      if (addr == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('آدرس تحویل را انتخاب کنید')),
        );
        return;
      }
      addressText = '${addr.title}: ${addr.fullAddress}';
    }

    final note = _noteCtrl.text.trim();
    final order = OrderStore.instance.createOrderFromCart(
      customerId: Session.instance.userId,
      customerName: Session.instance.displayName,
      cartItems: List.from(cart),
      customerNote: note.isEmpty ? null : note,
      deliveryType: _deliveryType,
      deliveryAddressText: addressText,
    );
    _noteCtrl.clear();
    CartStore.instance.clear();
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
    return AnimatedBuilder(
      animation: Listenable.merge([CartStore.instance, AddressStore.instance]),
      builder: (context, _) {
        final cartItems = CartStore.instance.items;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('سبد خرید')),
          body: cartItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined,
                          size: 80, color: AppColors.greyLight),
                      const SizedBox(height: 16),
                      Text(
                        'سبد خرید شما خالی است',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: AppColors.grey),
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
                              title: Text(item.product.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                item.product.code.isEmpty
                                    ? item.product.category
                                    : '${item.product.code} · ${item.product.category}',
                                style: TextStyle(color: AppColors.grey, fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () => CartStore.instance.setQuantity(
                                      item.product.id,
                                      item.quantity - 1,
                                    ),
                                  ),
                                  Text('${item.quantity}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold, fontSize: 16)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => CartStore.instance.setQuantity(
                                      item.product.id,
                                      item.quantity + 1,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppColors.error),
                                    onPressed: () =>
                                        CartStore.instance.remove(item.product.id),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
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
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('نحوه دریافت',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ChoiceChip(
                                    label: const Text('ارسال به آدرس'),
                                    selected: _deliveryType == DeliveryType.delivery,
                                    onSelected: (_) => setState(
                                        () => _deliveryType = DeliveryType.delivery),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ChoiceChip(
                                    label: const Text('تحویل حضوری'),
                                    selected: _deliveryType == DeliveryType.pickup,
                                    onSelected: (_) => setState(
                                        () => _deliveryType = DeliveryType.pickup),
                                  ),
                                ),
                              ],
                            ),
                            if (_deliveryType == DeliveryType.delivery) ...[
                              const SizedBox(height: 8),
                              if (AddressStore.instance.addresses.isEmpty)
                                TextButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => const AddressesScreen()),
                                    );
                                  },
                                  icon: const Icon(Icons.add_location_alt_outlined),
                                  label: const Text('افزودن آدرس تحویل'),
                                )
                              else
                                DropdownButtonFormField<String>(
                                  value: _selectedAddressId ??
                                      AddressStore.instance.defaultAddress?.id,
                                  decoration: const InputDecoration(
                                    labelText: 'آدرس تحویل',
                                    isDense: true,
                                  ),
                                  items: AddressStore.instance.addresses
                                      .map((a) => DropdownMenuItem(
                                            value: a.id,
                                            child: Text('${a.title} — ${a.fullAddress}',
                                                overflow: TextOverflow.ellipsis),
                                          ))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _selectedAddressId = v),
                                ),
                            ],
                            const SizedBox(height: 8),
                            TextField(
                              controller: _noteCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'یادداشت برای فروشنده (اختیاری)',
                                prefixIcon: Icon(Icons.note_alt_outlined),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${CartStore.instance.totalQuantity} قلم — قیمت نهایی پس از تأیید فروشنده',
                              style: TextStyle(color: AppColors.grey, fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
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
      },
    );
  }
}
