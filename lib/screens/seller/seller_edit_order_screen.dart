import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../../widgets/app_dialogs.dart';

class SellerEditOrderScreen extends StatefulWidget {
  final String orderId;
  const SellerEditOrderScreen({super.key, required this.orderId});

  @override
  State<SellerEditOrderScreen> createState() => _SellerEditOrderScreenState();
}

class _SellerEditOrderScreenState extends State<SellerEditOrderScreen> {
  final Map<String, TextEditingController> _quantityControllers = {};
  final Map<String, DateTime?> _requestedDates = {};
  final Set<String> _removedItems = {};
  final Set<String> _clearedDates = {};
  String? _error;

  Order? get _order => OrderStore.instance.getById(widget.orderId);

  @override
  void initState() {
    super.initState();
    for (final item in _order?.items ?? <OrderItem>[]) {
      _quantityControllers[item.id] = TextEditingController(text: item.quantity.toString());
      _requestedDates[item.id] = item.customerRequestedAt;
    }
  }

  @override
  void dispose() {
    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(OrderItem item) async {
    final current = _requestedDates[item.id] ?? item.customerRequestedAt;
    final now = Jalali.now();
    final currentJalali = current == null ? now : Jalali.fromDateTime(current);
    final initial = currentJalali.toDateTime().isBefore(now.toDateTime()) ? now : currentJalali;
    final picked = await showPersianDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: Jalali.fromDateTime(DateTime.now().add(const Duration(days: 365))),
    );
    if (picked == null) return;
    final date = picked.toDateTime();
    setState(() {
      _requestedDates[item.id] = DateTime(date.year, date.month, date.day);
      _clearedDates.remove(item.id);
    });
  }

  Future<void> _save() async {
    final order = _order;
    if (order == null || order.status != OrderStatus.pendingPrice) return;
    final updatedItems = <OrderItem>[];
    for (final item in order.items) {
      if (_removedItems.contains(item.id)) continue;
      final quantity = int.tryParse(_quantityControllers[item.id]?.text.trim() ?? '');
      if (quantity == null || quantity < 1) {
        setState(() => _error = 'تعداد «${item.productName}» را درست وارد کنید.');
        return;
      }
      updatedItems.add(item.copyWith(
        quantity: quantity,
        customerRequestedAt: _requestedDates[item.id],
        clearCustomerRequestedAt: _clearedDates.contains(item.id),
      ));
    }
    if (updatedItems.isEmpty) {
      setState(() => _error = 'سفارش باید حداقل یک کالا داشته باشد.');
      return;
    }
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'ذخیره تغییرات سفارش',
      message: 'تغییرات سفارش ${order.orderNumber} ذخیره شود؟',
      confirmText: 'ذخیره تغییرات',
    );
    if (!confirmed || !mounted) return;
    final updated = OrderStore.instance.sellerEditPendingOrder(
      orderId: order.id,
      items: updatedItems,
    );
    if (updated != null && mounted) {
      AppDialogs.success(context, 'تغییرات سفارش ذخیره شد');
      Navigator.of(context).pop();
    } else if (mounted) {
      AppDialogs.error(context, 'ویرایش انجام نشد؛ وضعیت سفارش تغییر کرده است.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    if (order == null || order.status != OrderStatus.pendingPrice) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('ویرایش سفارش')),
        body: const Center(child: Text('این سفارش دیگر قابل ویرایش نیست.')),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('ویرایش ${order.orderNumber}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'تعداد و تاریخ موردنیاز هر کالا را اصلاح کنید یا کالای موردنظر را از سفارش حذف کنید.',
            style: TextStyle(fontSize: 13, color: AppColors.grey),
          ),
          const SizedBox(height: 10),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: const TextStyle(color: AppColors.error)),
            ),
          ...order.items.map((item) {
            final removed = _removedItems.contains(item.id);
            final date = _clearedDates.contains(item.id) ? null : (_requestedDates[item.id] ?? item.customerRequestedAt);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w700))),
                        IconButton(
                          tooltip: removed ? 'بازگرداندن کالا' : 'حذف کالا',
                          onPressed: () => setState(() {
                            if (removed) { _removedItems.remove(item.id); } else { _removedItems.add(item.id); }
                          }),
                          icon: Icon(removed ? Icons.undo_rounded : Icons.delete_outline_rounded,
                              color: removed ? AppColors.primary : AppColors.error),
                        ),
                      ],
                    ),
                    if (removed)
                      const Text('این کالا از سفارش حذف خواهد شد.', style: TextStyle(color: AppColors.error, fontSize: 12))
                    else ...[
                      TextField(
                        controller: _quantityControllers[item.id],
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(labelText: 'تعداد', isDense: true),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _pickDate(item),
                        icon: const Icon(Icons.calendar_month_rounded),
                        label: Text(date == null ? 'تاریخ موردنیاز: تعیین نشده' : 'تاریخ موردنیاز: ${formatJalaliDate(date)}'),
                      ),
                      if (date != null)
                        TextButton(
                          onPressed: () => setState(() {
                            _requestedDates[item.id] = null;
                            _clearedDates.add(item.id);
                          }),
                          child: const Text('حذف تاریخ درخواستی'),
                        ),
                    ],
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('ذخیره تغییرات سفارش'),
            ),
          ),
        ],
      ),
    );
  }
}
