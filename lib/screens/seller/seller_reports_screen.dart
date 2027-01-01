import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';

enum _ReportPeriod { today, week, month, all, custom }

class SellerReportsScreen extends StatefulWidget {
  final bool embedded;
  const SellerReportsScreen({super.key, this.embedded = false});

  @override
  State<SellerReportsScreen> createState() => _SellerReportsScreenState();
}

class _SellerReportsScreenState extends State<SellerReportsScreen> {
  _ReportPeriod _period = _ReportPeriod.month;
  DateTime? _customStart;
  DateTime? _customEnd;

  DateTime get _start {
    final now = DateTime.now();
    switch (_period) {
      case _ReportPeriod.today:
        return DateTime(now.year, now.month, now.day);
      case _ReportPeriod.week:
        return DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: (now.weekday + 1) % 7));
      case _ReportPeriod.month:
        return DateTime(now.year, now.month, 1);
      case _ReportPeriod.all:
        return DateTime(2000, 1, 1);
      case _ReportPeriod.custom:
        return _customStart ?? DateTime(now.year, now.month, 1);
    }
  }

  DateTime get _end {
    if (_period == _ReportPeriod.custom && _customEnd != null) {
      return DateTime(_customEnd!.year, _customEnd!.month, _customEnd!.day, 23, 59, 59);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  Future<void> _pickRange() async {
    final initialStart = Jalali.fromDateTime(_customStart ?? _start);
    final start = await showPersianDatePicker(
      context: context,
      initialDate: initialStart,
      firstDate: Jalali(1380, 1, 1),
      lastDate: Jalali.fromDateTime(DateTime.now()),
      helpText: 'از تاریخ',
    );
    if (start == null || !mounted) return;
    final end = await showPersianDatePicker(
      context: context,
      initialDate: Jalali.fromDateTime(_customEnd ?? DateTime.now()),
      firstDate: start,
      lastDate: Jalali.fromDateTime(DateTime.now()),
      helpText: 'تا تاریخ',
    );
    if (end == null) return;
    setState(() {
      _customStart = start.toDateTime();
      _customEnd = end.toDateTime();
      _period = _ReportPeriod.custom;
    });
  }

  String _money(double value) {
    final raw = value.toStringAsFixed(0);
    final out = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) out.write(',');
      out.write(raw[i]);
    }
    return '${out.toString()} تومان';
  }

  Widget _metric(String title, String value, IconData icon, {String? detail}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE8EDF1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.14), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: const Color(0xFF159B68).withOpacity(.13), borderRadius: BorderRadius.circular(15)),
              child: Icon(icon, color: const Color(0xFF159B68), size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Color(0xFF788794), fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
                  if (detail != null) Text(detail, style: const TextStyle(color: Color(0xFF788794), fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportScheme = Theme.of(context).colorScheme.copyWith(
      primary: const Color(0xFF159B68),
      secondary: const Color(0xFF159B68),
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF172B3A),
    );
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: reportScheme,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFFFFFFF), foregroundColor: AppColors.textPrimary, elevation: 0),
        chipTheme: Theme.of(context).chipTheme.copyWith(
          backgroundColor: const Color(0xFFFFFFFF),
          selectedColor: const Color(0xFFE5F5F0),
          labelStyle: const TextStyle(fontFamily: AppTheme.fontFamily, color: Color(0xFF172B3A)),
          side: const BorderSide(color: Color(0xFFE7EBEF)),
        ),
      ),
      child: Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: widget.embedded ? null : AppBar(title: const Text('گزارش فروش و سفارش‌ها')),
      body: AnimatedBuilder(
        animation: OrderStore.instance,
        builder: (context, _) {
          final orders = OrderStore.instance.ordersForSeller()
              .where((o) => !o.createdAt.isBefore(_start) && !o.createdAt.isAfter(_end))
              .toList();
          final delivered = orders.where((o) => o.status == OrderStatus.delivered).toList();
          final priced = orders.where((o) => o.quotedTotal != null).toList();
          final totalValue = priced.fold<double>(0, (sum, o) => sum + (o.quotedTotal ?? 0));
          final deliveredValue = delivered.fold<double>(0, (sum, o) => sum + (o.quotedTotal ?? 0));
          final quantity = orders.fold<int>(0, (sum, o) => sum + o.totalQuantity);
          final pending = orders.where((o) => o.status == OrderStatus.pendingPrice).length;
          final inProgress = orders.where((o) =>
              o.status == OrderStatus.confirmed ||
              o.status == OrderStatus.preparing ||
              o.status == OrderStatus.ready).length;
          final waiting = orders.where((o) => o.status == OrderStatus.priced).length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(label: const Text('امروز'), selected: _period == _ReportPeriod.today,
                    onSelected: (_) => setState(() => _period = _ReportPeriod.today)),
                  ChoiceChip(label: const Text('این هفته'), selected: _period == _ReportPeriod.week,
                    onSelected: (_) => setState(() => _period = _ReportPeriod.week)),
                  ChoiceChip(label: const Text('این ماه'), selected: _period == _ReportPeriod.month,
                    onSelected: (_) => setState(() => _period = _ReportPeriod.month)),
                  ChoiceChip(label: const Text('همه'), selected: _period == _ReportPeriod.all,
                    onSelected: (_) => setState(() => _period = _ReportPeriod.all)),
                  ActionChip(avatar: const Icon(Icons.date_range, size: 18),
                    label: const Text('بازه دلخواه'), onPressed: _pickRange),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE7EBEF)),
                ),
                child: ListTile(
                  leading: const Icon(Icons.calendar_month_rounded, color: Color(0xFF159B68), size: 28),
                  title: const Text('بازه گزارش', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                  subtitle: Text('${formatJalaliDate(_start)} تا ${formatJalaliDate(_end)}',
                    style: const TextStyle(color: Color(0xFF788794))),
                ),
              ),
              const SizedBox(height: 8),
              _metric('تعداد کل سفارش‌ها', '${orders.length}', Icons.receipt_long),
              _metric('مجموع تعداد کالاها', '$quantity', Icons.inventory_2_outlined),
              _metric('ارزش سفارش‌های قیمت‌گذاری‌شده', _money(totalValue), Icons.payments_outlined,
                  detail: '${priced.length} سفارش'),
              _metric('مبلغ سفارش‌های تحویل‌شده', _money(deliveredValue), Icons.check_circle_outline,
                  detail: '${delivered.length} سفارش'),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('وضعیت سفارش‌ها', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              _metric('نیاز به قیمت‌گذاری', '$pending', Icons.pending_actions),
              _metric('منتظر تأیید مشتری', '$waiting', Icons.hourglass_top),
              _metric('در حال انجام', '$inProgress', Icons.construction),
              _metric('تحویل‌شده', '${delivered.length}', Icons.task_alt),
              if (orders.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('در این بازه سفارشی ثبت نشده است')),
                ),
            ],
          );
        },
      ),
      ),
    );
  }
}
