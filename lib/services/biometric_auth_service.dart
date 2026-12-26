import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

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
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isDeviceReady() async {
    try {
      final types = await _auth.getAvailableBiometrics();
      // Android may report enrolled biometrics as strong/weak rather than
      // the fingerprint enum. Do not require the platform-specific subtype.
      return await _auth.isDeviceSupported() &&
          await _auth.canCheckBiometrics &&
          types.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isConfigured() async {
    return await _storage.read(key: _enabledKey) == 'true' &&
        (await _storage.read(key: _phoneKey))?.isNotEmpty == true;
  }

  Future<BiometricAccount?> authenticateAccount() async {
    if (!await isConfigured() || !await isDeviceReady()) return null;
    final phone = await _storage.read(key: _phoneKey) ?? '';
    if (phone.isEmpty) return null;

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
      asSeller: await _storage.read(key: _sellerKey) == 'true',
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

    await _storage.write(key: _phoneKey, value: phone.trim());
    await _storage.write(key: _sellerKey, value: asSeller ? 'true' : 'false');
    await _storage.write(key: _enabledKey, value: 'true');
    return true;
  }

  Future<void> disable() async {
    await _storage.delete(key: _enabledKey);
    await _storage.delete(key: _phoneKey);
    await _storage.delete(key: _sellerKey);
  }
}
