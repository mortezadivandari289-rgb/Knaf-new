import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';
import '../services/session.dart';

class CustomerAddress {
  final String id, title, recipient, phone, city, details, postalCode;
  final bool isDefault;
  const CustomerAddress({required this.id, required this.title, required this.recipient, required this.phone, required this.city, required this.details, required this.postalCode, this.isDefault = false});
  Map<String, dynamic> toJson() => {'id':id,'title':title,'recipient':recipient,'phone':phone,'city':city,'details':details,'postalCode':postalCode,'isDefault':isDefault};
  factory CustomerAddress.fromJson(Map<String,dynamic> j) => CustomerAddress(id:j['id']??'',title:j['title']??'',recipient:j['recipient']??'',phone:j['phone']??'',city:j['city']??'',details:j['details']??'',postalCode:j['postalCode']??'',isDefault:j['isDefault']==true);
  CustomerAddress copyWith({String? id,String? title,String? recipient,String? phone,String? city,String? details,String? postalCode,bool? isDefault}) => CustomerAddress(id:id??this.id,title:title??this.title,recipient:recipient??this.recipient,phone:phone??this.phone,city:city??this.city,details:details??this.details,postalCode:postalCode??this.postalCode,isDefault:isDefault??this.isDefault);
}

class CustomerAddressScreen extends StatefulWidget {
  const CustomerAddressScreen({super.key});
  @override State<CustomerAddressScreen> createState()=>_CustomerAddressScreenState();
}
class _CustomerAddressScreenState extends State<CustomerAddressScreen> {
  List<CustomerAddress> _items=[];
  bool _loading=true;
  String get _key => 'customer_addresses_${Session.instance.localUserKey}';
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    final p=await SharedPreferences.getInstance();
    final raw=p.getStringList(_key)??[];
    if(!mounted)return;
    setState((){_items=raw.map((e)=>CustomerAddress.fromJson(jsonDecode(e) as Map<String,dynamic>)).toList();_loading=false;});
  }
  Future<void> _save() async {
    final p=await SharedPreferences.getInstance();
    await p.setStringList(_key,_items.map((e)=>jsonEncode(e.toJson())).toList());
  }
  Future<void> _edit([CustomerAddress? old]) async {
    final result=await showModalBottomSheet<CustomerAddress>(context:context,isScrollControlled:true,backgroundColor:AppColors.surface,builder:(ctx)=>_AddressForm(address:old));
    if(result==null)return;
    setState((){
      final index=_items.indexWhere((e)=>e.id==result.id);
      if(result.isDefault){_items=_items.map((e)=>e.copyWith(isDefault:false)).toList();}
      if(index<0){_items.add(result.copyWith(isDefault:result.isDefault||_items.isEmpty));}
      else {_items[index]=result.copyWith(isDefault:result.isDefault||_items.isEmpty);}
    });
    await _save();
    if(mounted)AppDialogs.success(context,old==null?'آدرس ذخیره شد':'آدرس ویرایش شد');
  }
  Future<void> _delete(CustomerAddress item) async {
    final ok=await AppDialogs.confirm(context,title:'حذف آدرس',message:'آدرس «${item.title}» حذف شود؟',confirmText:'حذف',destructive:true);
    if(!ok)return;
    setState((){_items.removeWhere((e)=>e.id==item.id);if(_items.isNotEmpty&&!_items.any((e)=>e.isDefault))_items[0]=_items[0].copyWith(isDefault:true);});
    await _save();
    if(mounted)AppDialogs.success(context,'آدرس حذف شد');
  }
  Future<void> _makeDefault(CustomerAddress item) async {
    setState(()=>_items=_items.map((e)=>e.copyWith(isDefault:e.id==item.id)).toList());
    await _save();
    if(mounted)AppDialogs.success(context,'آدرس پیش‌فرض تغییر کرد');
  }
  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:AppColors.background,appBar:AppBar(title:const Text('آدرس‌های من')),
    floatingActionButton:FloatingActionButton.extended(onPressed:()=>_edit(),icon:const Icon(Icons.add_location_alt_outlined),label:const Text('افزودن آدرس')),
    body:_loading?const Center(child:CircularProgressIndicator()):_items.isEmpty?Center(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.location_off_outlined,size:58,color:AppColors.primary),const SizedBox(height:12),const Text('هنوز آدرسی ثبت نکرده‌اید'),const SizedBox(height:8),const Text('برای ثبت سفارش سریع‌تر، آدرس خود را اضافه کنید.',textAlign:TextAlign.center)]))):ListView.builder(padding:const EdgeInsets.all(14),itemCount:_items.length,itemBuilder:(context,i){final a=_items[i];return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Row(children:[Expanded(child:Text(a.title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))),if(a.isDefault)const Chip(label:Text('پیش‌فرض'),avatar:Icon(Icons.check_circle,size:16))]),Text('${a.recipient} · ${a.phone}'),const SizedBox(height:5),Text('${a.city}، ${a.details}'),if(a.postalCode.isNotEmpty)Text('کدپستی: ${a.postalCode}'),const Divider(),Wrap(alignment:WrapAlignment.spaceBetween,children:[if(!a.isDefault)TextButton.icon(onPressed:()=>_makeDefault(a),icon:const Icon(Icons.check_circle_outline),label:const Text('انتخاب پیش‌فرض')),TextButton.icon(onPressed:()=>_edit(a),icon:const Icon(Icons.edit_outlined),label:const Text('ویرایش')),TextButton.icon(onPressed:()=>_delete(a),icon:const Icon(Icons.delete_outline,color:AppColors.error),label:const Text('حذف',style:TextStyle(color:AppColors.error)))])])));}),
  );
}

