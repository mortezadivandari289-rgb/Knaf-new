import 'package:flutter/material.dart';
import '../models/order.dart';
import '../services/order_store.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../utils/jalali_format.dart';
import '../widgets/app_dialogs.dart';
import 'seller/seller_pricing_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _confirmNoteCtrl = TextEditingController();
  final Map<String, OrderItemStatus> _pendingItemStatuses = {};

  @override
  void dispose() {
    _confirmNoteCtrl.dispose();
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

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text(order.orderNumber)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  title: Text(order.status.label),
                  subtitle: Text('ثبت: ${formatJalaliDateTime(order.createdAt)}'),
                ),
              ),
              if (!isCustomer && order.status == OrderStatus.pendingPrice) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.price_change_outlined),
                    label: const Text('قیمت‌گذاری و ارسال به مشتری'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SellerPricingScreen(orderId: order.id),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              ...order.items.map((item) {
                final selectedStatus = _pendingItemStatuses[item.id] ?? item.status;
                final statusLabel = switch (item.status) {
                  OrderItemStatus.pending => 'در انتظار آماده‌سازی',
                  OrderItemStatus.preparing => 'در حال آماده‌سازی',
                  OrderItemStatus.ready => 'آماده شده',
                  OrderItemStatus.completed => 'تکمیل شده',
                };
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.productName),
                          subtitle: Text(
                            'تعداد: ${item.quantity} · وضعیت: $statusLabel'
                            '\nتأمین: ${item.supplyMode.customerLabel}'
                            '${item.supplyNote != null && item.supplyNote!.isNotEmpty ? '\n${item.supplyNote}' : ''}'
                            '${item.unitPrice != null ? '\nقیمت واحد: ${_formatPrice(item.unitPrice)}' : ''}'
                            '${item.lineTotal != null ? '\nجمع قلم: ${_formatPrice(item.lineTotal)}' : ''}'
                            '${item.readyAt != null ? '\nآماده‌سازی: ${item.supplyMode == ItemSupplyMode.delayed ? formatJalaliDate(item.readyAt!) : formatJalaliDateTime(item.readyAt!)}' : ''}',
                          ),
                          isThreeLine: true,
                        ),
                        if (!isCustomer && order.status != OrderStatus.pendingPrice &&
                            order.status != OrderStatus.priced) ...[
                          DropdownButtonFormField<OrderItemStatus>(
                            value: selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'وضعیت این کالا',
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(value: OrderItemStatus.pending, child: Text('در انتظار آماده‌سازی')),
                              DropdownMenuItem(value: OrderItemStatus.preparing, child: Text('در حال آماده‌سازی')),
                              DropdownMenuItem(value: OrderItemStatus.ready, child: Text('آماده شده')),
                              DropdownMenuItem(value: OrderItemStatus.completed, child: Text('تکمیل شده')),
                            ],
                            onChanged: (value) {
                              if (value != null) setState(() => _pendingItemStatuses[item.id] = value);
                            },
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: selectedStatus == item.status ? null : () {
                              final updated = OrderStore.instance.updateItemStatus(
                                orderId: order.id,
                                itemId: item.id,
                                status: selectedStatus,
                              );
                              if (updated != null) {
                                setState(() => _pendingItemStatuses.remove(item.id));
                                AppDialogs.success(context, 'وضعیت «${item.productName}» ثبت شد');
                              } else {
                                AppDialogs.error(context, 'ثبت وضعیت کالا ناموفق بود');
                              }
                            },
                            child: const Text('ثبت و ارسال برای مشتری'),
                          ),
                        ],
                      ],
                    ),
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
              if (isCustomer && order.status == OrderStatus.priced) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _confirmNoteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'یادداشت برای فروشنده (اختیاری)',
                    hintText: 'توضیح بیشتر هنگام تأیید نهایی…',
                    prefixIcon: Icon(Icons.note_alt_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    final confirmed = await AppDialogs.confirm(
                      context,
                      title: 'تأیید نهایی سفارش',
                      message: 'آیا قیمت‌ها و جزئیات سفارش را تأیید می‌کنید؟',
                      confirmText: 'تأیید سفارش',
                    );
                    if (!confirmed || !mounted) return;
                    final note = _confirmNoteCtrl.text.trim();
                    final updated = OrderStore.instance.customerConfirm(
                      orderId: order.id,
                      customerNote: note.isEmpty ? null : note,
                    );
                    if (updated != null && mounted) {
                      AppDialogs.success(context, 'سفارش تأیید شد');
                    } else if (mounted) {
                      AppDialogs.error(context, 'تأیید سفارش انجام نشد؛ دوباره تلاش کنید');
                    }
                  },
                  child: const Text('تأیید نهایی سفارش'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
