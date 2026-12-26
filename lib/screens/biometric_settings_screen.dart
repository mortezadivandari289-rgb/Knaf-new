import 'package:flutter/material.dart';

import '../services/biometric_auth_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';

class BiometricSettingsScreen extends StatefulWidget {
  const BiometricSettingsScreen({super.key});

  @override
  State<BiometricSettingsScreen> createState() => _BiometricSettingsScreenState();
}

class _BiometricSettingsScreenState extends State<BiometricSettingsScreen> {
  bool _enabled = false;
  bool _available = false;
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final available = await BiometricAuthService.instance.isDeviceReady();
    final enabled = await BiometricAuthService.instance.isConfigured(asSeller: Session.instance.isSeller);
    if (!mounted) return;
    setState(() {
      _available = available;
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _enable() async {
    setState(() => _working = true);
    final enabled = await BiometricAuthService.instance.enableForCurrentAccount(
      phone: Session.instance.phone,
      asSeller: Session.instance.isSeller,
    );
    if (!mounted) return;
    setState(() {
      _working = false;
      _enabled = enabled;
    });
    if (enabled) {
      AppDialogs.success(context, 'ورود با اثر انگشت فعال شد');
    } else {
      AppDialogs.error(context, 'احراز هویت انجام نشد یا اثر انگشت روی گوشی فعال نیست');
    }
  }

  Future<void> _disable() async {
    await BiometricAuthService.instance.disable(asSeller: Session.instance.isSeller);
    if (!mounted) return;
    setState(() => _enabled = false);
    AppDialogs.success(context, 'ورود با اثر انگشت غیرفعال شد');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('ورود با اثر انگشت')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Icon(
                          Icons.fingerprint_rounded,
                          size: 72,
                          color: _enabled ? AppColors.success : AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _enabled ? 'ورود با اثر انگشت فعال است' : (Session.instance.isSeller ? 'ورود سریع فروشنده' : 'ورود سریع مشتری'),
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _available
                              ? Session.instance.isSeller
                                  ? 'این تنظیم فقط برای ورود به پنل فروشنده استفاده می‌شود.'
                                  : 'این تنظیم فقط برای ورود به پنل مشتری استفاده می‌شود.'
                              : 'روی این گوشی اثر انگشت قابل استفاده نیست. ابتدا قفل صفحه و اثر انگشت را در تنظیمات اندروید فعال کنید.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _working || (!_available && !_enabled)
                                ? null
                                : (_enabled ? _disable : _enable),
                            icon: _working
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Icon(_enabled ? Icons.fingerprint : Icons.lock_open_rounded),
                            label: Text(_enabled ? 'غیرفعال‌سازی' : 'فعال‌سازی با اثر انگشت'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.security_outlined),
                    title: Text('حریم خصوصی'),
                    subtitle: Text(
                      'اثر انگشت یا تصویر آن در برنامه ذخیره نمی‌شود؛ تأیید هویت را اندروید انجام می‌دهد. برای ورود عادی همچنان می‌توانید از شماره موبایل و رمز استفاده کنید.',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('وضعیت فعلی ورود'),
                    subtitle: Text(
                      'این نسخه هنوز ورود آزمایشی و محلی دارد؛ اثر انگشت قفل ورود همین برنامه روی این دستگاه را باز می‌کند و جایگزین احراز هویت سرور نیست.',
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
