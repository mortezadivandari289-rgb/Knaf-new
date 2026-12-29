import 'package:flutter/material.dart';
import '../models/address.dart';
import '../services/address_store.dart';
import '../theme/app_theme.dart';

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  Future<void> _edit(BuildContext context, {DeliveryAddress? existing}) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final addr = TextEditingController(text: existing?.fullAddress ?? '');
    final phone = TextEditingController(text: existing?.phone ?? '');
    var isDefault = existing?.isDefault ?? false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'آدرس جدید' : 'ویرایش آدرس'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'عنوان (مثلاً منزل)'),
                ),
                TextField(
                  controller: addr,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'آدرس کامل'),
                ),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'تلفن (اختیاری)'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('آدرس پیش‌فرض'),
                  value: isDefault,
                  onChanged: (v) => setLocal(() => isDefault = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
          ],
        ),
      ),
    );

    if (ok != true) return;
    final t = title.text.trim();
    final a = addr.text.trim();
    if (t.isEmpty || a.isEmpty) return;

    if (existing == null) {
      await AddressStore.instance.add(DeliveryAddress(
        id: 'addr_${DateTime.now().millisecondsSinceEpoch}',
        title: t,
        fullAddress: a,
        phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
        isDefault: isDefault,
      ));
    } else {
      await AddressStore.instance.update(existing.copyWith(
        title: t,
        fullAddress: a,
        phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
        isDefault: isDefault,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('آدرس‌های تحویل')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(context),
        child: const Icon(Icons.add),
      ),
      body: AnimatedBuilder(
        animation: AddressStore.instance,
        builder: (context, _) {
          final list = AddressStore.instance.addresses;
          if (list.isEmpty) {
            return const Center(child: Text('هنوز آدرسی ثبت نشده'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final a = list[index];
              return Card(
                child: ListTile(
                  title: Row(
                    children: [
                      Expanded(child: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold))),
                      if (a.isDefault)
                        Chip(
                          label: const Text('پیش‌فرض', style: TextStyle(fontSize: 11)),
                          backgroundColor: AppColors.primaryLight,
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  subtitle: Text(
                    '${a.fullAddress}${a.phone != null ? '\n${a.phone}' : ''}',
                  ),
                  isThreeLine: a.phone != null,
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') await _edit(context, existing: a);
                      if (v == 'default') await AddressStore.instance.setDefault(a.id);
                      if (v == 'delete') await AddressStore.instance.remove(a.id);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                      PopupMenuItem(value: 'default', child: Text('تنظیم به‌عنوان پیش‌فرض')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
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
