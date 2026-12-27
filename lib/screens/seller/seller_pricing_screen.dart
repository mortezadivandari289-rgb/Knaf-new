import 'package:flutter/material.dart';
import '../../utils/thousands_separator_input_formatter.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../../widgets/app_dialogs.dart';

/// قیمت‌گذاری + اعلام موجودی/تأخیر/عدم تأمین — مقادیر تا ارسال موفق حفظ می‌شوند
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

      final ready = DateTime(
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('قیمت‌گذاری ${order.orderNumber}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
            Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
          const SizedBox(height: 8),
          ...List.generate(order.items.length, (i) {
            final item = order.items[i];
            final mode = _modes[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${item.productName} × ${item.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (item.customerRequestedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'تاریخ موردنیاز مشتری: ${formatJalaliDate(item.customerRequestedAt!)}',
                          style: TextStyle(color: AppColors.primaryDark, fontSize: 12),
                        ),
                      ),
                    const SizedBox(height: 8),
                    const Text('وضعیت تأمین', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    RadioListTile<ItemSupplyMode>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('موجود (با زمان کل سفارش)'),
                      value: ItemSupplyMode.available,
                      groupValue: mode,
                      onChanged: (v) => setState(() => _modes[i] = v!),
                    ),
                    RadioListTile<ItemSupplyMode>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('تأمین در تاریخ دیگر'),
                      subtitle: const Text('الان در انبار نیست؛ تاریخ اعلام می‌شود'),
                      value: ItemSupplyMode.delayed,
                      groupValue: mode,
                      onChanged: (v) => setState(() => _modes[i] = v!),
                    ),
                    RadioListTile<ItemSupplyMode>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('غیرقابل تأمین'),
                      subtitle: const Text('به مشتری اعلام می‌شود؛ از سفارش حذف خاموش نمی‌شود'),
                      value: ItemSupplyMode.unavailable,
                      groupValue: mode,
                      onChanged: (v) => setState(() => _modes[i] = v!),
                    ),
                    if (mode != ItemSupplyMode.unavailable) ...[
                      const SizedBox(height: 4),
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
                        icon: const Icon(Icons.calendar_month),
                        label: Text(
                          _lateDates[i] == null
                              ? 'انتخاب تاریخ تأمین این قلم'
                              : formatJalaliDate(_lateDates[i]!),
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
