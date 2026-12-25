class Session {
  Session._();
  static final Session instance = Session._();

  bool isLoggedIn = false;
  bool isSeller = false;

  void setLoggedIn({required bool asSeller}) {
    isLoggedIn = true;
    isSeller = asSeller;
  }

  void logout() {
    isLoggedIn = false;
    isSeller = false;
  }
}
