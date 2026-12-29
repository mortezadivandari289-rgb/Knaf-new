import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/local_storage.dart';
import 'services/notification_service.dart';
import 'services/product_store.dart';
import 'services/order_store.dart';
import 'services/cart_store.dart';
import 'services/address_store.dart';
import 'services/notification_inbox.dart';
import 'services/session.dart';
import 'navigation/app_nav.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await LocalStorage.instance.init();
  await ProductStore.instance.load();
  await OrderStore.instance.load();
  await CartStore.instance.load();
  await AddressStore.instance.load();
  await NotificationInbox.instance.load();
  await Session.instance.load();
  await NotificationService.instance.init();
  runApp(const KnafApp());
}

class KnafApp extends StatelessWidget {
  const KnafApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'کناف',
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [
        Locale('fa', 'IR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}
