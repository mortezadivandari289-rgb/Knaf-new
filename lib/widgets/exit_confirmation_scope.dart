import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_dialogs.dart';
import '../services/session.dart';

/// Prevents accidental app exit from a root dashboard route.
class ExitConfirmationScope extends StatelessWidget {
  final Widget child;

  const ExitConfirmationScope({super.key, required this.child});

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await AppDialogs.confirm(
      context,
      title: 'خروج از برنامه',
      message: 'آیا مطمئن هستید که می‌خواهید از برنامه خارج شوید؟',
      confirmText: 'خروج',
      cancelText: 'ادامه کار',
      destructive: true,
    );

    if (shouldExit) {
      // End the in-memory session before closing the Android activity.
      // Biometric enrollment is a separate persistent preference and is kept.
      Session.instance.logout();
      // Remove the Android task so reopening the app starts from a clean task.\n      await const MethodChannel('knaf/app_exit').invokeMethod<void>('exitApp');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _confirmExit(context);
      },
      child: child,
    );
  }
}
