import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/thousands_separator_input_formatter.dart';

class SellerConfirmedOrderScreen extends StatelessWidget {
  final String orderId;
  const SellerConfirmedOrderScreen({super.key, required this.orderId});

  String _price(double? value) {
    if (value == null) return '—';
    final raw = value.toStringAsFixed(0);
    final out = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) out.write(',');
      out.write(raw[i]);
    }
    return '${out.toString()} تومان';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final order = OrderStore.instance.getById(orderId);
        if (order == null) {
          return Scaffold(appBar: AppBar(title: const Text('جزئیات سفارش')), body: const Center(child: Text('سفارش یافت نشد')));
        }
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text('سفارش ${order.orderNumber}')),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(order.customerName ?? 'مشتری', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    if ((order.customerPhone ?? '').isNotEmpty) Text(order.customerPhone!),
                    const SizedBox(height: 8),
                    Text('وضعیت: ${order.status.sellerLabel}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF159B68))),
                    Text('مبلغ سفارش: ${_price(order.quotedTotal)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('برای مشاهده و ویرایش هر قلم، ردیف آن را باز کنید.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              ...order.items.map((item) => _SellerOrderItemEditor(
                key: ValueKey('${order.id}-${item.id}-${item.quantity}-${item.unitPrice}-${item.status.name}'),
                orderId: order.id,
                item: item,
                priceFormatter: _price,
              )),
            ],
          ),
        );
      },
    );
  }
}

class _SellerOrderItemEditor extends StatefulWidget {
  final String orderId;
  final OrderItem item;
  final String Function(double?) priceFormatter;
  const _SellerOrderItemEditor({super.key, required this.orderId, required this.item, required this.priceFormatter});

  @override
  State<_SellerOrderItemEditor> createState() => _SellerOrderItemEditorState();
}

class _SellerOrderItemEditorState extends State<_SellerOrderItemEditor> {
  late final TextEditingController _quantity;
  late final TextEditingController _price;
  late final TextEditingController _note;
  late OrderItemStatus _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _quantity = TextEditingController(text: widget.item.quantity.toString());
    _price = TextEditingController(text: widget.item.unitPrice?.toStringAsFixed(0) ?? '');
    _note = TextEditingController(text: widget.item.supplyNote ?? '');
    _status = widget.item.status;
  }

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    _note.dispose();
    super.dispose();
  }

  String _statusLabel(OrderItemStatus value) {
    switch (value) {
      case OrderItemStatus.pending: return 'در انتظار';
      case OrderItemStatus.preparing: return 'در حال آماده‌سازی';
      case OrderItemStatus.ready: return 'آماده تحویل';
      case OrderItemStatus.completed: return 'تحویل شده';
    }
  }

  Future<void> _save() async {
    final quantity = int.tryParse(_quantity.text.trim());
    final price = double.tryParse(_price.text.replaceAll(',', '').trim());
    if (quantity == null || quantity < 1 || (widget.item.supplyMode != ItemSupplyMode.unavailable && (price == null || price < 0))) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعداد و قیمت معتبر وارد کنید.')));
      return;
    }
    setState(() => _saving = true);
    final updated = widget.item.copyWith(
      quantity: quantity,
      unitPrice: price,
      clearUnitPrice: widget.item.supplyMode == ItemSupplyMode.unavailable,
      status: _status,
      supplyNote: _note.text.trim(),
      clearSupplyNote: _note.text.trim().isEmpty,
    );
    final result = OrderStore.instance.sellerUpdateConfirmedItem(orderId: widget.orderId, updatedItem: updated);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result == null ? 'ذخیره تغییرات انجام نشد.' : 'تغییرات این قلم ذخیره شد.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE5EBEF))),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: const Icon(Icons.inventory_2_rounded, color: Color(0xFF159B68), size: 27),
        title: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        subtitle: Text('تعداد: ${item.quantity}  ·  ${widget.priceFormatter(item.lineTotal)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        children: [
          const Divider(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _quantity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تعداد', prefixIcon: Icon(Icons.numbers_rounded), isDense: true))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: _price, keyboardType: TextInputType.number, inputFormatters: [ThousandsSeparatorInputFormatter()], decoration: const InputDecoration(labelText: 'قیمت واحد (تومان)', prefixIcon: Icon(Icons.payments_outlined), isDense: true))),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<OrderItemStatus>(
            value: _status,
            decoration: const InputDecoration(labelText: 'وضعیت این قلم', prefixIcon: Icon(Icons.local_shipping_outlined), isDense: true),
            items: OrderItemStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(_statusLabel(s)))).toList(),
            onChanged: (value) { if (value != null) setState(() => _status = value); },
          ),
          const SizedBox(height: 10),
          TextField(controller: _note, minLines: 1, maxLines: 3, decoration: const InputDecoration(labelText: 'توضیحات قلم برای مشتری', prefixIcon: Icon(Icons.notes_rounded), isDense: true)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
              label: const Text('ذخیره تغییرات این قلم', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}