class _AddressForm extends StatefulWidget {
 final CustomerAddress? address;
 const _AddressForm({this.address});
 @override State<_AddressForm> createState()=>_AddressFormState();
}
class _AddressFormState extends State<_AddressForm>{
 final _form=GlobalKey<FormState>();
 late final _title=TextEditingController(text:widget.address?.title??'خانه');
 late final _recipient=TextEditingController(text:widget.address?.recipient??'');
 late final _phone=TextEditingController(text:widget.address?.phone??Session.instance.phone);
 late final _city=TextEditingController(text:widget.address?.city??'');
 late final _details=TextEditingController(text:widget.address?.details??'');
 late final _postal=TextEditingController(text:widget.address?.postalCode??'');
 bool _default=false;
 @override void initState(){super.initState();_default=widget.address?.isDefault??false;}
 @override void dispose(){for(final c in [_title,_recipient,_phone,_city,_details,_postal]){c.dispose();}super.dispose();}
 Widget _field(TextEditingController c,String label,{int lines=1,TextInputType? type})=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(controller:c,maxLines:lines,keyboardType:type,decoration:InputDecoration(labelText:label),validator:(v)=>v==null||v.trim().isEmpty?'$label را وارد کنید':null));
 @override Widget build(BuildContext context)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(context).viewInsets.bottom+18),child:SingleChildScrollView(child:Form(key:_form,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[Text(widget.address==null?'افزودن آدرس':'ویرایش آدرس',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:16),_field(_title,'عنوان آدرس'),_field(_recipient,'نام تحویل‌گیرنده'),_field(_phone,'شماره تماس',type:TextInputType.phone),_field(_city,'استان و شهر'),_field(_details,'نشانی کامل',lines:3),_field(_postal,'کد پستی',type:TextInputType.number),CheckboxListTile(value:_default,onChanged:(v)=>setState(()=>_default=v??false),title:const Text('ثبت به‌عنوان آدرس پیش‌فرض'),contentPadding:EdgeInsets.zero),const SizedBox(height:8),FilledButton(onPressed:(){if(!_form.currentState!.validate())return;final a=CustomerAddress(id:widget.address?.id??DateTime.now().microsecondsSinceEpoch.toString(),title:_title.text.trim(),recipient:_recipient.text.trim(),phone:_phone.text.trim(),city:_city.text.trim(),details:_details.text.trim(),postalCode:_postal.text.trim(),isDefault:_default);Navigator.pop(context,a);},child:const Text('ذخیره آدرس'))]))));
}

