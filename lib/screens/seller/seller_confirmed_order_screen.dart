import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/jalali_format.dart';
import '../../utils/thousands_separator_input_formatter.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/three_d_icon.dart';

class SellerConfirmedOrderScreen extends StatefulWidget {
  final String orderId;
  const SellerConfirmedOrderScreen({super.key, required this.orderId});

  @override
  State<SellerConfirmedOrderScreen> createState() => _SellerConfirmedOrderScreenState();
}

class _SellerConfirmedOrderScreenState extends State<SellerConfirmedOrderScreen> {
  final _sellerNote = TextEditingController();
  DateTime _orderDate = DateTime.now();
  TimeOfDay _orderTime = const TimeOfDay(hour: 12, minute: 0);
  bool _initialized = false;

  String _price(double? value) {
    if (value == null) return '—';
    final raw = value.toStringAsFixed(0);
    final out = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) out.write(',');
      out.write(raw[i]);
    }
    return '${out.toString()} تومان';
  }

  void _init(Order order) {
    if (_initialized) return;
    _sellerNote.text = order.sellerNote ?? '';
    final ready = order.latestReadyAt;
    if (ready != null) {
      _orderDate = ready;
      _orderTime = TimeOfDay(hour: ready.hour, minute: ready.minute);
    }
    _initialized = true;
  }

  @override
  void dispose() {
    _sellerNote.dispose();
    super.dispose();
  }

  Future<void> _pickOrderDate(Order order) async {
    final now = Jalali.now();
    final picked = await showPersianDatePicker(
      context: context,
      initialDate: Jalali.fromDateTime(_orderDate),
      firstDate: now,
      lastDate: Jalali.fromDateTime(DateTime.now().add(const Duration(days: 365))),
    );
    if (picked == null || !mounted) return;
    final date = picked.toDateTime();
    setState(() => _orderDate = DateTime(date.year, date.month, date.day, _orderTime.hour, _orderTime.minute));
  }

  Future<void> _pickOrderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _orderTime,
      initialEntryMode: TimePickerEntryMode.inputOnly,
      builder: (context, child) => Localizations.override(
        context: context,
        locale: const Locale('en', 'US'),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _orderTime = picked);
  }

  Future<void> _saveOrderDetails(Order order) async {
    final send = await AppDialogs.confirm(context,
      title: 'اطلاع‌رسانی به مشتری',
      message: 'تاریخ و یادداشت جدید برای مشتری ثبت می‌شود و اعلان دریافت می‌کند. ادامه می‌دهید؟',
      confirmText: 'تأیید و ارسال');
    if (!send || !mounted) return;
    final readyAt = DateTime(_orderDate.year, _orderDate.month, _orderDate.day, _orderTime.hour, _orderTime.minute);
    final updated = OrderStore.instance.sellerUpdateConfirmedOrder(
      orderId: order.id,
      sellerNote: _sellerNote.text.trim(),
      defaultReadyAt: readyAt,
    );
    if (updated != null && mounted) {
      AppDialogs.success(context, 'تاریخ و یادداشت سفارش ذخیره شد.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final order = OrderStore.instance.getById(widget.orderId);
        if (order == null) {
          return Scaffold(appBar: AppBar(title: const Text('جزئیات سفارش')), body: const Center(child: Text('سفارش یافت نشد')));
        }
        _init(order);
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text('سفارش ${order.orderNumber}')),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(order.customerName ?? 'مشتری', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    if ((order.customerPhone ?? '').isNotEmpty) Text(order.customerPhone!),
                    const SizedBox(height: 8),
                    Text('وضعیت: ${order.status.sellerLabel}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF159B68))),
                    if (order.status.canAdvanceTo(OrderStatus.preparing) ||
                        order.status.canAdvanceTo(OrderStatus.ready) ||
                        order.status.canAdvanceTo(OrderStatus.delivered))
                      DropdownButtonFormField<OrderStatus>(
                        value: order.status,
                        decoration: const InputDecoration(
                          labelText: 'مرحله بعدی سفارش',
                          prefixIcon: Icon(Icons.local_shipping_outlined),
                          isDense: true,
                        ),
                        items: OrderStatus.values
                            .where((candidate) =>
                                candidate == order.status ||
                                order.status.canAdvanceTo(candidate))
                            .map((candidate) => DropdownMenuItem(
                                  value: candidate,
                                  child: Text(candidate.sellerLabel),
                                ))
                            .toList(),
                        onChanged: (next) async {
                          if (next == null || next == order.status) return;
                          final send = await AppDialogs.confirm(context,
                            title: 'ارسال تغییر وضعیت به مشتری',
                            message: 'وضعیت سفارش به «${next.sellerLabel}» تغییر می‌کند و اعلان آن برای مشتری ثبت می‌شود. ادامه می‌دهید؟',
                            confirmText: 'تأیید و اطلاع‌رسانی');
                          if (!send || !mounted) return;
                          final updated = OrderStore.instance.updateStatus(order.id, next);
                          if (updated == null) {
                            AppDialogs.error(context, 'تغییر وضعیت مجاز نیست؛ مراحل سفارش باید به‌ترتیب طی شوند.');
                          } else {
                            AppDialogs.success(context, 'وضعیت تغییر کرد و اعلان مشتری ثبت شد.');
                          }
                        },
                      ),
                    Text('مبلغ سفارش: ${_price(order.quotedTotal)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    const Text('تعداد هر قلم توسط مشتری تعیین شده و فقط برای فروشنده قابل مشاهده است.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ]),
                ),
              ),
              Card(
                color: AppColors.primaryLight.withOpacity(.35),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Text('زمان‌بندی و یادداشت کلی سفارش', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const ThreeDIcon(icon: Icons.calendar_month_rounded, color: Color(0xFF2587B8), size: 23),
                      title: const Text('تاریخ آماده‌سازی سفارش'),
                      subtitle: Text(formatJalaliDate(_orderDate), style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: const Icon(Icons.edit_rounded),
                      onTap: () => _pickOrderDate(order),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const ThreeDIcon(icon: Icons.access_time_filled_rounded, color: Color(0xFF159B68), size: 23),
                      title: const Text('ساعت آماده‌سازی سفارش'),
                      subtitle: Text('${_orderTime.hour.toString().padLeft(2, '0')}:${_orderTime.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: const Icon(Icons.edit_rounded),
                      onTap: _pickOrderTime,
                    ),
                    TextField(
                      controller: _sellerNote,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'یادداشت کلی فروشنده برای مشتری', prefixIcon: Icon(Icons.sticky_note_2_outlined)),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: () => _saveOrderDetails(order),
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('ذخیره تاریخ و یادداشت سفارش'),
                    ),
                  ]),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 12, 4, 8),
                child: Text('جزئیات و وضعیت هر قلم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ),
              ...order.items.map((item) => _SellerOrderItemEditor(
                key: ValueKey('${order.id}-${item.id}-${item.quantity}-${item.unitPrice}-${item.readyAt}-${item.status.name}-${item.supplyMode.name}'),
                orderId: order.id,
                item: item,
                priceFormatter: _price,
              )),
            ],
          ),
        );
      },
    );
  }
}

