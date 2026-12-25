import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../login_screen.dart';

class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  int _tab = 0;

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

  Future<void> _openPricing(Order order) async {
    final priceControllers = <TextEditingController>[
      for (final item in order.items)
        TextEditingController(),
    ];
    final noteController = TextEditingController();
    DateTime deliveryDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay deliveryTime = const TimeOfDay(hour: 12, minute: 0);

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'قیمت‌گذاری ${order.orderNumber}',
                      textAlign: TextAlign.center,
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(order.items.length, (i) {
                      final item = order.items[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: priceControllers[i],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: '${item.productName} (قیمت واحد × ${item.quantity})',
                            hintText: 'قیمت هر عدد به تومان',
                            prefixIcon: const Icon(Icons.payments_outlined),
                          ),
                        ),
                      );
                    }),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today),
                      title: Text('روز تحویل: ${DateFormat('yyyy/MM/dd').format(deliveryDate)}'),
                      trailing: const Icon(Icons.edit),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: deliveryDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) setModal(() => deliveryDate = picked);
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.access_time),
                      title: Text('ساعت تحویل: ${deliveryTime.format(ctx)}'),
                      trailing: const Icon(Icons.edit),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: deliveryTime,
                        );
                        if (picked != null) setModal(() => deliveryTime = picked);
                      },
                    ),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'یادداشت برای مشتری (اختیاری)',
                        prefixIcon: Icon(Icons.note_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('تأیید و ارسال به مشتری'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('انصراف'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (ok == true) {
      final priced = <OrderItem>[];
      for (var i = 0; i < order.items.length; i++) {
        final unit = double.tryParse(priceControllers[i].text.replaceAll(',', ''));
        if (unit == null || unit <= 0) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('قیمت معتبر برای «${order.items[i].productName}» وارد کنید'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }
        priced.add(order.items[i].copyWith(unitPrice: unit));
      }

      final deliveryAt = DateTime(
        deliveryDate.year,
        deliveryDate.month,
        deliveryDate.day,
        deliveryTime.hour,
        deliveryTime.minute,
      );

      OrderStore.instance.sellerQuote(
        orderId: order.id,
        pricedItems: priced,
        deliveryAt: deliveryAt,
        sellerNote: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
        sellerId: 'seller_demo',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('پنل فروشنده'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: OrderStore.instance,
        builder: (context, _) {
          final all = OrderStore.instance.ordersForSeller();
          final pending = all.where((o) => o.status == OrderStatus.pendingPrice).toList();
          final waiting = all.where((o) => o.status == OrderStatus.priced).toList();
          final active = all
              .where((o) =>
                  o.status == OrderStatus.confirmed ||
                  o.status == OrderStatus.preparing ||
                  o.status == OrderStatus.ready)
              .toList();
          final lists = [pending, waiting, active];
          final titles = ['نیاز به قیمت', 'منتظر مشتری', 'فعال'];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Row(
                  children: List.generate(3, (i) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text('${titles[i]} (${lists[i].length})'),
                          selected: _tab == i,
                          onSelected: (_) => setState(() => _tab = i),
                          selectedColor: AppColors.primaryLight,
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: lists[_tab].isEmpty
                    ? const Center(child: Text('موردی نیست'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: lists[_tab].length,
                        itemBuilder: (context, index) {
                          final order = lists[_tab][index];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              title: Text(order.orderNumber, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '${order.customerName ?? 'مشتری'} · ${order.totalQuantity} قلم\n'
                                '${order.status.sellerLabel}'
                                '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}'
                                '${order.deliveryAt != null ? '\nتحویل: ${DateFormat('yyyy/MM/dd HH:mm').format(order.deliveryAt!)}' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: order.status == OrderStatus.pendingPrice
                                  ? ElevatedButton(
                                      onPressed: () => _openPricing(order),
                                      child: const Text('قیمت'),
                                    )
                                  : order.status == OrderStatus.confirmed
                                      ? TextButton(
                                          onPressed: () => OrderStore.instance
                                              .updateStatus(order.id, OrderStatus.preparing),
                                          child: const Text('شروع'),
                                        )
                                      : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
