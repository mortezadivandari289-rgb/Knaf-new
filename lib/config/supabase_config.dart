/// تنظیمات اتصال به Supabase
///
/// ۱) برو به https://supabase.com و یک پروژه رایگان بساز
/// ۲) از Settings → API این دو مقدار را کپی کن:
///    - Project URL
///    - anon public key
/// ۳) همین‌جا جایگزین کن و APK جدید بساز
class SupabaseConfig {
  SupabaseConfig._();

  /// مثال: https://xxxxxxxxxxxx.supabase.co
  static const String url = '';

  /// کلید anon (عمومی) — نه service_role
  static const String anonKey = '';

  static bool get isConfigured =>
      url.isNotEmpty &&
      anonKey.isNotEmpty &&
      url.startsWith('https://') &&
      !url.contains('YOUR_');
}
