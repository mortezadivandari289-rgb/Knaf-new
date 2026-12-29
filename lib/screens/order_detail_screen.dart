import 'package:flutter/material.dart';
import '../models/address.dart';
import '../models/order.dart';
import '../services/order_store.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../utils/jalali_format.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _confirmNoteCtrl = TextEditingController();
  final _internalNoteCtrl = TextEditingController();

  @override
  void dispose() {
    _confirmNoteCtrl.dispose();
    _internalNoteCtrl.dispose();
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
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final order = OrderStore.instance.getById(widget.orderId);
        if (order == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('سفارش')),
            body: const Center(child: Text('سفارش پیدا نشد یا منقضی شده است')),
          );
        }

        final isCustomer = !Session.instance.isSeller;
        final isSeller = Session.instance.isSeller;

        if (isSeller &&
            _internalNoteCtrl.text.isEmpty &&
            (order.internalSellerNote ?? '').isNotEmpty) {
          _internalNoteCtrl.text = order.internalSellerNote!;
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text(order.orderNumber)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  title: Text(isSeller ? order.status.sellerLabel : order.status.label),
                  subtitle: Text(
                    'ثبت: ${formatJalaliDateTime(order.createdAt)}\n'
                    '${order.deliveryType.label}'
                    '${order.deliveryAddressText != null ? ' — ${order.deliveryAddressText}' : ''}',
                  ),
                  isThreeLine: true,
                ),
              ),
              const SizedBox(height: 8),
              ...order.items.map((item) {
                return Card(
                  child: ListTile(
                    title: Text(item.productName),
                    subtitle: Text(
                      'تعداد: ${item.quantity}'
                      '${item.unitPrice != null ? '\nقیمت واحد: ${_formatPrice(item.unitPrice)}' : ''}'
                      '${item.lineTotal != null ? '\nجمع قلم: ${_formatPrice(item.lineTotal)}' : ''}'
                      '${item.readyAt != null ? '\nآماده‌سازی: ${formatJalaliDateTime(item.readyAt!)}' : ''}',
                    ),
                    isThreeLine: true,
                  ),
                );
              }),
              if (order.quotedTotal != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'جمع کل: ${_formatPrice(order.quotedTotal)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              if (order.sellerNote != null && order.sellerNote!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Card(
                  color: AppColors.primaryLight.withOpacity(0.35),
                  child: ListTile(
                    leading: const Icon(Icons.storefront),
                    title: const Text('یادداشت فروشنده'),
                    subtitle: Text(order.sellerNote!),
                  ),
                ),
              ],
              if (order.customerNote != null && order.customerNote!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('یادداشت مشتری'),
                    subtitle: Text(order.customerNote!),
                  ),
                ),
              ],
              if (isSeller) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _internalNoteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'یادداشت داخلی (فقط فروشنده)',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    OrderStore.instance.setInternalNote(
                      order.id,
                      _internalNoteCtrl.text,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('یادداشت داخلی ذخیره شد')),
                    );
                  },
                  child: const Text('ذخیره یادداشت داخلی'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (order.status == OrderStatus.confirmed)
                      ElevatedButton(
                        onPressed: () => OrderStore.instance
                            .updateStatus(order.id, OrderStatus.preparing),
                        child: const Text('شروع آماده‌سازی'),
                      ),
                    if (order.status == OrderStatus.preparing)
                      ElevatedButton(
                        onPressed: () => OrderStore.instance
                            .updateStatus(order.id, OrderStatus.ready),
                        child: const Text('آماده تحویل'),
                      ),
                    if (order.status == OrderStatus.ready)
                      ElevatedButton(
                        onPressed: () => OrderStore.instance
                            .updateStatus(order.id, OrderStatus.delivered),
                        child: const Text('تحویل شد'),
                      ),
                    if (order.status != OrderStatus.cancelled &&
                        order.status != OrderStatus.delivered)
                      OutlinedButton(
                        onPressed: () => OrderStore.instance
                            .updateStatus(order.id, OrderStatus.cancelled),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error),
                        child: const Text('لغو سفارش'),
                      ),
                  ],
                ),
              ],
              if (isCustomer && order.status == OrderStatus.priced) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _confirmNoteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'یادداشت برای فروشنده (اختیاری)',
                    prefixIcon: Icon(Icons.note_alt_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    final note = _confirmNoteCtrl.text.trim();
                    OrderStore.instance.customerConfirm(
                      orderId: order.id,
                      customerNote: note.isEmpty ? null : note,
                    );
                  },
                  child: const Text('تأیید نهایی سفارش'),
                ),
              ],
              if (isCustomer && order.status.customerCanCancel) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  style:
                      OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('لغو سفارش'),
                        content: Text(
                            'آیا از لغو سفارش ${order.orderNumber} مطمئن هستید؟'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('خیر')),
                          ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('بله، لغو شود')),
                        ],
                      ),
                    );
                    if (ok == true) {
                      OrderStore.instance.customerCancel(order.id);
                    }
                  },
                  child: const Text('لغو سفارش'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
