import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../../utils/phone_format.dart';
import '../order_detail_screen.dart';

enum _CustPeriod { today, week, month, all, custom }

class SellerCustomersScreen extends StatefulWidget {
  final bool embedded;
  const SellerCustomersScreen({super.key, this.embedded = false});

  @override
  State<SellerCustomersScreen> createState() => _SellerCustomersScreenState();
}

class _SellerCustomersScreenState extends State<SellerCustomersScreen> {
  _CustPeriod _period = _CustPeriod.month;
  DateTime? _customStart;
  DateTime? _customEnd;
  String _query = '';

  DateTime get _start {
    final now = DateTime.now();
    switch (_period) {
      case _CustPeriod.today:
        return DateTime(now.year, now.month, now.day);
      case _CustPeriod.week:
        return now.subtract(Duration(days: (now.weekday + 1) % 7));
      case _CustPeriod.month:
        return DateTime(now.year, now.month, 1);
      case _CustPeriod.all:
        return DateTime(2000, 1, 1);
      case _CustPeriod.custom:
        return _customStart ?? DateTime(now.year, now.month, 1);
    }
  }

  DateTime get _end {
    if (_period == _CustPeriod.custom && _customEnd != null) {
      return DateTime(_customEnd!.year, _customEnd!.month, _customEnd!.day, 23, 59, 59);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  Future<void> _pickRange() async {
    final start = await showPersianDatePicker(
      context: context,
      initialDate: Jalali.fromDateTime(_customStart ?? DateTime.now()),
      firstDate: Jalali(1390, 1, 1),
      lastDate: Jalali.now(),
    );
    if (start == null || !mounted) return;
    final end = await showPersianDatePicker(
      context: context,
      initialDate: Jalali.fromDateTime(_customEnd ?? DateTime.now()),
      firstDate: start,
      lastDate: Jalali.now(),
    );
    if (end == null || !mounted) return;
    setState(() {
      _period = _CustPeriod.custom;
      _customStart = start.toDateTime();
      _customEnd = end.toDateTime();
    });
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
    final body = AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final all = OrderStore.instance.ordersForSeller();
        final inRange = all.where((o) {
          return !o.createdAt.isBefore(_start) && !o.createdAt.isAfter(_end);
        }).toList();

        final Map<String, _CustomerAgg> map = {};
        for (final o in all) {
          final key = (o.customerPhone != null && o.customerPhone!.isNotEmpty)
              ? PhoneFormat.normalize(o.customerPhone!)
              : o.customerId;
          final agg = map.putIfAbsent(
            key,
            () => _CustomerAgg(
              key: key,
              name: o.customerName,
              phone: o.customerPhone,
              company: o.customerCompany,
            ),
          );
          agg.touch(o);
        }

        for (final o in inRange) {
          final key = (o.customerPhone != null && o.customerPhone!.isNotEmpty)
              ? PhoneFormat.normalize(o.customerPhone!)
              : o.customerId;
          map[key]?.addPeriodOrder(o);
        }

        var list = map.values.toList()
          ..sort((a, b) => b.periodTotal.compareTo(a.periodTotal));

        final q = _query.trim().toLowerCase();
        if (q.isNotEmpty) {
          list = list.where((c) {
            return (c.name ?? '').toLowerCase().contains(q) ||
                (c.phone ?? '').contains(q) ||
                (c.company ?? '').toLowerCase().contains(q);
          }).toList();
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'جستجوی نام، موبایل یا شرکت',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  for (final e in [
                    (_CustPeriod.today, 'امروز'),
                    (_CustPeriod.week, 'هفته'),
                    (_CustPeriod.month, 'ماه'),
                    (_CustPeriod.all, 'همه'),
                    (_CustPeriod.custom, 'بازه دلخواه'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: Text(e.\$2),
                        selected: _period == e.\$1,
                        onSelected: (_) {
                          if (e.\$1 == _CustPeriod.custom) {
                            _pickRange();
                          } else {
                            setState(() => _period = e.\$1);
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            if (_period == _CustPeriod.custom && _customStart != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${formatJalaliDate(_customStart!)} تا ${formatJalaliDate(_customEnd ?? _customStart!)}',
                  style: TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('مشتری‌ای یافت نشد'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final c = list[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            title: Text(c.displayName, style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text(
                              [
                                if (c.phone != null && c.phone!.isNotEmpty) PhoneFormat.display(c.phone!),
                                if (c.company != null && c.company!.isNotEmpty) c.company!,
                                '${c.periodOrderCount} سفارش در بازه · جمع ${_formatPrice(c.periodTotal)}',
                                'کل سفارش‌ها: ${c.totalOrders}',
                              ].join('\n'),
                              style: const TextStyle(height: 1.45, fontSize: 13),
                            ),
                            isThreeLine: true,
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => _CustomerDetailPage(
                                    agg: c,
                                    periodStart: _start,
                                    periodEnd: _end,
                                  ),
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
    );

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('مشتریان')),
      body: body,
    );
  }
}

class _CustomerAgg {
  final String key;
  String? name;
  String? phone;
  String? company;
  int totalOrders = 0;
  int periodOrderCount = 0;
  double periodTotal = 0;
  final List<Order> periodOrders = [];
  final List<Order> allOrders = [];

  _CustomerAgg({required this.key, this.name, this.phone, this.company});

  String get displayName {
    if (name != null && name!.trim().isNotEmpty && name != phone) return name!;
    if (company != null && company!.trim().isNotEmpty) return company!;
    if (phone != null && phone!.isNotEmpty) return PhoneFormat.display(phone!);
    return 'مشتری';
  }

  void touch(Order o) {
    totalOrders++;
    allOrders.add(o);
    if ((name == null || name!.isEmpty) && o.customerName != null) name = o.customerName;
    if ((phone == null || phone!.isEmpty) && o.customerPhone != null) phone = o.customerPhone;
    if ((company == null || company!.isEmpty) && o.customerCompany != null) company = o.customerCompany;
  }

  void addPeriodOrder(Order o) {
    periodOrderCount++;
    periodOrders.add(o);
    if (o.quotedTotal != null) periodTotal += o.quotedTotal!;
  }
}

class _CustomerDetailPage extends StatelessWidget {
  final _CustomerAgg agg;
  final DateTime periodStart;
  final DateTime periodEnd;

  const _CustomerDetailPage({
    required this.agg,
    required this.periodStart,
    required this.periodEnd,
  });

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
    final orders = List<Order>.from(agg.periodOrders)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(agg.displayName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(agg.displayName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  const SizedBox(height: 8),
                  if (agg.phone != null && agg.phone!.isNotEmpty)
                    Text('موبایل: ${PhoneFormat.display(agg.phone!)}'),
                  if (agg.company != null && agg.company!.isNotEmpty)
                    Text('شرکت: ${agg.company}'),
                  const SizedBox(height: 8),
                  Text(
                    'بازه: ${formatJalaliDate(periodStart)} تا ${formatJalaliDate(periodEnd)}',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'جمع مبلغ بازه: ${_formatPrice(agg.periodTotal)}',
                    style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  Text('تعداد سفارش در بازه: ${agg.periodOrderCount}'),
                  Text('کل سفارش‌های ثبت‌شده: ${agg.totalOrders}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('جزئیات خرید در بازه', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          if (orders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('در این بازه سفارشی نیست')),
            )
          else
            ...orders.map((o) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(o.orderNumber, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${o.status.sellerLabel}\n${formatJalaliDateTime(o.createdAt)}'
                    '${o.quotedTotal != null ? '\n${_formatPrice(o.quotedTotal)}' : ''}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)),
                    );
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}