class _SellerOrderItemEditor extends StatefulWidget {
  final String orderId;
  final OrderItem item;
  final String Function(double?) priceFormatter;
  const _SellerOrderItemEditor({super.key, required this.orderId, required this.item, required this.priceFormatter});

  @override
  State<_SellerOrderItemEditor> createState() => _SellerOrderItemEditorState();
}

class _SellerOrderItemEditorState extends State<_SellerOrderItemEditor> {
  late final TextEditingController _price;
  late final TextEditingController _note;
  late OrderItemStatus _status;
  late ItemSupplyMode _mode;
  DateTime? _readyAt;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _price = TextEditingController(text: widget.item.unitPrice?.toStringAsFixed(0) ?? '');
    _note = TextEditingController(text: widget.item.supplyNote ?? '');
    _status = widget.item.status;
    _mode = widget.item.supplyMode;
    _readyAt = widget.item.readyAt;
  }

  @override
  void dispose() {
    _price.dispose();
    _note.dispose();
    super.dispose();
  }

  String _statusLabel(OrderItemStatus value) => switch (value) {
    OrderItemStatus.pending => 'در انتظار',
    OrderItemStatus.preparing => 'در حال آماده‌سازی',
    OrderItemStatus.ready => 'آماده تحویل',
    OrderItemStatus.completed => 'تحویل شده',
  };

  Future<void> _pickDate() async {
    final now = Jalali.now();
    final picked = await showPersianDatePicker(
      context: context,
      initialDate: _readyAt == null ? now : Jalali.fromDateTime(_readyAt!),
      firstDate: now,
      lastDate: Jalali.fromDateTime(DateTime.now().add(const Duration(days: 365))),
    );
    if (picked == null || !mounted) return;
    final g = picked.toDateTime();
    setState(() => _readyAt = DateTime(g.year, g.month, g.day, 12));
  }

  Future<void> _save() async {
    final price = double.tryParse(_price.text.replaceAll(',', '').trim());
    if (_mode != ItemSupplyMode.unavailable && (price == null || price < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('قیمت معتبر وارد کنید.')));
      return;
    }
    if (_mode == ItemSupplyMode.delayed && _readyAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تاریخ تأمین این قلم را مشخص کنید.')));
      return;
    }
    final send = await AppDialogs.confirm(context,
      title: 'ارسال تغییرات این کالا',
      message: 'قیمت، وضعیت تأمین، زمان‌بندی یا وضعیت این قلم برای مشتری به‌روزرسانی می‌شود و اعلان ثبت خواهد شد. ادامه می‌دهید؟',
      confirmText: 'تأیید و ارسال');
    if (!send || !mounted) return;
    setState(() => _saving = true);
    final updated = widget.item.copyWith(
      unitPrice: price,
      clearUnitPrice: _mode == ItemSupplyMode.unavailable,
      readyAt: _readyAt,
      clearReadyAt: _mode == ItemSupplyMode.unavailable,
      supplyMode: _mode,
      status: _status,
      supplyNote: _note.text.trim(),
      clearSupplyNote: _note.text.trim().isEmpty,
    );
    final result = OrderStore.instance.sellerUpdateConfirmedItem(orderId: widget.orderId, updatedItem: updated);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result == null ? 'ذخیره تغییرات انجام نشد.' : 'تغییرات این قلم ذخیره شد.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final modeColor = switch (_mode) {
      ItemSupplyMode.available => const Color(0xFF2E7D32),
      ItemSupplyMode.delayed => const Color(0xFFEF6C00),
      ItemSupplyMode.unavailable => const Color(0xFFC62828),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: modeColor.withOpacity(.25))),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: ThreeDIcon(icon: Icons.inventory_2_rounded, color: modeColor, size: 23),
        title: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        subtitle: Text('تعداد مشتری: ${item.quantity}  ·  ${widget.priceFormatter(item.lineTotal)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        children: [
          if ((item.customerItemNote ?? '').trim().isNotEmpty) Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(10)),
            child: Text('یادداشت مشتری: ${item.customerItemNote}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF8A5200))),
          ),
          const Divider(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFF0F4F7), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 7),
              Expanded(child: Text('تعداد درخواستی مشتری: ${item.quantity} (غیرقابل ویرایش)', style: const TextStyle(fontWeight: FontWeight.w800))),
            ]),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ItemSupplyMode>(
            value: _mode,
            decoration: const InputDecoration(labelText: 'وضعیت تأمین این قلم', prefixIcon: Icon(Icons.inventory_outlined), isDense: true),
            items: const [
              DropdownMenuItem(value: ItemSupplyMode.available, child: Text('تأیید درخواست مشتری')),
              DropdownMenuItem(value: ItemSupplyMode.delayed, child: Text('تأمین با تاریخ دیگر')),
              DropdownMenuItem(value: ItemSupplyMode.unavailable, child: Text('غیرقابل تأمین / ناموجود')),
            ],
            onChanged: (v) { if (v != null) setState(() => _mode = v); },
          ),
          if (item.customerRequestedAt != null) ...[
            const SizedBox(height: 9),
            _dateInfo('تاریخ درخواستی مشتری', item.customerRequestedAt!, const Color(0xFFE65100)),
          ],
          if (_mode == ItemSupplyMode.delayed) ...[
            const SizedBox(height: 9),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event_rounded),
              label: Text(_readyAt == null ? 'انتخاب تاریخ تأمین این قلم' : 'تاریخ تأمین: ${formatJalaliDate(_readyAt!)}'),
            ),
          ] else if (_mode == ItemSupplyMode.available && _readyAt != null) ...[
            const SizedBox(height: 9),
            _dateInfo('تاریخ آماده‌سازی اعلام‌شده', _readyAt!, const Color(0xFF159B68)),
          ],
          if (_mode != ItemSupplyMode.unavailable) ...[
            const SizedBox(height: 10),
            TextField(controller: _price, keyboardType: TextInputType.number, inputFormatters: [ThousandsSeparatorInputFormatter()], decoration: const InputDecoration(labelText: 'قیمت واحد (تومان)', prefixIcon: Icon(Icons.payments_outlined), isDense: true)),
          ],
          const SizedBox(height: 10),
          DropdownButtonFormField<OrderItemStatus>(
            value: _status,
            decoration: const InputDecoration(labelText: 'وضعیت انجام این قلم', prefixIcon: Icon(Icons.local_shipping_outlined), isDense: true),
            items: OrderItemStatus.values
                .where((candidate) =>
                    candidate == _status ||
                    _status.canAdvanceTo(candidate))
                .map((candidate) => DropdownMenuItem(
                      value: candidate,
                      child: Text(_statusLabel(candidate)),
                    ))
                .toList(),
            onChanged: (v) { if (v != null) setState(() => _status = v); },
          ),
          const SizedBox(height: 10),
          TextField(controller: _note, minLines: 1, maxLines: 3, decoration: const InputDecoration(labelText: 'توضیحات این قلم برای مشتری', prefixIcon: Icon(Icons.notes_rounded), isDense: true)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
              label: const Text('ذخیره تغییرات این قلم', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateInfo(String title, DateTime date, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(color: color.withOpacity(.10), borderRadius: BorderRadius.circular(10)),
    child: Row(children: [
      Icon(Icons.event_available_rounded, color: color, size: 18),
      const SizedBox(width: 8),
      Expanded(child: Text('$title: ${formatJalaliDate(date)}', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12))),
    ]),
  );
}
