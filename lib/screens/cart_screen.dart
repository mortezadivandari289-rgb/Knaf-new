import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../theme/app_theme.dart';
import '../models/cart_line.dart';
import '../services/order_store.dart';
import '../utils/jalali_format.dart';
import 'orders_screen.dart';
import '../widgets/app_dialogs.dart';

class CartScreen extends StatefulWidget {
  final List<CartLine> cartItems;
  final void Function(int index) onRemove;
  final void Function(int index, int quantity) onQuantityChanged;
  final void Function(int index, DateTime? date) onRequestedAtChanged;
  final VoidCallback? onOrderPlaced;
  const CartScreen({super.key, required this.cartItems, required this.onRemove,
    required this.onQuantityChanged, required this.onRequestedAtChanged, this.onOrderPlaced});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _noteCtrl = TextEditingController();
  @override
  void dispose() { _noteCtrl.dispose(); super.dispose(); }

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

  Future<void> _removeItem(int index) async {\n    final itemName = widget.cartItems[index].product.name;\n    final confirmed = await AppDialogs.confirm(\n      context,\n      title: 'حذف کالا',\n      message: 'کالای «$itemName» از سبد خرید حذف شود؟',\n      confirmText: 'حذف',\n      destructive: true,\n    );\n    if (confirmed && mounted) {\n      widget.onRemove(index);\n      AppDialogs.success(context, 'کالا از سبد خرید حذف شد');\n    }\n  }\n\n  void _submitOrder() {
    if (widget.cartItems.isEmpty) return;
    final note = _noteCtrl.text.trim();
    final order = OrderStore.instance.createOrderFromCart(
      customerId: 'customer_demo', customerName: 'مشتری نمونه',
      cartItems: List<CartLine>.from(widget.cartItems),
      customerNote: note.isEmpty ? null : note,
    );
    _noteCtrl.clear();
    widget.onOrderPlaced?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('سفارش ${order.orderNumber} ثبت شد'), backgroundColor: AppColors.success));
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.cartItems;
    final count = lines.fold<int>(0, (sum, line) => sum + line.quantity);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('سبد خرید')),
      body: lines.isEmpty ? const Center(child: Text('سبد خرید شما خالی است')) : Column(children: [
        Expanded(child: ListView.builder(
          padding: const EdgeInsets.all(12), itemCount: lines.length,
          itemBuilder: (context, index) {
            final line = lines[index];
            final date = line.customerRequestedAt;
            return Card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(line.product.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                  IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.error),
                    onPressed: () => _removeItem(index)),
                ]),
                Text(line.product.code.isEmpty ? line.product.category : '${line.product.code} · ${line.product.category}'),
                Row(children: [
                  const Text('تعداد:'),
                  IconButton(onPressed: () => widget.onQuantityChanged(index, line.quantity - 1),
                    icon: const Icon(Icons.remove_circle_outline)),
                  Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () => widget.onQuantityChanged(index, line.quantity + 1),
                    icon: const Icon(Icons.add_circle_outline)),
                ]),
                OutlinedButton.icon(
                  onPressed: () => _pickDate(index),
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(date == null ? 'تعیین تاریخ موردنیاز دریافت کالا' :
                    'تاریخ موردنیاز: ${formatJalaliDate(date)}'),
                ),
                if (date != null) TextButton(
                  onPressed: () => widget.onRequestedAtChanged(index, null),
                  child: const Text('حذف تاریخ درخواستی')),
              ]),
            ));
          },
        )),
        Container(padding: const EdgeInsets.all(16), color: AppColors.white,
          child: SafeArea(child: Column(children: [
            TextField(controller: _noteCtrl, maxLines: 2,
              decoration: const InputDecoration(labelText: 'یادداشت برای فروشنده (اختیاری)')),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('مجموع تعداد کالاها'), Text('$count عدد', style: const TextStyle(fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 8),
            const Text('قیمت نهایی پس از تأیید فروشنده اعلام می‌شود'),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, height: 50,
              child: ElevatedButton(onPressed: _submitOrder, child: const Text('ثبت سفارش و ارسال به فروشنده'))),
          ])),
        ),
      ]),
    );
  }
}
