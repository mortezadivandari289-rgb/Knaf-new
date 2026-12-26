import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';

// Customer profile features are stored locally until account sync is available.
class CustomerAddress {
  final String id;
  final String title;
  final String recipient;
  final String phone;
  final String city;
  final String details;
  final String postalCode;
  final bool isDefault;

  const CustomerAddress({
    required this.id,
    required this.title,
    required this.recipient,
    required this.phone,
    required this.city,
    required this.details,
    required this.postalCode,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'recipient': recipient,
        'phone': phone,
        'city': city,
        'details': details,
        'postalCode': postalCode,
        'isDefault': isDefault,
      };

  factory CustomerAddress.fromJson(Map<String, dynamic> json) {
    return CustomerAddress(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      recipient: json['recipient'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      city: json['city'] as String? ?? '',
      details: json['details'] as String? ?? '',
      postalCode: json['postalCode'] as String? ?? '',
      isDefault: json['isDefault'] == true,
    );
  }

  CustomerAddress copyWith({bool? isDefault}) => CustomerAddress(
        id: id,
        title: title,
        recipient: recipient,
        phone: phone,
        city: city,
        details: details,
        postalCode: postalCode,
        isDefault: isDefault ?? this.isDefault,
      );
}

class CustomerAddressScreen extends StatefulWidget {
  const CustomerAddressScreen({super.key});

  @override
  State<CustomerAddressScreen> createState() => _CustomerAddressScreenState();
}

class _CustomerAddressScreenState extends State<CustomerAddressScreen> {
  List<CustomerAddress> _items = [];
  bool _loading = true;

  String get _storageKey =>
      'customer_addresses_${Session.instance.localUserKey}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storageKey) ?? [];
    final loaded = <CustomerAddress>[];
    for (final value in raw) {
      try {
        loaded.add(CustomerAddress.fromJson(
          jsonDecode(value) as Map<String, dynamic>,
        ));
      } catch (_) {
        // Ignore a malformed local address entry and keep valid entries.
      }
    }
    if (!mounted) return;
    setState(() {
      _items = loaded;
      _loading = false;
    });
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      _items.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  Future<void> _editAddress([CustomerAddress? existing]) async {
    final result = await showModalBottomSheet<CustomerAddress>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _AddressForm(address: existing),
    );
    if (result == null || !mounted) return;

    setState(() {
      if (result.isDefault || _items.isEmpty) {
        _items = _items.map((item) => item.copyWith(isDefault: false)).toList();
      }
      final index = _items.indexWhere((item) => item.id == result.id);
      final saved = result.copyWith(
        isDefault: result.isDefault || _items.isEmpty,
      );
      if (index < 0) {
        _items.add(saved);
      } else {
        _items[index] = saved;
      }
    });
    await _persist();
    if (mounted) {
      AppDialogs.success(
        context,
        existing == null ? 'آدرس ذخیره شد' : 'آدرس ویرایش شد',
      );
    }
  }

  Future<void> _deleteAddress(CustomerAddress address) async {
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'حذف آدرس',
      message: 'آدرس «${address.title}» حذف شود؟',
      confirmText: 'حذف',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _items.removeWhere((item) => item.id == address.id);
      if (_items.isNotEmpty && !_items.any((item) => item.isDefault)) {
        _items[0] = _items[0].copyWith(isDefault: true);
      }
    });
    await _persist();
    if (mounted) AppDialogs.success(context, 'آدرس حذف شد');
  }

  Future<void> _setDefault(CustomerAddress address) async {
    setState(() {
      _items = _items
          .map((item) => item.copyWith(isDefault: item.id == address.id))
          .toList();
    });
    await _persist();
    if (mounted) AppDialogs.success(context, 'آدرس پیش‌فرض تغییر کرد');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('آدرس‌های من')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editAddress(),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('افزودن آدرس'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.location_off_outlined,
                            size: 58, color: AppColors.primary),
                        SizedBox(height: 12),
                        Text('هنوز آدرسی ثبت نکرده‌اید'),
                        SizedBox(height: 8),
                        Text(
                          'برای ثبت سفارش سریع‌تر، آدرس خود را اضافه کنید.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _items.length,
                  itemBuilder: (context, index) {
                    final address = _items[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    address.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                if (address.isDefault)
                                  const Chip(
                                    avatar: Icon(Icons.check_circle, size: 16),
                                    label: Text('پیش‌فرض'),
                                  ),
                              ],
                            ),
                            Text('${address.recipient} · ${address.phone}'),
                            const SizedBox(height: 5),
                            Text('${address.city}، ${address.details}'),
                            if (address.postalCode.isNotEmpty)
                              Text('کدپستی: ${address.postalCode}'),
                            const Divider(),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                if (!address.isDefault)
                                  TextButton(
                                    onPressed: () => _setDefault(address),
                                    child: const Text('پیش‌فرض'),
                                  ),
                                TextButton(
                                  onPressed: () => _editAddress(address),
                                  child: const Text('ویرایش'),
                                ),
                                TextButton(
                                  onPressed: () => _deleteAddress(address),
                                  child: const Text(
                                    'حذف',
                                    style: TextStyle(color: AppColors.error),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _AddressForm extends StatefulWidget {
  final CustomerAddress? address;

  const _AddressForm({this.address});

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _recipient;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _details;
  late final TextEditingController _postalCode;
  bool _isDefault = false;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _title = TextEditingController(text: address?.title ?? 'خانه');
    _recipient = TextEditingController(text: address?.recipient ?? '');
    _phone = TextEditingController(
      text: address?.phone ?? Session.instance.phone,
    );
    _city = TextEditingController(text: address?.city ?? '');
    _details = TextEditingController(text: address?.details ?? '');
    _postalCode = TextEditingController(text: address?.postalCode ?? '');
    _isDefault = address?.isDefault ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _recipient.dispose();
    _phone.dispose();
    _city.dispose();
    _details.dispose();
    _postalCode.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        validator: (value) => value == null || value.trim().isEmpty
            ? '$label را وارد کنید'
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          18,
          18,
          MediaQuery.of(context).viewInsets.bottom + 18,
        ),
        child: SingleChildScrollView(
          child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.address == null ? 'افزودن آدرس' : 'ویرایش آدرس',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              _field(_title, 'عنوان آدرس'),
              _field(_recipient, 'نام تحویل‌گیرنده'),
              _field(_phone, 'شماره تماس',
                  keyboardType: TextInputType.phone),
              _field(_city, 'استان و شهر'),
              _field(_details, 'نشانی کامل', maxLines: 3),
              _field(_postalCode, 'کد پستی',
                  keyboardType: TextInputType.number),
              CheckboxListTile(
                value: _isDefault,
                onChanged: (value) =>
                    setState(() => _isDefault = value ?? false),
                title: const Text('ثبت به‌عنوان آدرس پیش‌فرض'),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  final address = CustomerAddress(
                    id: widget.address?.id ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    title: _title.text.trim(),
                    recipient: _recipient.text.trim(),
                    phone: _phone.text.trim(),
                    city: _city.text.trim(),
                    details: _details.text.trim(),
                    postalCode: _postalCode.text.trim(),
                    isDefault: _isDefault,
                  );
                  Navigator.pop(context, address);
                },
                child: const Text('ذخیره آدرس'),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

class CustomerSettingsScreen extends StatefulWidget {
  const CustomerSettingsScreen({super.key});

  @override
  State<CustomerSettingsScreen> createState() =>
      _CustomerSettingsScreenState();
}

class _CustomerSettingsScreenState extends State<CustomerSettingsScreen> {
  final TextEditingController _name = TextEditingController();
  bool _loading = true;

  String get _storageKey =>
      'customer_display_name_${Session.instance.localUserKey}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _name.text = prefs.getString(_storageKey) ?? '';
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      AppDialogs.error(context, 'نام نمایشی را وارد کنید');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, _name.text.trim());
    if (mounted) AppDialogs.success(context, 'نام نمایشی ذخیره شد');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('تنظیمات حساب')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'اطلاعات نمایشی حساب',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _name,
                          decoration: const InputDecoration(
                            labelText: 'نام نمایشی',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 10),
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'شماره موبایل',
                            prefixIcon: Icon(Icons.phone_android_outlined),
                          ),
                          child: Text(
                            Session.instance.phone.isEmpty
                                ? 'در این نشست ثبت نشده'
                                : Session.instance.phone,
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _save,
                          child: const Text('ذخیره تغییرات'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('توجه'),
                    subtitle: Text(
                      'این نسخه ورود آزمایشی دارد؛ نام نمایشی فقط روی همین دستگاه ذخیره می‌شود و هنوز به حساب سرور متصل نیست. تغییر رمز عبور پس از راه‌اندازی احراز هویت فعال خواهد شد.',
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class CustomerHelpScreen extends StatelessWidget {
  const CustomerHelpScreen({super.key});

  static const Map<String, String> _faqs = {
    'چطور سفارش ثبت کنم؟':
        'از بخش خانه کالاها را انتخاب و به سبد خرید اضافه کنید؛ سپس در سبد خرید تعداد و تاریخ موردنیاز را مشخص و سفارش را ثبت کنید.',
    'چطور سفارش را پیگیری کنم؟':
        'از نوار پایین وارد «سفارش‌های من» شوید و وضعیت و جزئیات سفارش را ببینید.',
    'چطور تاریخ دریافت کالا را مشخص کنم؟':
        'در سبد خرید برای هر کالا جداگانه گزینه تعیین تاریخ موردنیاز را انتخاب کنید.',
    'قیمت سفارش چه زمانی مشخص می‌شود؟':
        'پس از ثبت سفارش، فروشنده قیمت را اعلام می‌کند و سفارش برای تأیید شما نمایش داده می‌شود.',
    'چطور آدرس ثبت کنم؟':
        'از پروفایل وارد «آدرس‌ها» شوید و آدرس جدید را ثبت کنید. فعلاً آدرس‌ها روی همین دستگاه نگهداری می‌شوند.',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('راهنما و پشتیبانی')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.support_agent_rounded,
                    color: AppColors.primary,
                    size: 36,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'راهنمای ایران سقف',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text('پاسخ پرسش‌های متداول استفاده از برنامه'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ..._faqs.entries.map(
            (entry) => Card(
              child: ExpansionTile(
                title: Text(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(entry.value),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.contact_support_outlined),
              title: Text('ارتباط با پشتیبانی'),
              subtitle: Text(
                'راه ارتباطی رسمی هنوز در برنامه تعریف نشده است؛ پس از دریافت شماره یا شناسه پشتیبانی، این بخش تکمیل می‌شود.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
