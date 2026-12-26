import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricAccount {
  final String phone;
  final bool asSeller;

  const BiometricAccount({required this.phone, required this.asSeller});
}

class BiometricAuthService {
  BiometricAuthService._();
  static final BiometricAuthService instance = BiometricAuthService._();

  static const _enabledKey = 'biometric_login_enabled';
  static const _phoneKey = 'biometric_login_phone';
  static const _sellerKey = 'biometric_login_is_seller';
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isDeviceReady() async {
    try {
      return await _auth.isDeviceSupported() &&
          await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isConfigured() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) == true &&
        (prefs.getString(_phoneKey)?.isNotEmpty ?? false);
  }

  Future<BiometricAccount?> authenticateAccount() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_enabledKey) != true) return null;
    final phone = prefs.getString(_phoneKey) ?? '';
    if (phone.isEmpty || !await isDeviceReady()) return null;

    final authenticated = await _auth.authenticate(
      localizedReason: 'برای ورود امن به ایران سقف، هویت خود را تأیید کنید',
      options: const AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
      ),
    );
    if (!authenticated) return null;
    return BiometricAccount(
      phone: phone,
      asSeller: prefs.getBool(_sellerKey) ?? false,
    );
  }

  Future<bool> enableForCurrentAccount({
    required String phone,
    required bool asSeller,
  }) async {
    if (phone.trim().isEmpty || !await isDeviceReady()) return false;
    final authenticated = await _auth.authenticate(
      localizedReason: 'برای فعال‌سازی ورود با اثر انگشت، هویت خود را تأیید کنید',
      options: const AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
      ),
    );
    if (!authenticated) return false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_phoneKey, phone.trim());
    await prefs.setBool(_sellerKey, asSeller);
    await prefs.setBool(_enabledKey, true);
    return true;
  }

  Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_enabledKey);
    await prefs.remove(_phoneKey);
    await prefs.remove(_sellerKey);
  }
}
