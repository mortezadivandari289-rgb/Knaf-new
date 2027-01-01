import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../models/order.dart';
import '../models/address.dart';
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
  final Map<String, TextEditingController> _customerItemNotes = {};

  TextEditingController _itemNoteController(OrderItem item) => _customerItemNotes.putIfAbsent(
    item.id, () => TextEditingController(text: item.customerItemNote ?? ''),
  );

  Future<void> _pickCustomerItemDate(Order order, OrderItem item) async {
    final now = Jalali.now();
    final picked = await showPersianDatePicker(
      context: context,
      initialDate: item.customerRequestedAt == null ? now : Jalali.fromDateTime(item.customerRequestedAt!),
      firstDate: now,
      lastDate: Jalali.fromDateTime(DateTime.now().add(const Duration(days: 365))),
    );
    if (picked == null || !mounted) return;
    final date = picked.toDateTime();
    final updated = OrderStore.instance.customerEditPendingItem(
      orderId: order.id, itemId: item.id, quantity: item.quantity,
      requestedAt: DateTime(date.year, date.month, date.day),
    );
    if (updated != null && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تاریخ درخواستی برای فروشنده ارسال شد.')));
  }

  void _changeCustomerItemQuantity(Order order, OrderItem item, int quantity) {
    final updated = OrderStore.instance.customerEditPendingItem(
      orderId: order.id, itemId: item.id, quantity: quantity,
      requestedAt: item.customerRequestedAt,
      clearRequestedAt: item.customerRequestedAt == null,
    );
    if (updated != null && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعداد جدید برای فروشنده ارسال شد.')));
  }

  @override
  void dispose() {
    _confirmNoteCtrl.dispose();
    for (final controller in _customerItemNotes.values) { controller.dispose(); }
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

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _itemDateChanged(OrderItem item) {
    if (item.supplyMode == ItemSupplyMode.unavailable) return true;
    if (item.supplyMode == ItemSupplyMode.delayed) return true;
    if (item.customerRequestedAt != null &&
        item.readyAt != null &&
        !_sameDay(item.customerRequestedAt, item.readyAt)) {
      return true;
    }
    return false;
  }

  int _changedItemCount(Order order) {
    return order.items.where(_itemDateChanged).length;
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
        final changedCount = _changedItemCount(order);

        final items = List<OrderItem>.from(order.items);
        if (isCustomer && order.status != OrderStatus.pendingPrice) {
          items.sort((a, b) {
            final ca = _itemDateChanged(a) ? 0 : 1;
            final cb = _itemDateChanged(b) ? 0 : 1;
            return ca.compareTo(cb);
          });
        }

        final showConfirmBar = isCustomer && order.status == OrderStatus.priced;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text(order.orderNumber)),
          body: ListView(
            padding: EdgeInsets.fromLTRB(16, 16, 16, showConfirmBar ? 120 : 16),
            children: [
              Card(
                child: ListTile(
                  title: Text(isCustomer ? order.status.label : order.status.sellerLabel),
                  subtitle: Text('ثبت: ${formatJalaliDateTime(order.createdAt)}'),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(
                    order.deliveryType == DeliveryType.pickup
                        ? Icons.storefront_outlined
                        : Icons.location_on_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(order.deliveryAddressTitle?.isNotEmpty == true ? order.deliveryAddressTitle! : order.deliveryType.label),
                  subtitle: order.deliveryType == DeliveryType.delivery &&
                          (order.deliveryAddressText?.isNotEmpty ?? false)
                      ? Text(order.deliveryAddressText!)
                      : null,
                ),
              ),
              if (!isCustomer &&
                  (order.status == OrderStatus.confirmed ||
                      order.status == OrderStatus.preparing ||
                      order.status == OrderStatus.ready ||
                      order.status == OrderStatus.delivered)) ...[
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: DropdownButtonFormField<OrderStatus>(
                      value: order.status,
                      decoration: const InputDecoration(
                        labelText: 'وضعیت سفارش برای مشتری',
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
                      onChanged: (value) async {
                        if (value == null || value == order.status) return;
                        final send = await AppDialogs.confirm(
                          context,
                          title: 'ارسال تغییر وضعیت به مشتری',
                          message: 'وضعیت سفارش به «${value.sellerLabel}» تغییر می‌کند و اعلان آن برای مشتری ثبت می‌شود. ادامه می‌دهید؟',
                          confirmText: 'تأیید و اطلاع‌رسانی',
                        );
                        if (!send || !mounted) return;
                        final updated = OrderStore.instance.updateStatus(order.id, value);
                        if (updated != null && mounted) {
                          AppDialogs.success(context, 'وضعیت تغییر کرد و اعلان مشتری ثبت شد.');
                        } else if (mounted) {
                          AppDialogs.error(context, 'تغییر وضعیت انجام نشد.');
                        }
                      },
                    ),
                  ),
                ),
              ],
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
              if (isCustomer &&
                  order.status != OrderStatus.pendingPrice &&
                  changedCount > 0) ...[
                const SizedBox(height: 10),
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
                          changedCount == 1
                              ? 'فروشنده برای ۱ قلم وضعیت یا تاریخ آماده‌سازی اعلام کرده — قبل از تأیید بررسی کنید'
                              : 'فروشنده برای $changedCount قلم وضعیت یا تاریخ آماده‌سازی اعلام کرده — قبل از تأیید بررسی کنید',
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
              ],
              const SizedBox(height: 8),
              ...items.map((item) {
                final selectedStatus = _pendingItemStatuses[item.id] ?? item.status;
                final statusLabel = switch (item.status) {
                  OrderItemStatus.pending => 'در انتظار آماده‌سازی',
                  OrderItemStatus.preparing => 'در حال آماده‌سازی',
                  OrderItemStatus.ready => 'آماده شده',
                  OrderItemStatus.completed => 'تحویل شده',
                };
                final changed = _itemDateChanged(item);
                final modeColor = switch (item.supplyMode) {
                  ItemSupplyMode.available => const Color(0xFF2E7D32),
                  ItemSupplyMode.delayed => const Color(0xFFEF6C00),
                  ItemSupplyMode.unavailable => const Color(0xFFC62828),
                };

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: changed && isCustomer ? 3 : 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: changed && isCustomer ? modeColor : Colors.transparent,
                      width: changed && isCustomer ? 1.5 : 0,
                    ),
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    title: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('تعداد: ${item.quantity}  ·  $statusLabel', maxLines: 2, overflow: TextOverflow.ellipsis),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('جزئیات کالا', style: TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text('تعداد: ${item.quantity} · وضعیت: $statusLabel'),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: modeColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'تأمین: ${item.supplyMode.customerLabel}',
                                  style: TextStyle(
                                    color: modeColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              if (item.customerRequestedAt != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'درخواست شما: ${formatJalaliDate(item.customerRequestedAt!)}',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF5A7A8C)),
                                ),
                              ],
                              if (item.readyAt != null &&
                                  item.supplyMode != ItemSupplyMode.unavailable) ...[
                                const SizedBox(height: 4),
                                Text(
                                  item.supplyMode == ItemSupplyMode.delayed
                                      ? 'پاسخ فروشنده: ${formatJalaliDate(item.readyAt!)}'
                                      : 'پاسخ فروشنده: ${formatJalaliDateTime(item.readyAt!)}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: changed ? modeColor : const Color(0xFF2E7D32),
                                  ),
                                ),
                              ],
                              if (item.supplyNote != null && item.supplyNote!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(item.supplyNote!, style: const TextStyle(fontSize: 12)),
                              ],
                              if (item.unitPrice != null) ...[
                                const SizedBox(height: 4),
                                Text('قیمت واحد: ${_formatPrice(item.unitPrice)}'),
                              ],
                              if (item.lineTotal != null)
                                Text('جمع قلم: ${_formatPrice(item.lineTotal)}'),
                            ],
                          ),
                          isThreeLine: true,
                        ),
                        if (isCustomer && order.status == OrderStatus.pendingPrice) ...[
                          const SizedBox(height: 8),
                          Row(children: [
                            const Text('ویرایش تعداد:'),
                            IconButton(onPressed: item.quantity > 1 ? () => _changeCustomerItemQuantity(order, item, item.quantity - 1) : null, icon: const Icon(Icons.remove_circle_outline)),
                            Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w900)),
                            IconButton(onPressed: () => _changeCustomerItemQuantity(order, item, item.quantity + 1), icon: const Icon(Icons.add_circle_outline)),
                          ]),
                          OutlinedButton.icon(
                            onPressed: () => _pickCustomerItemDate(order, item),
                            icon: const Icon(Icons.event_available_outlined),
                            label: Text(item.customerRequestedAt == null ? 'تعیین تاریخ موردنیاز' : 'تغییر تاریخ: ${formatJalaliDate(item.customerRequestedAt!)}'),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () async {
                                final confirmed = await AppDialogs.confirm(context, title: 'حذف قلم از سفارش', message: '«${item.productName}» از این سفارش حذف شود؟', confirmText: 'حذف', destructive: true);
                                if (!confirmed || !mounted) return;
                                final updated = OrderStore.instance.customerRemovePendingItem(orderId: order.id, itemId: item.id);
                                if (updated == null && mounted) AppDialogs.error(context, 'حذف قلم انجام نشد.');
                              },
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                              label: const Text('حذف این قلم', style: TextStyle(color: AppColors.error)),
                            ),
                          ),
                        ],
                        if (isCustomer && (order.status == OrderStatus.pendingPrice || order.status == OrderStatus.priced)) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: _itemNoteController(item),
                            minLines: 1,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'توضیحات اختیاری درباره این قلم',
                              hintText: 'اگر نکته‌ای دارید برای فروشنده بنویسید…',
                              prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                              isDense: true,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () {
                                final updated = OrderStore.instance.customerSetItemNote(
                                  orderId: order.id,
                                  itemId: item.id,
                                  note: _itemNoteController(item).text,
                                );
                                if (updated == null && mounted) {
                                  AppDialogs.error(context, 'ثبت توضیح انجام نشد.');
                                } else if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('توضیح برای فروشنده ثبت شد.')));
                                }
                              },
                              icon: const Icon(Icons.send_rounded, size: 17),
                              label: const Text('ارسال توضیح به فروشنده'),
                            ),
                          ),
                        ],
                        if (!isCustomer &&
                            order.status != OrderStatus.pendingPrice &&
                            order.status != OrderStatus.priced) ...[
                          DropdownButtonFormField<OrderItemStatus>(
                            value: selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'وضعیت این کالا',
                              isDense: true,
                            ),
                            items: OrderItemStatus.values
                                .where((candidate) =>
                                    candidate == item.status ||
                                    item.status.canAdvanceTo(candidate))
                                .map((candidate) => DropdownMenuItem(
                                      value: candidate,
                                      child: Text(candidate.label),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => _pendingItemStatuses[item.id] = value);
                            },
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: selectedStatus == item.status
                                ? null
                                : () async {
                                    final send = await AppDialogs.confirm(
                                      context,
                                      title: 'ارسال وضعیت کالا به مشتری',
                                      message: 'وضعیت این قلم تغییر می‌کند و اعلان برای مشتری ثبت می‌شود. ادامه می‌دهید؟',
                                      confirmText: 'تأیید و ارسال',
                                    );
                                    if (!send || !mounted) return;
                                    final updated = OrderStore.instance.updateItemStatus(
                                      orderId: order.id,
                                      itemId: item.id,
                                      status: selectedStatus,
                                    );
                                    if (updated != null && mounted) {
                                      AppDialogs.success(context, 'وضعیت به‌روز شد و اعلان مشتری ثبت شد.');
                                    } else if (mounted) {
                                      AppDialogs.error(context, 'تغییر وضعیت انجام نشد.');
                                    }
                                  },
                            child: const Text('ذخیره وضعیت قلم'),
                          ),
                        ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (order.quotedTotal != null) ...[
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    title: const Text('جمع قابل پرداخت'),
                    trailing: Text(
                      _formatPrice(order.quotedTotal),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                  ),
                ),
              ],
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
              if (showConfirmBar) ...[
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
              ],
            ],
          ),
          bottomNavigationBar: showConfirmBar
              ? SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 12,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (order.quotedTotal != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('جمع قابل پرداخت', style: TextStyle(fontWeight: FontWeight.w700)),
                                Text(
                                  _formatPrice(order.quotedTotal),
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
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
                                AppDialogs.success(context, 'سفارش تأیید شد و فروشنده مطلع شد.');
                              } else if (mounted) {
                                AppDialogs.error(context, 'تأیید سفارش انجام نشد؛ جزئیات سفارش را بررسی کنید.');
                              }
                            },
                            child: const Text('تأیید نهایی سفارش'),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}
