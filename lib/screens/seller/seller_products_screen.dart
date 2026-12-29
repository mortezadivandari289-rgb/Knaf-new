import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/product_store.dart';
import '../../theme/app_theme.dart';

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
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _formatPrice(double price) {
    final str = price.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(',');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  Future<void> _edit(Product p) async {
    final name = TextEditingController(text: p.name);
    final code = TextEditingController(text: p.code);
    final cat = TextEditingController(text: p.category);
    final sub = TextEditingController(text: p.subCategory);
    final unit = TextEditingController(text: p.unit);
    final desc = TextEditingController(text: p.description);
    final price = TextEditingController(
        text: p.price > 0 ? p.price.toStringAsFixed(0) : '');
    final stock = TextEditingController(text: p.stock.toString());
    var available = p.isAvailable;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('ویرایش کالا (فروشنده)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'نام')),
                TextField(controller: code, decoration: const InputDecoration(labelText: 'کد')),
                TextField(controller: cat, decoration: const InputDecoration(labelText: 'گروه اصلی')),
                TextField(controller: sub, decoration: const InputDecoration(labelText: 'گروه فرعی')),
                TextField(controller: unit, decoration: const InputDecoration(labelText: 'واحد')),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'قیمت پایه (تومان) — فقط فروشنده',
                  ),
                ),
                TextField(
                  controller: stock,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'موجودی انبار — فقط فروشنده',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('فعال در فروش'),
                  value: available,
                  onChanged: (v) => setLocal(() => available = v),
                ),
                TextField(controller: desc, decoration: const InputDecoration(labelText: 'توضیحات')),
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

    if (ok == true) {
      await ProductStore.instance.updateProduct(p.copyWith(
        name: name.text.trim(),
        code: code.text.trim(),
        category: cat.text.trim(),
        subCategory: sub.text.trim(),
        unit: unit.text.trim(),
        description: desc.text.trim(),
        price: double.tryParse(price.text.replaceAll(',', '').trim()) ?? 0,
        stock: int.tryParse(stock.text.trim()) ?? 0,
        isAvailable: available,
      ));
      setState(() {});
    }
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'قیمت و موجودی فقط برای فروشنده قابل مشاهده است',
                style: TextStyle(fontSize: 11, color: AppColors.grey),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, index) {
                final p = list[index];
                return ListTile(
                  title: Text(p.name),
                  subtitle: Text(
                    '${p.code} · ${p.category} / ${p.subCategory}\n'
                    'قیمت: ${_formatPrice(p.price)} · موجودی: ${p.stock} ${p.unit}'
                    '${p.isAvailable ? '' : ' · غیرفعال'}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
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
