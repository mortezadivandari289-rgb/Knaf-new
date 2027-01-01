import 'package:flutter/material.dart';
import '../../widgets/product_photo.dart';
import '../../models/product.dart';
import '../../services/product_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialogs.dart';

class SellerProductsScreen extends StatefulWidget {
  final bool embedded;
  const SellerProductsScreen({super.key, this.embedded = false});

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

  Future<void> _add() async {
    final name = TextEditingController();
    final code = TextEditingController();
    final unit = TextEditingController(text: 'عدد');
    final desc = TextEditingController();
    final categories = ProductStore.instance.mainCategories;
    String? selectedCategory = _main != null && categories.contains(_main)
        ? _main
        : (categories.isNotEmpty ? categories.first : null);
    var subCategories = selectedCategory == null
        ? <String>[]
        : ProductStore.instance.subCategoriesOf(selectedCategory!);
    String? selectedSubCategory = subCategories.isNotEmpty
        ? (subCategories.contains('عمومی') ? 'عمومی' : subCategories.first)
        : 'عمومی';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('افزودن کالا'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'نام کالا')),
              TextField(controller: code, decoration: const InputDecoration(labelText: 'کد کالا')),
              const SizedBox(height: 8),
              if (categories.isEmpty)
                const Text('ابتدا از بخش مدیریت گروه‌ها یک گروه اصلی بسازید.')
              else
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'گروه اصلی'),
                  items: categories.map((value) => DropdownMenuItem(
                    value: value, child: Text(value, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setDialogState(() {
                      selectedCategory = value;
                      subCategories = ProductStore.instance.subCategoriesOf(value);
                      selectedSubCategory = subCategories.contains('عمومی')
                          ? 'عمومی'
                          : (subCategories.isNotEmpty ? subCategories.first : 'عمومی');
                    });
                  },
                ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: selectedSubCategory ?? 'عمومی',
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'گروه فرعی / دسته‌بندی'),
                items: (subCategories.isEmpty ? <String>['عمومی'] : subCategories)
                    .map((value) => DropdownMenuItem(
                      value: value, child: Text(value, overflow: TextOverflow.ellipsis),
                    )).toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => selectedSubCategory = value);
                },
              ),
              TextField(controller: unit, decoration: const InputDecoration(labelText: 'واحد')),
              TextField(controller: desc, decoration: const InputDecoration(labelText: 'توضیحات')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            ElevatedButton(
              onPressed: categories.isEmpty ? null : () => Navigator.pop(ctx, true),
              child: const Text('افزودن'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      if (name.text.trim().isEmpty || selectedCategory == null) {
        if (mounted) AppDialogs.error(context, 'نام کالا و گروه اصلی الزامی است');
      } else {
        try {
          await ProductStore.instance.addProduct(Product(
            id: 'prd_${DateTime.now().microsecondsSinceEpoch}',
            name: name.text.trim(),
            code: code.text.trim(),
            category: selectedCategory!,
            subCategory: selectedSubCategory ?? 'عمومی',
            unit: unit.text.trim().isEmpty ? 'عدد' : unit.text.trim(),
            description: desc.text.trim(),
          ));
          if (mounted) AppDialogs.success(context, 'کالا اضافه شد');
        } catch (_) {
          if (mounted) AppDialogs.error(context, 'ذخیره کالا ناموفق بود');
        }
      }
    }
    name.dispose(); code.dispose(); unit.dispose(); desc.dispose();
  }

  Future<void> _manageCategories() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> addSub(String main) async {
            final ctrl = TextEditingController();
            final ok = await showDialog<bool>(
              context: dialogContext,
              builder: (ctx) => AlertDialog(
                title: Text('افزودن زیرگروه به $main'),
                content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'نام زیرگروه')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
                  ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('افزودن')),
                ],
              ),
            );
            if (ok == true && ctrl.text.trim().isNotEmpty) {
              await ProductStore.instance.addSubCategory(main, ctrl.text);
              setDialogState(() {});
            }
            ctrl.dispose();
          }

          Future<void> addMain() async {
            final ctrl = TextEditingController();
            final ok = await showDialog<bool>(
              context: dialogContext,
              builder: (ctx) => AlertDialog(
                title: const Text('افزودن گروه اصلی'),
                content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'نام گروه')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
                  ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('افزودن')),
                ],
              ),
            );
            if (ok == true && ctrl.text.trim().isNotEmpty) {
              final newCategory = ctrl.text.trim();
              await ProductStore.instance.addCategory(newCategory);
              setDialogState(() {});
              if (mounted) AppDialogs.success(context, 'گروه اضافه شد');
              if (dialogContext.mounted) {
                // بلافاصله پس از ساخت گروه اصلی، امکان ساخت زیرگروه همان گروه باز می‌شود.
                await addSub(newCategory);
              }
            }
            ctrl.dispose();
          }

          Future<void> renameMain(String category) async {
            final ctrl = TextEditingController(text: category);
            final ok = await showDialog<bool>(
              context: dialogContext,
              builder: (ctx) => AlertDialog(
                title: const Text('ویرایش گروه اصلی'),
                content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'نام جدید')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
                  ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
                ],
              ),
            );
            if (ok == true && ctrl.text.trim().isNotEmpty) {
              await ProductStore.instance.renameCategory(category, ctrl.text);
              if (_main == category) _main = ctrl.text.trim();
              setDialogState(() {});
              if (mounted) setState(() {});
            }
            ctrl.dispose();
          }

          Future<void> renameSub(String main, String sub) async {
            final ctrl = TextEditingController(text: sub);
            final ok = await showDialog<bool>(
              context: dialogContext,
              builder: (ctx) => AlertDialog(
                title: const Text('ویرایش زیرگروه'),
                content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'نام جدید')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
                  ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
                ],
              ),
            );
            if (ok == true && ctrl.text.trim().isNotEmpty) {
              await ProductStore.instance.renameSubCategory(main, sub, ctrl.text);
              if (_main == main && _sub == sub) _sub = ctrl.text.trim();
              setDialogState(() {});
              if (mounted) setState(() {});
            }
            ctrl.dispose();
          }

          final categories = ProductStore.instance.mainCategories;
          return AlertDialog(
            title: const Text('مدیریت گروه‌ها'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: addMain,
                      icon: const Icon(Icons.create_new_folder_outlined),
                      label: const Text('افزودن گروه اصلی'),
                    ),
                  ),
                  const Divider(),
                  if (categories.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('هنوز گروهی ثبت نشده است.'),
                    ),
                  ...categories.map((category) {
                    final subs = ProductStore.instance.subCategoriesOf(category);
                    return ExpansionTile(
                      key: ValueKey(category),
                      title: Text(category),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (action == 'rename') {
                            await renameMain(category);
                          } else if (action == 'delete') {
                            final yes = await AppDialogs.confirm(
                              context,
                              title: 'حذف گروه',
                              message: 'گروه «$category» حذف شود؟ کالاهای آن به گروه «سایر» منتقل می‌شوند.',
                              confirmText: 'حذف',
                              destructive: true,
                            );
                            if (yes) {
                              await ProductStore.instance.removeCategory(category);
                              if (_main == category) { _main = null; _sub = null; }
                              setDialogState(() {});
                              if (mounted) setState(() {});
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'rename', child: Text('ویرایش گروه')),
                          PopupMenuItem(value: 'delete', child: Text('حذف گروه')),
                        ],
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => addSub(category),
                            icon: const Icon(Icons.add),
                            label: const Text('افزودن زیرگروه'),
                          ),
                        ),
                        if (subs.isEmpty)
                          const ListTile(dense: true, title: Text('زیرگروهی ثبت نشده است')),
                        ...subs.map((sub) => ListTile(
                          dense: true,
                          title: Text(sub),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) async {
                              if (action == 'rename') {
                                await renameSub(category, sub);
                              } else if (action == 'delete') {
                                final yes = await AppDialogs.confirm(
                                  context,
                                  title: 'حذف زیرگروه',
                                  message: 'زیرگروه «$sub» حذف شود؟ کالاهای آن به «عمومی» منتقل می‌شوند.',
                                  confirmText: 'حذف',
                                  destructive: true,
                                );
                                if (yes) {
                                  await ProductStore.instance.removeSubCategory(category, sub);
                                  if (_main == category && _sub == sub) _sub = null;
                                  setDialogState(() {});
                                  if (mounted) setState(() {});
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'rename', child: Text('ویرایش زیرگروه')),
                              PopupMenuItem(value: 'delete', child: Text('حذف زیرگروه')),
                            ],
                          ),
                        )),
                      ],
                    );
                  }),
                ],
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
          );
        },
      ),
    );
  }

  Future<void> _edit(Product p) async {
    final name = TextEditingController(text: p.name);
    final code = TextEditingController(text: p.code);
    final unit = TextEditingController(text: p.unit);
    final desc = TextEditingController(text: p.description);
    var selectedCategory = p.category;
    var selectedSubCategory = p.subCategory;
    final initialCategories = ProductStore.instance.mainCategories.toSet()
      ..add(p.category);
    var categories = initialCategories.toList()..sort();
    var subCategories = <String>{
      ...ProductStore.instance.subCategoriesOf(selectedCategory),
      p.subCategory,
    }.toList()..sort();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('ویرایش کالا'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'نام')),
                TextField(controller: code, decoration: const InputDecoration(labelText: 'کد')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'گروه اصلی کالا',
                    prefixIcon: Icon(Icons.folder_outlined),
                  ),
                  items: categories.map((value) => DropdownMenuItem(
                    value: value, child: Text(value, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setDialogState(() {
                      selectedCategory = value;
                      subCategories = ProductStore.instance.subCategoriesOf(value);
                      if (subCategories.isEmpty) {
                        selectedSubCategory = 'عمومی';
                        subCategories = ['عمومی'];
                      } else {
                        selectedSubCategory = subCategories.first;
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: subCategories.contains(selectedSubCategory)
                      ? selectedSubCategory : subCategories.first,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'دسته‌بندی / گروه فرعی',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: subCategories.map((value) => DropdownMenuItem(
                    value: value, child: Text(value, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (value) {
                    if (value != null) setDialogState(() => selectedSubCategory = value);
                  },
                ),
                TextField(controller: unit, decoration: const InputDecoration(labelText: 'واحد')),
                TextField(controller: desc, decoration: const InputDecoration(labelText: 'توضیحات')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره تغییرات')),
          ],
        ),
      ),
    );

    if (ok == true) {
      if (name.text.trim().isEmpty) {
        if (mounted) AppDialogs.error(context, 'نام کالا نمی‌تواند خالی باشد');
      } else {
        try {
          await ProductStore.instance.updateProduct(p.copyWith(
            name: name.text.trim(),
            code: code.text.trim(),
            category: selectedCategory,
            subCategory: selectedSubCategory,
            unit: unit.text.trim(),
            description: desc.text.trim(),
          ));
          if (mounted) {
            AppDialogs.success(
              context,
              'اطلاعات و گروه‌بندی کالا روی همین دستگاه ذخیره شد.',
            );
          }
        } catch (_) {
          if (mounted) AppDialogs.error(
            context,
            'تغییرات روی دستگاه ذخیره شد، اما همگام‌سازی ابری ناموفق بود.',
          );
        }
        if (mounted) setState(() {});
      }
    }
    name.dispose();
    code.dispose();
    unit.dispose();
    desc.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ProductStore.instance;
    final mains = store.mainCategories;
    final subs = _main == null ? <String>[] : store.subCategoriesOf(_main!);
    final list = store.filtered(main: _main, sub: _sub, query: _search.text);

    final sellerScheme = Theme.of(context).colorScheme.copyWith(
      primary: const Color(0xFF159B68),
      secondary: const Color(0xFF159B68),
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF172B3A),
    );
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: sellerScheme,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFFFFF),
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFFFFFF),
          labelStyle: const TextStyle(fontFamily: AppTheme.fontFamily, color: Color(0xFF788794)),
          hintStyle: const TextStyle(fontFamily: AppTheme.fontFamily, color: Color(0xFF788794)),
          prefixIconColor: const Color(0xFF159B68),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFE7EBEF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFF159B68), width: 1.5),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textPrimary,
        ),
        chipTheme: Theme.of(context).chipTheme.copyWith(
          backgroundColor: const Color(0xFFFFFFFF),
          selectedColor: const Color(0xFFE5F5F0),
          labelStyle: const TextStyle(fontFamily: AppTheme.fontFamily, color: Color(0xFF172B3A)),
          side: const BorderSide(color: Color(0xFFE7EBEF)),
        ),
      ),
      child: Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: widget.embedded ? null : AppBar(title: Text('کالاها (${store.products.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('افزودن کالا'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: _manageCategories,
                icon: const Icon(Icons.tune), label: const Text('مدیریت گروه‌ها'),
              )),
            ]),
          ),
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
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: const Color(0xFFE8EDF1)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(.14), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  leading: Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(color: const Color(0xFF159B68).withOpacity(.13), borderRadius: BorderRadius.circular(14)),
                    child: ProductPhoto(category: p.category, name: p.name, subCategory: p.subCategory, size: 34),
                  ),
                  title: Text(p.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 15)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text('${p.code} · ${p.category} / ${p.subCategory}',
                      style: const TextStyle(color: Color(0xFF788794), fontSize: 12)),
                  ),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: 'ویرایش مشخصات کالا',
                      icon: const Icon(Icons.edit),
                      onPressed: () => _edit(p),
                    ),
                    IconButton(
                      tooltip: 'حذف کالا',
                      icon: const Icon(Icons.delete_outline, color: AppColors.error),
                      onPressed: () async {
                        final yes = await AppDialogs.confirm(
                          context,
                          title: 'حذف کالا',
                          message: 'کالای «${p.name}» حذف شود؟',
                          confirmText: 'حذف',
                          destructive: true,
                        );
                        if (yes) {
                          await ProductStore.instance.removeProduct(p.id);
                          if (mounted) AppDialogs.success(context, 'کالا حذف شد');
                        }
                      },
                    ),
                  ]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }
}
