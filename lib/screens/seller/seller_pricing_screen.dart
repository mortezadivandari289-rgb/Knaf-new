import 'package:flutter/material.dart';
import '../../utils/thousands_separator_input_formatter.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../../widgets/app_dialogs.dart';

/// قیمت‌گذاری + تأیید درخواست مشتری / تأمین با تاریخ / غیرقابل تأمین
class SellerPricingScreen extends StatefulWidget {
  final String orderId;

  const SellerPricingScreen({super.key, required this.orderId});

  @override
  State<SellerPricingScreen> createState() => _SellerPricingScreenState();
}

class _SellerPricingScreenState extends State<SellerPricingScreen> {
  late final List<TextEditingController> _priceCtrls;
  late final List<ItemSupplyMode> _modes;
  late final List<DateTime?> _lateDates;
  late final List<TextEditingController> _noteCtrls;
  late final List<int> _displayOrder;
  final _noteCtrl = TextEditingController();
  DateTime _orderDate = DateTime.now();
  TimeOfDay _orderTime = const TimeOfDay(hour: 12, minute: 0);
  String? _error;
  bool _inited = false;

  Order? get _order => OrderStore.instance.getById(widget.orderId);

  @override
  void initState() {
    super.initState();
    final order = _order;
    final n = order?.items.length ?? 0;
    _priceCtrls = List.generate(n, (_) => TextEditingController());
    _modes = List.filled(n, ItemSupplyMode.available);
    _lateDates = List.filled(n, null);
    _noteCtrls = List.generate(n, (_) => TextEditingController());
    _displayOrder = List.generate(n, (i) => i);
    if (order != null) {
      for (var i = 0; i < n; i++) {
        final item = order.items[i];
        _priceCtrls[i].text = item.unitPrice?.toStringAsFixed(0) ?? '';
        _modes[i] = item.supplyMode;
        _lateDates[i] = item.supplyMode == ItemSupplyMode.delayed ? item.readyAt : null;
        _noteCtrls[i].text = item.supplyNote ?? '';
      }
      _noteCtrl.text = order.sellerNote ?? '';
      if (order.latestReadyAt != null) {
        final ready = order.latestReadyAt!;
        _orderDate = ready;
        _orderTime = TimeOfDay(hour: ready.hour, minute: ready.minute);
      }
      _displayOrder.sort((a, b) {
        final da = order.items[a].customerRequestedAt != null ? 0 : 1;
        final db = order.items[b].customerRequestedAt != null ? 0 : 1;
        return da.compareTo(db);
      });
    }
    _inited = true;
  }

