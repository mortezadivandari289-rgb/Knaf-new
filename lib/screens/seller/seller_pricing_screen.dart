import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../../widgets/app_dialogs.dart';

/// قیمت‌گذاری: مقادیر تا ارسال موفق حفظ می‌شوند
class SellerPricingScreen extends StatefulWidget {
  final String orderId;

  const SellerPricingScreen({super.key, required this.orderId});

  @override
  State<SellerPricingScreen> createState() => _SellerPricingScreenState();
}

class _SellerPricingScreenState extends State<SellerPricingScreen> {
  late final List<TextEditingController> _priceCtrls;
  late final List<bool> _lateFlags;
  late final List<DateTime?> _lateDates;
  final _noteCtrl = TextEditingController();
  DateTime _orderDate = DateTime.now();
  TimeOfDay _orderTime = const TimeOfDay(hour: 12, minute: 0);
  late final TextEditingController _hourCtrl;
  late final TextEditingController _minuteCtrl;
  String? _error;
  bool _inited = false;

  Order? get _order => OrderStore.instance.getById(widget.orderId);

  @override
  void initState() {
    super.initState();
    final order = _order;
    final n = order?.items.length ?? 0;
    _priceCtrls = List.generate(n, (_) => TextEditingController());
    _lateFlags = List.filled(n, false);
    _lateDates = List.filled(n, null);
    _hourCtrl = TextEditingController(text: '12');
    _minuteCtrl = TextEditingController(text: '00');
    _inited = true;
  }

  @override
  void dispose() {
    for (final c in _priceCtrls) {
      c.dispose();
    }
    _noteCtrl.dispose();
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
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

  void _changeTimePart({required bool hour, required int delta}) {
    final current = hour ? _orderTime.hour : _orderTime.minute;
    final max = hour ? 23 : 59;
    final next = (current + delta).clamp(0, max);
    setState(() {
      _orderTime = hour
          ? TimeOfDay(hour: next, minute: _orderTime.minute)
          : TimeOfDay(hour: _orderTime.hour, minute: next);
      final value = next.toString().padLeft(2, '0');
      final controller = hour ? _hourCtrl : _minuteCtrl;
      controller.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    });
  }

  void _onTimePartChanged(String value, {required bool hour}) {
    if (value.isEmpty) return;
    final parsed = int.tryParse(value);
    final max = hour ? 23 : 59;
    if (parsed == null || parsed < 0 || parsed > max) return;
    setState(() {
      _orderTime = hour
          ? TimeOfDay(hour: parsed, minute: _orderTime.minute)
          : TimeOfDay(hour: _orderTime.hour, minute: parsed);
    });
  }

  Widget _timePartControl({
    required String label,
    required TextEditingController controller,
    required bool hour,
  }) {
    return SizedBox(
      width: 88,
      child: Column(
        children: [
          IconButton(
            tooltip: 'افزایش $label',
            onPressed: () => _changeTimePart(hour: hour, delta: 1),
            icon: const Icon(Icons.keyboard_arrow_up),
          ),
          TextField(
            controller: controller,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 2,
            decoration: InputDecoration(
              labelText: label,
              counterText: '',
              isDense: true,
            ),
            onChanged: (value) => _onTimePartChanged(value, hour: hour),
          ),
          IconButton(
            tooltip: 'کاهش $label',
            onPressed: () => _changeTimePart(hour: hour, delta: -1),
            icon: const Icon(Icons.keyboard_arrow_down),
          ),
        ],
      ),
    );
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
    // فقط تاریخ؛ ساعت ظهر به‌عنوان مرجع
    setState(() {
      _lateDates[i] = DateTime(g.year, g.month, g.day, 12, 0);
    });
  }

  Future<void> _submit() async {
    final order = _order;
    if (order == null) return;

    final priced = <OrderItem>[];
    for (var i = 0; i < order.items.length; i++) {
      final unit = double.tryParse(_priceCtrls[i].text.replaceAll(',', '').trim());
      if (unit == null || unit <= 0) {
        setState(() => _error = 'قیمت «${order.items[i].productName}» را وارد کنید');
        return;
      }
      if (_lateFlags[i] && _lateDates[i] == null) {
        setState(() => _error = 'تاریخ آماده‌سازی «${order.items[i].productName}» را مشخص کنید');
        return;
      }
      final ready = _lateFlags[i]
          ? _lateDates[i]
          : DateTime(_orderDate.year, _orderDate.month, _orderDate.day, _orderTime.hour, _orderTime.minute);
      priced.add(order.items[i].copyWith(unitPrice: unit, readyAt: ready));
    }

    final confirmed = await AppDialogs.confirm(
      context,
      title: 'ارسال قیمت به مشتری',
      message: 'قیمت‌های واردشده برای مشتری ارسال شوند؟',
      confirmText: 'ارسال قیمت',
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
      AppDialogs.error(context, 'ارسال قیمت انجام نشد؛ سفارش را دوباره بررسی کنید');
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.access_time),
                          SizedBox(width: 8),
                          Text('ساعت آماده‌سازی سفارش',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _timePartControl(
                            label: 'ساعت',
                            controller: _hourCtrl,
                            hour: true,
                          ),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(':',
                                style: TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.bold)),
                          ),
                          _timePartControl(
                            label: 'دقیقه',
                            controller: _minuteCtrl,
                            hour: false,
                          ),
                        ],
                      ),
                      Text('زمان انتخاب‌شده: $timeLabel',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'قیمت هر قلم را وارد کنید. فقط اگر قلمی در انبار نیست، گزینهٔ «آماده نیست» را بزنید (فقط تاریخ).',
            style: TextStyle(color: AppColors.grey, fontSize: 12),
          ),
          const SizedBox(height: 8),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: const TextStyle(color: AppColors.error)),
            ),
          ...List.generate(order.items.length, (i) {
            final item = order.items[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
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
                        child: Text('تاریخ موردنیاز مشتری: ${formatJalaliDate(item.customerRequestedAt!)}',
                            style: TextStyle(color: AppColors.primaryDark, fontSize: 12)),
                      ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _priceCtrls[i],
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
                      subtitle: const Text('فقط تاریخ آماده‌سازی جدا'),
                      value: _lateFlags[i],
                      onChanged: (v) => setState(() => _lateFlags[i] = v),
                    ),
                    if (_lateFlags[i])
                      OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_month),
                        label: Text(
                          _lateDates[i] == null
                              ? 'انتخاب تاریخ آماده‌سازی'
                              : formatJalaliDate(_lateDates[i]!),
                        ),
                        onPressed: () => _pickLateDate(i),
                      ),
                  ],
                ),
              ),
            );
          }),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              labelText: 'یادداشت برای مشتری (اختیاری)',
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
