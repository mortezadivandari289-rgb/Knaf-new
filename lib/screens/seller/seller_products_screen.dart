import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/product_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialogs.dart';

class SellerProductsScreen extends StatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  State<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

class _SellerProductsScreenState extends State<SellerProductsScreen> {
  String? _main;
  String? _sub;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    ProductStore.instance.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ProductStore.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  Future<void> _edit(Product p) async {
    final name = TextEditingController(text: p.name);
    final code = TextEditingController(text: p.code);
    final cat = TextEditingController(text: p.category);
    final sub = TextEditingController(text: p.subCategory);
    final unit = TextEditingController(text: p.unit);
    final desc = TextEditingController(text: p.description);
    final stock = TextEditingController(text: p.stock.toString());
    final threshold = TextEditingController(text: p.lowStockThreshold.toString());

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ویرایش کالا'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'نام')),
              TextField(controller: code, decoration: const InputDecoration(labelText: 'کد')),
              TextField(controller: cat, decoration: const InputDecoration(labelText: 'گروه اصلی')),
              TextField(controller: sub, decoration: const InputDecoration(labelText: 'گروه فرعی')),
              TextField(controller: unit, decoration: const InputDecoration(labelText: 'واحد')),
              TextField(controller: desc, decoration: const InputDecoration(labelText: 'توضیحات')),
              TextField(
                controller: stock,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'موجودی فعلی (${p.unit})'),
              ),
              TextField(
                controller: threshold,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'هشدار کمبود موجودی در حداقل'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
        ],
      ),
    );

    if (ok == true) {
      final stockValue = int.tryParse(stock.text.trim());
      final thresholdValue = int.tryParse(threshold.text.trim());
      if (stockValue == null || stockValue < 0 ||
          thresholdValue == null || thresholdValue < 0) {
        if (mounted) AppDialogs.error(context, 'موجودی و حد هشدار باید عدد صحیح نامنفی باشند.');
      } else {
        try {
          await ProductStore.instance.updateProduct(p.copyWith(
            name: name.text.trim(),
            code: code.text.trim(),
            category: cat.text.trim(),
            subCategory: sub.text.trim(),
            unit: unit.text.trim(),
            description: desc.text.trim(),
            stock: stockValue,
            lowStockThreshold: thresholdValue,
          ));
          if (mounted) {
            AppDialogs.success(
              context,
              ProductStore.instance.isCloudEnabled
                  ? 'اطلاعات و موجودی کالا ذخیره و همگام‌سازی شد.'
                  : 'اطلاعات روی همین دستگاه ذخیره شد.',
            );
          }
        } catch (_) {
          if (mounted) AppDialogs.error(
            context,
            'اطلاعات روی دستگاه ذخیره شد، اما همگام‌سازی ابری ناموفق بود. اتصال و تنظیمات پایگاه داده را بررسی کنید.',
          );
        }
      }
      if (mounted) setState(() {});
    }
    name.dispose();
    code.dispose();
    cat.dispose();
    sub.dispose();
    unit.dispose();
    desc.dispose();
    stock.dispose();
    threshold.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ProductStore.instance;
    final mains = store.mainCategories;
    final subs = _main == null ? <String>[] : store.subCategoriesOf(_main!);
    final list = store.filtered(main: _main, sub: _sub, query: _search.text);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('کالاها (${store.products.length})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'جستجوی نام یا کد',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: const Text('همه'),
                    selected: _main == null,
                    onSelected: (_) => setState(() {
                      _main = null;
                      _sub = null;
                    }),
                  ),
                ),
                ...mains.map((m) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(m),
                        selected: _main == m,
                        onSelected: (_) => setState(() {
                          _main = m;
                          _sub = null;
                        }),
                      ),
                    )),
              ],
            ),
          ),
          if (_main != null)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: const Text('همه زیرگروه‌ها'),
                      selected: _sub == null,
                      onSelected: (_) => setState(() => _sub = null),
                    ),
                  ),
                  ...subs.map((s) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(s),
                          selected: _sub == s,
                          onSelected: (_) => setState(() => _sub = s),
                        ),
                      )),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, index) {
                final p = list[index];
                return ListTile(
                  title: Text(p.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${p.code} · ${p.category} / ${p.subCategory}'),
                      Text('موجودی: ${p.stock} ${p.unit}'),
                      if (p.stock <= p.lowStockThreshold)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  size: 16, color: AppColors.error),
                              const SizedBox(width: 4),
                              Text('موجودی کم — حد هشدار: ${p.lowStockThreshold}',
                                  style: TextStyle(
                                      color: AppColors.error,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    tooltip: 'ویرایش موجودی و مشخصات',
                    icon: const Icon(Icons.edit),
                    onPressed: () => _edit(p),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
