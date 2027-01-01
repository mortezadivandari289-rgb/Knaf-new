import 'package:flutter/material.dart';
import '../models/order.dart';
import '../services/order_store.dart';
import '../theme/app_theme.dart';
import '../utils/jalali_format.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatelessWidget {
  final String customerId;
  final bool trackingOnly;

  const OrdersScreen({super.key, this.customerId = 'customer_demo', this.trackingOnly = false});

  String _formatPrice(double? price) {
    if (price == null) return '—';
    final value = price.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var i = 0; i < value.length; i++) {
      if (i > 0 && (value.length - i) % 3 == 0) buffer.write(',');
      buffer.write(value[i]);
    }
    return '${buffer.toString()} تومان';
  }

  Color _statusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pendingPrice:
        return AppColors.warning;
      case OrderStatus.priced:
        return AppColors.info;
      case OrderStatus.confirmed:
      case OrderStatus.preparing:
        return AppColors.primaryDark;
      case OrderStatus.ready:
      case OrderStatus.delivered:
        return AppColors.success;
      case OrderStatus.cancelled:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(trackingOnly ? 'پیگیری سفارش' : 'سفارش‌های من')),
      body: AnimatedBuilder(
        animation: OrderStore.instance,
        builder: (context, _) {
          final orders = OrderStore.instance
              .ordersForCustomer(customerId)
              .where((order) => trackingOnly
                  ? (order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled)
                  : order.status == OrderStatus.delivered)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          if (orders.isEmpty) {
            return Center(child: Text(trackingOnly ? 'سفارش فعالی برای پیگیری ندارید' : 'هنوز سفارشی ندارید'));
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final statusColor = _statusColor(order.status);
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                    splashColor: AppColors.primary.withOpacity(.08),
                    highlightColor: AppColors.primary.withOpacity(.04),
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.asset('assets/icons/my_orders.png', width: 30, height: 30, fit: BoxFit.contain),
                    ),
                    title: Text(
                      'فاکتور شماره ${order.orderNumber}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        '${formatJalaliDate(order.createdAt)}  •  ${order.totalQuantity} عدد کالا',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            order.status.label,
                            style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                      ],
                    ),
                    children: [
                      _InvoiceView(
                        order: order,
                        formatPrice: _formatPrice,
                      ),
                      if (trackingOnly && order.status == OrderStatus.priced)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: SizedBox(width: double.infinity, child: ElevatedButton.icon(
                            icon: const Icon(Icons.fact_check_outlined),
                            label: const Text('بررسی و تأیید سفارش'),
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => OrderDetailScreen(orderId: order.id),
                            )),
                          )),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _InvoiceView extends StatelessWidget {
  final Order order;
  final String Function(double?) formatPrice;

  const _InvoiceView({required this.order, required this.formatPrice});

  @override
  Widget build(BuildContext context) {
    final total = order.quotedTotal;
    const ink = Color(0xFF173047);
    const muted = Color(0xFF63798A);
    const line = Color(0xFFDCE5EA);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD8E5EC)),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: ink, fontSize: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ایران‌سقف', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ink)),
                      Text('صورتحساب سفارش', style: TextStyle(fontSize: 10, color: muted)),
                    ],
                  ),
                ),
                const Icon(Icons.verified_rounded, color: Color(0xFF159A83), size: 25),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: line, height: 1),
            const SizedBox(height: 10),
            _InvoiceInfoRow(label: 'شماره فاکتور', value: order.orderNumber),
            _InvoiceInfoRow(label: 'تاریخ ثبت', value: formatJalaliDate(order.createdAt)),
            if ((order.customerName ?? '').isNotEmpty)
              _InvoiceInfoRow(label: 'نام مشتری', value: order.customerName!),
            if ((order.customerPhone ?? '').isNotEmpty)
              _InvoiceInfoRow(label: 'شماره تماس', value: order.customerPhone!),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF1F5),
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Row(
                children: [
                  Expanded(flex: 5, child: Text('شرح کالا', style: TextStyle(fontWeight: FontWeight.w800, color: ink))),
                  Expanded(flex: 2, child: Text('تعداد', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, color: ink))),
                  Expanded(flex: 3, child: Text('مبلغ', textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.w800, color: ink))),
                ],
              ),
            ),
            ...order.items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w700, color: ink))),
                      Expanded(flex: 2, child: Text(item.quantity.toString(), textAlign: TextAlign.center, style: const TextStyle(color: ink))),
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.supplyMode == ItemSupplyMode.unavailable ? 'ناموجود' : formatPrice(item.lineTotal),
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
                        ),
                      ),
                    ],
                  ),
                  if (item.readyAt != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('زمان آماده‌سازی: ${formatJalaliDateTime(item.readyAt!)}',
                            style: const TextStyle(fontSize: 10, color: muted)),
                      ),
                    ),
                  const Divider(color: line, height: 15),
                ],
              ),
            )),
            if ((order.sellerNote ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('توضیحات فروشنده: ${order.sellerNote}', style: const TextStyle(fontSize: 11, color: muted)),
            ],
            if ((order.customerNote ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('یادداشت مشتری: ${order.customerNote}', style: const TextStyle(fontSize: 11, color: muted)),
            ],
            const SizedBox(height: 10),
            if (total != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F4F2),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: const Color(0xFFB8E3DD)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('مبلغ قابل پرداخت', style: TextStyle(fontWeight: FontWeight.w900, color: ink)),
                    Text(formatPrice(total), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF087F73))),
                  ],
                ),
              ),
              const SizedBox(height: 9),
            ],
            const Center(
              child: Text('با سپاس از اعتماد شما', style: TextStyle(fontSize: 10, color: muted)),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InvoiceInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 86, child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF63798A)))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF173047)))),
        ],
      ),
    );
  }
}
