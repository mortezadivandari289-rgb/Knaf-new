import 'local_storage.dart';

class Session {
  Session._();
  static final Session instance = Session._();

  static const _kLoggedIn = 'session_logged_in';
  static const _kIsSeller = 'session_is_seller';
  static const _kName = 'session_name';
  static const _kPhone = 'session_phone';
  static const _kUserId = 'session_user_id';

  bool isLoggedIn = false;
  bool isSeller = false;
  String displayName = 'کاربر نمونه';
  String phone = '0912xxxxxxx';
  String userId = 'customer_demo';

  Future<void> load() async {
    final s = LocalStorage.instance;
    isLoggedIn = s.prefs.getBool(_kLoggedIn) ?? false;
    isSeller = s.prefs.getBool(_kIsSeller) ?? false;
    displayName = s.getString(_kName) ?? displayName;
    phone = s.getString(_kPhone) ?? phone;
    userId = s.getString(_kUserId) ?? (isSeller ? 'seller_demo' : 'customer_demo');
  }

  Future<void> setLoggedIn({
    required bool asSeller,
    String? name,
    String? phoneNumber,
  }) async {
    isLoggedIn = true;
    isSeller = asSeller;
    if (name != null && name.trim().isNotEmpty) displayName = name.trim();
    if (phoneNumber != null && phoneNumber.trim().isNotEmpty) {
      phone = phoneNumber.trim();
    }
    userId = asSeller ? 'seller_demo' : 'customer_demo';
    final s = LocalStorage.instance;
    await s.prefs.setBool(_kLoggedIn, true);
    await s.prefs.setBool(_kIsSeller, asSeller);
    await s.setString(_kName, displayName);
    await s.setString(_kPhone, phone);
    await s.setString(_kUserId, userId);
  }

  Future<void> logout() async {
    isLoggedIn = false;
    isSeller = false;
    final s = LocalStorage.instance;
    await s.prefs.setBool(_kLoggedIn, false);
    await s.prefs.setBool(_kIsSeller, false);
  }
}
