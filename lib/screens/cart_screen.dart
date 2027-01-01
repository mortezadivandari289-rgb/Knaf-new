import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../theme/app_theme.dart';
import '../models/cart_line.dart';
import '../models/order.dart';
import '../models/address.dart';
import '../services/address_store.dart';
import 'addresses_screen.dart';
import '../services/order_store.dart';
import '../services/session.dart';
import '../utils/jalali_format.dart';
import 'order_detail_screen.dart';
import '../widgets/app_dialogs.dart';

class CartScreen extends StatefulWidget {
  final String customerId;
  final List<CartLine> cartItems;
  final void Function(int index) onRemove;
  final void Function(int index, int quantity) onQuantityChanged;
  final void Function(int index, DateTime? date) onRequestedAtChanged;
  final VoidCallback? onOrderPlaced;
  final VoidCallback? onAddMoreProducts;

  const CartScreen({
    super.key,
    required this.customerId,
    required this.cartItems,
    required this.onRemove,
    required this.onQuantityChanged,
    required this.onRequestedAtChanged,
    this.onOrderPlaced,
    this.onAddMoreProducts,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

Widget _cartProductFallback(String category) {
  final asset = switch (category) {
    'سقف' => 'assets/category_roof.webp',
    'ابزارآلات' => 'assets/category_tools.webp',
    'پیچ' => 'assets/category_screws.webp',
    'میخ' => 'assets/category_nails.webp',
    'دیوارپوش' => 'assets/category_wallcover.webp',
    _ => null,
  };
  if (asset == null) {
    return Container(
      color: const Color(0xFF17364F),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: Color(0xFF78B8C5), size: 30),
    );
  }
  return Image.asset(asset, fit: BoxFit.contain);
}

class _CartScreenState extends State<CartScreen> {
  DeliveryType _deliveryType = DeliveryType.delivery;
  String? _selectedAddressId;
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(int index) async {
    final current = widget.cartItems[index].customerRequestedAt;
    final now = Jalali.now();
    final selected = await showPersianDatePicker(
      context: context,
      initialDate: current == null ? now : Jalali.fromDateTime(current),
      firstDate: now,
      lastDate: Jalali.fromDateTime(DateTime.now().add(const Duration(days: 365))),
    );
    if (selected == null) return;
    final date = selected.toDateTime();
    widget.onRequestedAtChanged(index, DateTime(date.year, date.month, date.day));
  }

  Future<void> _removeItem(int index) async {
    final itemName = widget.cartItems[index].product.name;
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'حذف کالا',
      message: 'کالای «$itemName» از سبد خرید حذف شود؟',
      confirmText: 'حذف',
      destructive: true,
    );
    if (confirmed && mounted) {
      widget.onRemove(index);
      AppDialogs.success(context, 'کالا از سبد خرید حذف شد');
    }
  }

  Future<void> _addAddressInline() async {
    final title = TextEditingController();
    final fullAddress = TextEditingController();
    final phone = TextEditingController();
    var makeDefault = AddressStore.instance.addresses.isEmpty;
    final created = await showDialog<DeliveryAddress>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setLocal) => AlertDialog(
        title: const Text('افزودن آدرس جدید'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان آدرس *', hintText: 'مثلاً منزل یا محل کار')),
          TextField(controller: fullAddress, maxLines: 3, decoration: const InputDecoration(labelText: 'آدرس کامل *')),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'تلفن (اختیاری)')),
          CheckboxListTile(contentPadding: EdgeInsets.zero, title: const Text('ثبت به‌عنوان آدرس پیش‌فرض'), value: makeDefault, onChanged: (v) => setLocal(() => makeDefault = v ?? false)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
          ElevatedButton(onPressed: () {
            if (title.text.trim().isEmpty || fullAddress.text.trim().isEmpty) {
              ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('عنوان و آدرس کامل الزامی است.')));
              return;
            }
            Navigator.pop(dialogContext, DeliveryAddress(
              id: 'addr_${DateTime.now().microsecondsSinceEpoch}', title: title.text.trim(),
              fullAddress: fullAddress.text.trim(), phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
              isDefault: makeDefault,
            ));
          }, child: const Text('ذخیره آدرس')),
        ],
      )),
    );
    title.dispose(); fullAddress.dispose(); phone.dispose();
    if (created == null || !mounted) return;
    await AddressStore.instance.add(created);
    if (!mounted) return;
    setState(() => _selectedAddressId = created.id);
  }

  void _submitOrder() {
    if (widget.cartItems.isEmpty) return;
    final addresses = AddressStore.instance.addresses;
    DeliveryAddress? selectedAddress;
    final targetAddressId = _selectedAddressId ?? AddressStore.instance.defaultAddress?.id;
    for (final address in addresses) {
      if (address.id == targetAddressId) {
        selectedAddress = address;
        break;
      }
    }
    if (_deliveryType == DeliveryType.delivery && selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برای ارسال سفارش، ابتدا آدرس تحویل را انتخاب کنید.')),
      );
      return;
    }
    final note = _noteCtrl.text.trim();
    final session = Session.instance;
    final order = OrderStore.instance.createOrderFromCart(
      customerId: session.localUserKey.isEmpty ? 'customer_demo' : session.localUserKey,
      customerName: session.customerLabel,
      customerPhone: session.phone.isEmpty ? null : session.phone,
      customerCompany: session.companyName.isEmpty ? null : session.companyName,
      cartItems: List<CartLine>.from(widget.cartItems),
      customerNote: note.isEmpty ? null : note,
      deliveryType: _deliveryType,
      deliveryAddressText: _deliveryType == DeliveryType.delivery ? selectedAddress?.fullAddress : null,
      deliveryAddressTitle: _deliveryType == DeliveryType.delivery ? selectedAddress?.title : null,
    );
    _noteCtrl.clear();
    widget.onOrderPlaced?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('سفارش ${order.orderNumber} ثبت شد — تا تأیید نهایی در سبد خرید می‌ماند'),
        backgroundColor: AppColors.success,
        action: SnackBarAction(
          label: 'مشاهده',
          textColor: Colors.white,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
            );
          },
        ),
      ),
    );
  }

  Widget _pendingOrderCard(Order order) {
    final isPriced = order.status == OrderStatus.priced;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
        ),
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
                    isPriced ? 'منتظر تأیید شما' : 'منتظر قیمت فروشنده',
                    style: TextStyle(
                      color: isPriced ? AppColors.info : AppColors.warning,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text('${order.totalQuantity} قلم کالا'),
              if (order.quotedTotal != null)
                Text(
                  'جمع اعلام‌شده: ${order.quotedTotal!.toStringAsFixed(0)} تومان',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              const SizedBox(height: 6),
              Text(
                'برای مشاهده جزئیات و تأیید نهایی، سفارش را باز کنید.',
                style: TextStyle(color: AppColors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final pendingOrders = OrderStore.instance
            .ordersForCustomer(widget.customerId)
            .where((order) =>
                order.status != OrderStatus.delivered &&
                order.status != OrderStatus.cancelled)
            .toList();
        final cartItems = widget.cartItems;
        final count = cartItems.length;
        final isEmpty = cartItems.isEmpty && pendingOrders.isEmpty;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('سبد خرید')),
          body: isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('سبد خرید خالی است'),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(onPressed: widget.onAddMoreProducts, icon: const Icon(Icons.add_shopping_cart_rounded), label: const Text('افزودن کالا')),
                ]))
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(
                      onPressed: widget.onAddMoreProducts,
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      label: const Text('افزودن قلم کالای دیگر'),
                    )),
                    if (pendingOrders.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          'سفارش‌های فعال (تا زمان تحویل)',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                      ),
                      ...pendingOrders.map(_pendingOrderCard),
                    ],
                    if (cartItems.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.only(top: 8, bottom: 10),
                        child: Text(
                          'کالاهای انتخاب‌شده',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                      ),
                      ...List.generate(cartItems.length, (index) {
                        final line = cartItems[index];
                        final date = line.customerRequestedAt;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(13),
                                      child: SizedBox(
                                        width: 88,
                                        height: 88,
                                        child: line.product.imageUrl.isNotEmpty
                                            ? Image.network(
                                                line.product.imageUrl,
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) => _cartProductFallback(line.product.category),
                                              )
                                            : _cartProductFallback(line.product.category),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              line.product.name,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              line.product.code.isEmpty
                                                  ? line.product.category
                                                  : '${line.product.code} · ${line.product.category}',
                                              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                            ),
                                            const SizedBox(height: 5),
                                            const Text(
                                              'قیمت پس از اعلام فروشنده',
                                              style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف کالا',
                                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                      onPressed: () => _removeItem(index),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    const Text('تعداد:'),
                                    IconButton(
                                      onPressed: () => widget.onQuantityChanged(index, line.quantity - 1),
                                      icon: const Icon(Icons.remove_circle_outline),
                                    ),
                                    Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    IconButton(
                                      onPressed: () => widget.onQuantityChanged(index, line.quantity + 1),
                                      icon: const Icon(Icons.add_circle_outline),
                                    ),
                                  ],
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _pickDate(index),
                                  icon: const Icon(Icons.event_available_outlined),
                                  label: Text(date == null
                                      ? 'تعیین تاریخ موردنیاز دریافت کالا'
                                      : 'تاریخ موردنیاز: ${formatJalaliDate(date)}'),
                                ),
                                if (date != null)
                                  TextButton(
                                    onPressed: () => widget.onRequestedAtChanged(index, null),
                                    child: const Text('حذف تاریخ درخواستی'),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Column(
                            children: [
                              DropdownButtonFormField<DeliveryType>(
                                value: _deliveryType,
                                decoration: const InputDecoration(
                                  labelText: 'روش دریافت سفارش',
                                  prefixIcon: Icon(Icons.local_shipping_outlined),
                                ),
                                items: const [
                                  DropdownMenuItem(value: DeliveryType.delivery, child: Text('ارسال به آدرس')),
                                  DropdownMenuItem(value: DeliveryType.pickup, child: Text('تحویل حضوری')),
                                ],
                                onChanged: (value) => setState(() {
                                  _deliveryType = value ?? DeliveryType.delivery;
                                }),
                              ),
                              if (_deliveryType == DeliveryType.delivery) ...[
                                const SizedBox(height: 8),
                                if (AddressStore.instance.addresses.isEmpty)
                                  TextButton.icon(
                                    onPressed: () async {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => const AddressesScreen()),
                                      );
                                      if (mounted) setState(() {});
                                    },
                                    icon: const Icon(Icons.add_location_alt_outlined),
                                    label: const Text('افزودن آدرس تحویل'),
                                  )
                                else
                                  DropdownButtonFormField<String>(
                                    value: _selectedAddressId ?? AddressStore.instance.defaultAddress?.id,
                                    decoration: const InputDecoration(
                                      labelText: 'آدرس تحویل',
                                      prefixIcon: Icon(Icons.location_on_outlined),
                                    ),
                                    items: AddressStore.instance.addresses.map((a) =>
                                      DropdownMenuItem(value: a.id, child: Text(a.title, overflow: TextOverflow.ellipsis))).toList(),
                                    onChanged: (value) => setState(() => _selectedAddressId = value),
                                  ),
                                TextButton.icon(
                                  onPressed: _addAddressInline,
                                  icon: const Icon(Icons.add_location_alt_outlined),
                                  label: const Text('افزودن آدرس جدید'),
                                ),
                              ],
                              const SizedBox(height: 8),
                              TextField(
                                controller: _noteCtrl,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  labelText: 'یادداشت برای فروشنده (اختیاری)',
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('تعداد اقلام متفاوت'),
                                  Text('$count قلم',
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text('قیمت نهایی پس از تأیید فروشنده اعلام می‌شود'),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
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
                  ],
                ),
        );
      },
    );
  }
}
