import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';
import '../services/session.dart';
import '../services/notification_inbox.dart';
import 'addresses_screen.dart';
import 'notifications_screen.dart';
import 'login_screen.dart';
import 'orders_screen.dart';
import 'profile_features_screen.dart';
import 'biometric_settings_screen.dart';
import 'about_screen.dart';
import '../services/biometric_auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('پروفایل')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              CircleAvatar(radius: 40, backgroundColor: AppColors.primaryLight,
                child: Image.asset('assets/icons/profile.png', width: 54, height: 54, fit: BoxFit.contain)),
              const SizedBox(height: 12),
              Text('حساب مشتری', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(Session.instance.phone.isEmpty ? 'شماره موبایل ثبت نشده' : Session.instance.phone,
                style: Theme.of(context).textTheme.bodyMedium),
            ]),
          )),
          const SizedBox(height: 16),
          _ProfileTile(icon: Icons.receipt_long_outlined, title: 'سفارش‌های من', onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
          }),
          _ProfileTile(icon: Icons.location_on_outlined, title: 'آدرس‌ها', onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddressesScreen()));
          }),
          AnimatedBuilder(
            animation: NotificationInbox.instance,
            builder: (context, _) {
              final unread = NotificationInbox.instance.unreadCount;
              return _ProfileTile(
                icon: Icons.notifications_outlined,
                title: unread > 0 ? 'اعلان‌ها ($unread)' : 'اعلان‌ها',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                ),
              );
            },
          ),
          _ProfileTile(icon: Icons.fingerprint_rounded, title: 'ورود با اثر انگشت', onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BiometricSettingsScreen()));
          }),
          _ProfileTile(icon: Icons.settings_outlined, title: 'اطلاعات حساب', onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerSettingsScreen()));
          }),
          _ProfileTile(icon: Icons.info_outline_rounded, title: 'درباره برنامه و تاریخچه نسخه‌ها', onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen()));
          }),
          _ProfileTile(icon: Icons.help_outline_rounded, title: 'راهنما و پشتیبانی', onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerHelpScreen()));
          }),
          const SizedBox(height: 12),
          _ProfileTile(icon: Icons.logout, title: 'خروج از حساب', color: AppColors.error, onTap: () async {
            final confirmed = await AppDialogs.confirm(context,
              title: 'خروج از حساب',
              message: 'آیا مطمئن هستید که می‌خواهید از حساب خود خارج شوید؟',
              confirmText: 'خروج', destructive: true);
            if (!confirmed || !context.mounted) return;
            Session.instance.logout();
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
          }),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;
  const _ProfileTile({required this.icon, required this.title, required this.onTap, this.color});
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon, color: color ?? AppColors.primary),
      title: Text(title, style: TextStyle(color: color ?? AppColors.textPrimary, fontWeight: FontWeight.w500)),
      trailing: Icon(Icons.chevron_left, color: color ?? AppColors.grey),
      onTap: onTap,
    ),
  );
}
