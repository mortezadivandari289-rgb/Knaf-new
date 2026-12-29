import 'package:flutter/material.dart';
import '../services/notification_inbox.dart';
import '../theme/app_theme.dart';
import '../utils/jalali_format.dart';
import '../navigation/app_nav.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('اعلان‌ها'),
        actions: [
          TextButton(
            onPressed: () => NotificationInbox.instance.markAllRead(),
            child: const Text('همه خوانده‌شد'),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: NotificationInbox.instance,
        builder: (context, _) {
          final items = NotificationInbox.instance.items;
          if (items.isEmpty) {
            return const Center(child: Text('اعلانی وجود ندارد'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final n = items[index];
              return Card(
                color: n.isRead ? null : AppColors.primaryLight.withOpacity(0.25),
                child: ListTile(
                  title: Text(n.title,
                      style: TextStyle(
                          fontWeight: n.isRead ? FontWeight.w500 : FontWeight.bold)),
                  subtitle: Text(
                    '${n.body}\n${formatJalaliDateTime(n.createdAt)}',
                  ),
                  isThreeLine: true,
                  onTap: () async {
                    await NotificationInbox.instance.markRead(n.id);
                    if (n.orderId != null && n.orderId!.isNotEmpty) {
                      handleNotificationTap(n.orderId);
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
