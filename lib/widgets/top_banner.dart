import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/order_store.dart';

/// اعلان باریک بالای صفحه (مطابق درخواست شما)
class TopBannerHost extends StatelessWidget {
  final Widget child;

  const TopBannerHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: OrderStore.instance,
      builder: (context, _) {
        final message = OrderStore.instance.bannerMessage;
        return Column(
          children: [
            if (message != null)
              Material(
                color: AppColors.primaryDark,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_active, color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            message,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close, color: Colors.white, size: 18),
                          onPressed: () => OrderStore.instance.clearBanner(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(child: child),
          ],
        );
      },
    );
  }
}
