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

  String _roleKey(String base, bool asSeller) =>
      '${base}_${asSeller ? 'seller' : 'customer'}';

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

  Future<bool> isConfigured({required bool asSeller}) async {
    final enabledKey = _roleKey(_enabledKey, asSeller);
    final phoneKey = _roleKey(_phoneKey, asSeller);
    if (await _storage.read(key: enabledKey) == 'true' &&
        (await _storage.read(key: phoneKey))?.isNotEmpty == true) {
      return true;
    }

    // Migrate the single-account setting created by versions +41/+42.
    final legacyEnabled = await _storage.read(key: _enabledKey) == 'true';
    final legacySeller = await _storage.read(key: _sellerKey) == 'true';
    if (legacyEnabled && legacySeller == asSeller) {
      final legacyPhone = await _storage.read(key: _phoneKey) ?? '';
      if (legacyPhone.isNotEmpty) {
        await _storage.write(key: phoneKey, value: legacyPhone);
        await _storage.write(key: enabledKey, value: 'true');
        await _storage.delete(key: _enabledKey);
        await _storage.delete(key: _phoneKey);
        await _storage.delete(key: _sellerKey);
        return true;
      }
    }
    return false;
  }

  Future<BiometricAccount?> authenticateAccount({
    required bool expectedAsSeller,
  }) async {
    if (!await isConfigured(asSeller: expectedAsSeller) ||
        !await isDeviceReady()) {
      return null;
    }
    final phone =
        await _storage.read(key: _roleKey(_phoneKey, expectedAsSeller)) ?? '';
    if (phone.isEmpty) return null;

    final authenticated = await _auth.authenticate(
      localizedReason: expectedAsSeller
          ? 'برای ورود به پنل فروشنده، هویت خود را تأیید کنید'
          : 'برای ورود به پنل مشتری، هویت خود را تأیید کنید',
      options: const AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
      ),
    );
    if (!authenticated) return null;
    return BiometricAccount(phone: phone, asSeller: expectedAsSeller);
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

    await _storage.write(
      key: _roleKey(_phoneKey, asSeller),
      value: phone.trim(),
    );
    await _storage.write(
      key: _roleKey(_enabledKey, asSeller),
      value: 'true',
    );
    return true;
  }

  Future<void> disable({required bool asSeller}) async {
    await _storage.delete(key: _roleKey(_enabledKey, asSeller));
    await _storage.delete(key: _roleKey(_phoneKey, asSeller));
  }
}
