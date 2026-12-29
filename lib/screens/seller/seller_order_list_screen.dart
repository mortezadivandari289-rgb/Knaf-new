import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../order_detail_screen.dart';
import 'seller_pricing_screen.dart';

enum SellerOrderBucket { pendingPrice, waitingCustomer, active, cancelled, all }

class SellerOrderListScreen extends StatefulWidget {
  final SellerOrderBucket bucket;
  final String title;

  const SellerOrderListScreen({
    super.key,
    required this.bucket,
    required this.title,
  });

  @override
  State<SellerOrderListScreen> createState() => _SellerOrderListScreenState();
}

class _SellerOrderListScreenState extends State<SellerOrderListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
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

  List<Order> _filter(List<Order> all) {
    switch (widget.bucket) {
      case SellerOrderBucket.pendingPrice:
        return all.where((o) => o.status == OrderStatus.pendingPrice).toList();
      case SellerOrderBucket.waitingCustomer:
        return all.where((o) => o.status == OrderStatus.priced).toList();
      case SellerOrderBucket.active:
        return all
            .where((o) =>
                o.status == OrderStatus.confirmed ||
                o.status == OrderStatus.preparing ||
                o.status == OrderStatus.ready)
            .toList();
      case SellerOrderBucket.cancelled:
        return all
            .where((o) =>
                o.status == OrderStatus.cancelled ||
                o.status == OrderStatus.delivered)
            .toList();
      case SellerOrderBucket.all:
        return all;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(widget.title)),
      body: AnimatedBuilder(
        animation: OrderStore.instance,
        builder: (context, _) {
          final all = OrderStore.instance.ordersForSeller(query: _search.text);
          final list = _filter(all);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    hintText: 'جستجوی شماره سفارش، نام مشتری…',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('موردی نیست'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final order = list[index];
                          final latest = order.latestReadyAt;
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              title: Text(order.orderNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '${order.customerName ?? 'مشتری'} · ${order.totalQuantity} قلم\n'
                                '${order.status.sellerLabel}'
                                '${order.quotedTotal != null ? ' · ${_formatPrice(order.quotedTotal)}' : ''}'
                                '${latest != null ? '\nآماده‌سازی: ${formatJalaliDateTime(latest)}' : ''}'
                                '${order.internalSellerNote != null && order.internalSellerNote!.isNotEmpty ? '\nیادداشت داخلی: ${order.internalSellerNote}' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: order.status == OrderStatus.pendingPrice
                                  ? ElevatedButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => SellerPricingScreen(
                                                orderId: order.id),
                                          ),
                                        );
                                      },
                                      child: const Text('قیمت'),
                                    )
                                  : const Icon(Icons.chevron_left),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        OrderDetailScreen(orderId: order.id),
                                  ),
                                );
                              },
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
