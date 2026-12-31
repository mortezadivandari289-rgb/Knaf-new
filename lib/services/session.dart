import 'package:shared_preferences/shared_preferences.dart';

class Session {
  Session._();
  static final Session instance = Session._();

  bool isLoggedIn = false;
  bool isSeller = false;
  String phone = '';
  String displayName = '';
  String companyName = '';

  String get localUserKey =>
      '${isSeller ? 'seller' : 'customer'}_${phone.replaceAll(RegExp(r'[^0-9]'), '')}';

  String get customerLabel {
    final name = displayName.trim();
    if (name.isNotEmpty) return name;
    final phoneDigits = phone.trim();
    if (phoneDigits.isNotEmpty) return phoneDigits;
    return 'مشتری';
  }

  Future<String> getSavedDisplayName({
    required bool asSeller,
    required String phone,
  }) async {
    if (asSeller) return '';
    final prefs = await SharedPreferences.getInstance();
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final key = 'customer_$digits';
    return (prefs.getString('customer_display_name_$key') ?? '').trim();
  }

  Future<void> setLoggedIn({
    required bool asSeller,
    String phone = '',
    String displayName = '',
    String companyName = '',
  }) async {
    isLoggedIn = true;
    isSeller = asSeller;
    this.phone = phone.trim();
    this.displayName = displayName.trim();
    this.companyName = companyName.trim();

    final prefs = await SharedPreferences.getInstance();
    final key = localUserKey;
    if (this.displayName.isEmpty) {
      this.displayName = prefs.getString('customer_display_name_$key') ?? '';
    } else {
      await prefs.setString('customer_display_name_$key', this.displayName);
    }
    if (this.companyName.isEmpty) {
      this.companyName = prefs.getString('customer_company_$key') ?? '';
    } else {
      await prefs.setString('customer_company_$key', this.companyName);
    }
    await prefs.setString('last_login_phone', this.phone);
    await prefs.setBool('last_login_seller', asSeller);
  }

  void logout() {
    isLoggedIn = false;
    isSeller = false;
    phone = '';
    displayName = '';
    companyName = '';
  }
}