class CustomerSettingsScreen extends StatefulWidget {
 const CustomerSettingsScreen({super.key});
 @override State<CustomerSettingsScreen> createState()=>_CustomerSettingsScreenState();
}
class _CustomerSettingsScreenState extends State<CustomerSettingsScreen>{
 final _name=TextEditingController();
 bool _loading=true;
 String get _key=>'customer_display_name_${Session.instance.localUserKey}';
 @override void initState(){super.initState();_load();}
 Future<void> _load() async{final p=await SharedPreferences.getInstance();_name.text=p.getString(_key)??'';if(mounted)setState(()=>_loading=false);}
 @override void dispose(){_name.dispose();super.dispose();}
 Future<void> _save() async{if(_name.text.trim().isEmpty){AppDialogs.error(context,'نام نمایشی را وارد کنید');return;}final p=await SharedPreferences.getInstance();await p.setString(_key,_name.text.trim());if(mounted)AppDialogs.success(context,'نام نمایشی ذخیره شد');}
 @override Widget build(BuildContext context)=>Scaffold(backgroundColor:AppColors.background,appBar:AppBar(title:const Text('تنظیمات حساب')),body:_loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('اطلاعات نمایشی حساب',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16)),const SizedBox(height:8),TextField(controller:_name,decoration:const InputDecoration(labelText:'نام نمایشی',prefixIcon:Icon(Icons.person_outline))),const SizedBox(height:10),InputDecorator(decoration:const InputDecoration(labelText:'شماره موبایل',prefixIcon:Icon(Icons.phone_android_outlined)),child:Text(Session.instance.phone.isEmpty?'در این نشست ثبت نشده':Session.instance.phone,textDirection:TextDirection.ltr)),const SizedBox(height:14),FilledButton(onPressed:_save,child:const Text('ذخیره تغییرات'))])),const SizedBox(height:10),const Card(child:ListTile(leading:Icon(Icons.info_outline),title:Text('توجه'),subtitle:Text('این نسخه ورود آزمایشی دارد؛ نام نمایشی فقط روی همین دستگاه ذخیره می‌شود و هنوز به حساب سرور متصل نیست. تغییر رمز عبور پس از راه‌اندازی احراز هویت فعال خواهد شد.')))]);
}

class CustomerHelpScreen extends StatelessWidget {
 const CustomerHelpScreen({super.key});
 static const _faqs=<String,String>{
  'چطور سفارش ثبت کنم؟':'از بخش خانه کالاها را انتخاب و به سبد خرید اضافه کنید؛ سپس در سبد خرید تعداد و تاریخ موردنیاز را مشخص و سفارش را ثبت کنید.',
  'چطور سفارش را پیگیری کنم؟':'از نوار پایین وارد «سفارش‌های من» شوید و وضعیت و جزئیات سفارش را ببینید.',
  'چطور تاریخ دریافت کالا را مشخص کنم؟':'در سبد خرید برای هر کالا جداگانه گزینه تعیین تاریخ موردنیاز را انتخاب کنید.',
  'قیمت سفارش چه زمانی مشخص می‌شود؟':'پس از ثبت سفارش، فروشنده قیمت را اعلام می‌کند و سفارش برای تأیید شما نمایش داده می‌شود.',
  'چطور آدرس ثبت کنم؟':'از پروفایل وارد «آدرس‌ها» شوید و آدرس جدید را ثبت کنید. فعلاً آدرس‌ها روی همین دستگاه نگهداری می‌شوند.',
 };
 @override Widget build(BuildContext context)=>Scaffold(backgroundColor:AppColors.background,appBar:AppBar(title:const Text('راهنما و پشتیبانی')),body:ListView(padding:const EdgeInsets.all(14),children:[Card(child:Padding(padding:const EdgeInsets.all(16),child:Row(children:[const Icon(Icons.support_agent_rounded,color:AppColors.primary,size:36),const SizedBox(width:12),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('راهنمای ایران سقف',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16)),SizedBox(height:4),Text('پاسخ پرسش‌های متداول استفاده از برنامه')]))]))),const SizedBox(height:8),..._faqs.entries.map((e)=>Card(child:ExpansionTile(title:Text(e.key,style:const TextStyle(fontWeight:FontWeight.w600)),childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),children:[Align(alignment:Alignment.centerRight,child:Text(e.value))]))),const SizedBox(height:8),const Card(child:ListTile(leading:Icon(Icons.contact_support_outlined),title:Text('ارتباط با پشتیبانی'),subtitle:Text('راه ارتباطی رسمی هنوز در برنامه تعریف نشده است؛ پس از دریافت شماره یا شناسه پشتیبانی، این بخش تکمیل می‌شود.')))]);
}
