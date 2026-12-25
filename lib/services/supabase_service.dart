import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  bool _initialized = false;
  bool get isReady => _initialized && SupabaseConfig.isConfigured;

  SupabaseClient? get client {
    if (!isReady) return null;
    return Supabase.instance.client;
  }

  Future<void> init() async {
    if (_initialized) return;
    if (!SupabaseConfig.isConfigured) {
      debugPrint('Supabase: کلیدها تنظیم نشده — حالت آفلاین/حافظه محلی');
      return;
    }
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
      _initialized = true;
      debugPrint('Supabase: متصل شد');
    } catch (e, st) {
      debugPrint('Supabase init error: $e\n$st');
      _initialized = false;
    }
  }
}