  @override
  void dispose() {
    for (final c in _priceCtrls) {
      c.dispose();
    }
    for (final c in _noteCtrls) {
      c.dispose();
    }
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _specialDateCount {
    final order = _order;
    if (order == null) return 0;
    return order.items.where((e) => e.customerRequestedAt != null).length;
  }

  Future<void> _pickOrderDate() async {
    final now = Jalali.now();
    final last = Jalali.fromDateTime(DateTime.now().add(const Duration(days: 365)));
    final picked = await showPersianDatePicker(
      context: context,
      initialDate: Jalali.fromDateTime(_orderDate),
      firstDate: now,
      lastDate: last,
    );
    if (picked == null) return;
    final g = picked.toDateTime();
    setState(() {
      _orderDate = DateTime(g.year, g.month, g.day, _orderTime.hour, _orderTime.minute);
    });
  }

  Future<void> _pickOrderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _orderTime,
      initialEntryMode: TimePickerEntryMode.inputOnly,
      builder: (context, child) {
        return Localizations.override(
          context: context,
          locale: const Locale('en', 'US'),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
        );
      },
    );
    if (picked != null) {
      setState(() => _orderTime = picked);
    }
  }

  Future<void> _pickLateDate(int i) async {
    final now = Jalali.now();
    final last = Jalali.fromDateTime(DateTime.now().add(const Duration(days: 365)));
    final picked = await showPersianDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: last,
    );
    if (picked == null) return;
    final g = picked.toDateTime();
    setState(() {
      _lateDates[i] = DateTime(g.year, g.month, g.day, 12, 0);
    });
  }

  void _setMode(int i, ItemSupplyMode mode) {
    setState(() {
      _modes[i] = mode;
      _error = null;
    });
  }

  Future<void> _submit() async {
    final order = _order;
    if (order == null) return;

    final priced = <OrderItem>[];
    for (var i = 0; i < order.items.length; i++) {
      final mode = _modes[i];
      final note = _noteCtrls[i].text.trim();

      if (mode == ItemSupplyMode.unavailable) {
        priced.add(order.items[i].copyWith(
          supplyMode: ItemSupplyMode.unavailable,
          clearUnitPrice: true,
          clearReadyAt: true,
          supplyNote: note.isEmpty ? 'این قلم در انبار موجود نیست' : note,
        ));
        continue;
      }

      final unit = double.tryParse(_priceCtrls[i].text.replaceAll(',', '').trim());
      if (unit == null || unit <= 0) {
        setState(() => _error = 'قیمت «${order.items[i].productName}» را وارد کنید');
        return;
      }

      if (mode == ItemSupplyMode.delayed) {
        if (_lateDates[i] == null) {
          setState(() => _error = 'تاریخ تأمین «${order.items[i].productName}» را مشخص کنید');
          return;
        }
        priced.add(order.items[i].copyWith(
          unitPrice: unit,
          readyAt: _lateDates[i],
          supplyMode: ItemSupplyMode.delayed,
          supplyNote: note.isEmpty ? null : note,
          clearSupplyNote: note.isEmpty,
        ));
        continue;
      }

      final requested = order.items[i].customerRequestedAt;
      final ready = requested != null
          ? DateTime(requested.year, requested.month, requested.day, _orderTime.hour, _orderTime.minute)
          : DateTime(
              _orderDate.year,
              _orderDate.month,
              _orderDate.day,
              _orderTime.hour,
              _orderTime.minute,
            );
      priced.add(order.items[i].copyWith(
        unitPrice: unit,
        readyAt: ready,
        supplyMode: ItemSupplyMode.available,
        supplyNote: note.isEmpty ? null : note,
        clearSupplyNote: note.isEmpty,
      ));
    }

    final confirmed = await AppDialogs.confirm(
      context,
      title: 'ارسال به مشتری',
      message: 'قیمت‌ها و وضعیت تأمین اقلام برای مشتری ارسال شوند؟',
      confirmText: 'ارسال',
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final updated = OrderStore.instance.sellerQuote(
      orderId: order.id,
      pricedItems: priced,
      sellerNote: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      sellerId: 'seller_demo',
    );
    if (updated != null && mounted) {
      Navigator.of(context).pop();
    } else if (mounted) {
      AppDialogs.error(context, 'ارسال انجام نشد؛ سفارش را دوباره بررسی کنید');
    }
  }

  Widget _modeChip({
    required bool selected,
    required Color color,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: selected ? color.withOpacity(0.18) : Colors.transparent,
              border: Border.all(
                color: selected ? color : color.withOpacity(0.45),
                width: selected ? 1.8 : 1.1,
              ),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: selected ? 28 : 24),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    if (!_inited || order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('قیمت‌گذاری')),
        body: const Center(child: Text('سفارش یافت نشد')),
      );
    }

    final timeLabel =
        '${_orderTime.hour.toString().padLeft(2, '0')}:${_orderTime.minute.toString().padLeft(2, '0')}';
    final specialCount = _specialDateCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(order.status == OrderStatus.priced ? 'اصلاح پیشنهاد ${order.orderNumber}' : 'قیمت‌گذاری ${order.orderNumber}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (specialCount > 0) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFF9800), width: 1.4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Color(0xFFE65100), size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      specialCount == 1
                          ? '۱ قلم با تاریخ تحویل درخواستی مشتری — در لیست بولد مشخص شده'
                          : '$specialCount قلم با تاریخ تحویل درخواستی مشتری — اول لیست و بولد مشخص شده‌اند',
                      style: const TextStyle(
                        color: Color(0xFFE65100),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            color: AppColors.primaryLight.withOpacity(0.35),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: const Text('تاریخ آماده‌سازی سفارش'),
                  subtitle: Text(formatJalaliDate(_orderDate),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.edit),
                  onTap: _pickOrderDate,
                ),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('ساعت آماده‌سازی سفارش'),
                  subtitle: Text(timeLabel, style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.edit),
                  onTap: _pickOrderTime,
                ),
              ],
            ),
          ),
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
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 8),
          ..._displayOrder.map((i) {
            final item = order.items[i];
            final mode = _modes[i];
            final hasRequestDate = item.customerRequestedAt != null;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: hasRequestDate ? 3 : 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: hasRequestDate ? const Color(0xFFFF9800) : Colors.transparent,
                  width: hasRequestDate ? 1.5 : 0,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      item.productName,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text('تعداد: ${item.quantity}', style: const TextStyle(color: Color(0xFF5A7A8C), fontSize: 13)),
                    if ((item.customerItemNote ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE0A52B))),
                        child: Text('توضیح مشتری: ${item.customerItemNote}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF8A5200))),
                      ),
                    ],
                    if (item.customerDecision != CustomerItemDecision.pending)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('بازخورد مشتری: ${item.customerDecision.label}',
                          style: TextStyle(color: item.customerDecision == CustomerItemDecision.needsRevision ? AppColors.error : AppColors.success, fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                    if (hasRequestDate) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'درخواست مشتری: ${formatJalaliDate(item.customerRequestedAt!)}',
                          style: const TextStyle(
                            color: Color(0xFFE65100),
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _modeChip(
                          selected: mode == ItemSupplyMode.available,
                          color: const Color(0xFF2E7D32),
                          icon: Icons.check_circle_rounded,
                          label: 'تأیید درخواست\nمشتری',
                          onTap: () => _setMode(i, ItemSupplyMode.available),
                        ),
                        const SizedBox(width: 8),
                        _modeChip(
                          selected: mode == ItemSupplyMode.delayed,
                          color: const Color(0xFFEF6C00),
                          icon: Icons.event_rounded,
                          label: 'تأمین با\nتاریخ دیگر',
                          onTap: () => _setMode(i, ItemSupplyMode.delayed),
                        ),
                        const SizedBox(width: 8),
                        _modeChip(
                          selected: mode == ItemSupplyMode.unavailable,
                          color: const Color(0xFFC62828),
                          icon: Icons.block_rounded,
                          label: 'غیرقابل تأمین\nناموجود',
                          onTap: () => _setMode(i, ItemSupplyMode.unavailable),
                        ),
                      ],
                    ),
                    if (mode != ItemSupplyMode.unavailable) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _priceCtrls[i],
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsSeparatorInputFormatter()],
                        decoration: const InputDecoration(
                          labelText: 'قیمت واحد (تومان)',
                          prefixIcon: Icon(Icons.payments_outlined),
                          isDense: true,
                        ),
                      ),
                    ],
                    if (mode == ItemSupplyMode.delayed) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_month, color: Color(0xFFEF6C00)),
                        label: Text(
                          _lateDates[i] == null
                              ? 'انتخاب تاریخ تأمین این قلم'
                              : formatJalaliDate(_lateDates[i]!),
                          style: const TextStyle(
                            color: Color(0xFFEF6C00),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFEF6C00)),
                        ),
                        onPressed: () => _pickLateDate(i),
                      ),
                    ],
                    if (mode == ItemSupplyMode.unavailable || mode == ItemSupplyMode.delayed) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteCtrls[i],
                        decoration: InputDecoration(
                          labelText: mode == ItemSupplyMode.unavailable
                              ? 'توضیح برای مشتری (اختیاری)'
                              : 'توضیح تأخیر برای مشتری (اختیاری)',
                          isDense: true,
                          prefixIcon: const Icon(Icons.info_outline),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              labelText: 'یادداشت کلی برای مشتری (اختیاری)',
              prefixIcon: Icon(Icons.note_outlined),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _submit,
            child: const Text('تأیید و ارسال به مشتری'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
        ],
      ),
    );
  }
}
