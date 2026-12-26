class Session {
  Session._();
  static final Session instance = Session._();

  bool isLoggedIn = false;
  bool isSeller = false;
  String phone = '';
  String get localUserKey => '${isSeller ? 'seller' : 'customer'}_${phone.replaceAll(RegExp(r'[^0-9]'), '')}';

  void setLoggedIn({required bool asSeller, String phone = ''}) {
    isLoggedIn = true;
    isSeller = asSeller;
    this.phone = phone.trim();
  }

  void logout() {
    isLoggedIn = false;
    isSeller = false;
    phone = '';
  }
}
