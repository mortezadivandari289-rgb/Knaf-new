import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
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
    final priceControllers = List.generate(
      order.items.length,
      (_) => TextEditingController(),
    );
    // پیش‌فرض: همه اقلام همان روز آماده‌اند
    final lateFlags = List<bool>.filled(order.items.length, false);
    final lateAts = List<DateTime?>.filled(order.items.length, null);
    final noteController = TextEditingController();
    TimeOfDay orderTime = const TimeOfDay(hour: 12, minute: 0);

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
                left: 16,
                right: 16,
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
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),

                    // ساعت تحویل کل سفارش (پیش‌فرض: امروز)
                    Card(
                      color: AppColors.primaryLight.withOpacity(0.35),
                      child: ListTile(
                        leading: const Icon(Icons.access_time),
                        title: const Text('ساعت آماده‌سازی سفارش (امروز)'),
                        subtitle: Text(
                          '${orderTime.hour.toString().padLeft(2, '0')}:${orderTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        trailing: const Icon(Icons.edit),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: orderTime,
                            builder: (context, child) {
                              return MediaQuery(
                                data: MediaQuery.of(context)
                                    .copyWith(alwaysUse24HourFormat: true),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null) setModal(() => orderTime = picked);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'قیمت هر قلم را وارد کنید. فقط اگر قلمی در انبار نیست، «آماده نیست» را بزنید.',
                      style: TextStyle(color: AppColors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 8),

                    ...List.generate(order.items.length, (i) {
                      final item = order.items[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '${item.productName} × ${item.quantity}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: priceControllers[i],
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'قیمت واحد (تومان)',
                                  prefixIcon: Icon(Icons.payments_outlined),
                                  isDense: true,
                                ),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('این قلم الان در انبار نیست'),
                                subtitle: const Text('تاریخ آماده‌سازی جدا مشخص شود'),
                                value: lateFlags[i],
                                onChanged: (v) => setModal(() => lateFlags[i] = v),
                              ),
                              if (lateFlags[i])
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.calendar_month),
                                  label: Text(
                                    lateAts[i] == null
                                        ? 'انتخاب تاریخ و ساعت آماده‌سازی'
                                        : formatJalaliDateTime(lateAts[i]!),
                                  ),
                                  onPressed: () async {
                                    final now = Jalali.now();
                                    final last = Jalali.fromDateTime(
                                      DateTime.now().add(const Duration(days: 365)),
                                    );
                                    final pickedDate = await showPersianDatePicker(
                                      context: ctx,
                                      initialDate: now,
                                      firstDate: now,
                                      lastDate: last,
                                    );
                                    if (pickedDate == null) return;
                                    if (!ctx.mounted) return;
                                    final pickedTime = await showTimePicker(
                                      context: ctx,
                                      initialTime: const TimeOfDay(hour: 10, minute: 0),
                                      builder: (context, child) {
                                        return MediaQuery(
                                          data: MediaQuery.of(context)
                                              .copyWith(alwaysUse24HourFormat: true),
                                          child: child!,
                                        );
                                      },
                                    );
                                    final time =
                                        pickedTime ?? const TimeOfDay(hour: 10, minute: 0);
                                    final g = pickedDate.toDateTime();
                                    setModal(() {
                                      lateAts[i] = DateTime(
                                        g.year,
                                        g.month,
                                        g.day,
                                        time.hour,
                                        time.minute,
                                      );
                                    });
                                  },
                                ),
                            ],
                          ),
                        ),
                      );
                    }),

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

    if (ok != true) return;

    final today = DateTime.now();
    final defaultReady = DateTime(
      today.year,
      today.month,
      today.day,
      orderTime.hour,
      orderTime.minute,
    );

    final priced = <OrderItem>[];
    for (var i = 0; i < order.items.length; i++) {
      final unit = double.tryParse(priceControllers[i].text.replaceAll(',', ''));
      if (unit == null || unit <= 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('قیمت معتبر برای «${order.items[i].productName}»'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }
      if (lateFlags[i] && lateAts[i] == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تاریخ آماده‌سازی «${order.items[i].productName}» را مشخص کنید'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }
      priced.add(order.items[i].copyWith(
        unitPrice: unit,
        readyAt: lateFlags[i] ? lateAts[i] : defaultReady,
      ));
    }

    OrderStore.instance.sellerQuote(
      orderId: order.id,
      pricedItems: priced,
      sellerNote: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
      sellerId: 'seller_demo',
    );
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
              Session.instance.logout();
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
                          final latest = order.latestReadyAt;
                          return Card(
                            child: ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              title: Text(order.orderNumber,
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '${order.customerName ?? 'مشتری'} · ${order.totalQuantity} قلم\n'
                                '${order.status.sellerLabel}'
                                '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}'
                                '${latest != null ? '\nآماده‌سازی: ${formatJalaliDateTime(latest)}' : ''}',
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
