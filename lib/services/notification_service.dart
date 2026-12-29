import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../navigation/app_nav.dart';
import 'notification_inbox.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _id = 0;

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (response) {
        handleNotificationTap(response.payload);
      },
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      final payload = launch!.notificationResponse?.payload;
      if (payload != null && payload.isNotEmpty) {
        pendingOrderId = payload;
      }
    }

    _ready = true;
  }

  Future<void> show({
    required String title,
    required String body,
    String? orderId,
  }) async {
    await NotificationInbox.instance.add(
      title: title,
      body: body,
      orderId: orderId,
    );

    if (!_ready) await init();

    const androidDetails = AndroidNotificationDetails(
      'knaf_orders',
      'سفارش‌های کناف',
      channelDescription: 'اعلان تغییر وضعیت و قیمت سفارش',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    await _plugin.show(
      _id++,
      title,
      body,
      const NotificationDetails(android: androidDetails),
      payload: orderId,
    );
  }
}
