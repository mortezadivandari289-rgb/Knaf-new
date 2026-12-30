import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../theme/app_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _releaseHistory = <_ReleaseEntry>[
    _ReleaseEntry(
      version: '0.6.1',
      build: 65,
      changes: [
        'اصلاح شماره ساخت برای نصب به‌روزرسانی روی نسخه‌های قبلی',
        'نام‌گذاری فایل نصب بر اساس نام برنامه و شماره نسخه',
        'اضافه شدن صفحه تاریخچه نسخه‌ها',
      ],
    ),
    _ReleaseEntry(
      version: '0.6.0',
      build: 64,
      changes: ['نسخه قبلی برنامه'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('درباره برنامه و نسخه‌ها')),
      body: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.roofing, size: 48, color: AppColors.primaryDark),
                      const SizedBox(height: 10),
                      Text(
                        'ایران سقف',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        info == null
                            ? 'در حال دریافت نسخه برنامه…'
                            : 'نسخه ${info.version}  •  ساخت ${info.buildNumber}',
                        style: Theme.of(context).textTheme.bodyLarge,
                        textDirection: TextDirection.rtl,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'تاریخچه تغییرات',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              for (final entry in _releaseHistory)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'نسخه ${entry.version}  •  ساخت ${entry.build}',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                              ),
                        ),
                        const SizedBox(height: 10),
                        for (final change in entry.changes)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.check_circle_outline,
                                    size: 18, color: AppColors.primaryDark),
                                const SizedBox(width: 8),
                                Expanded(child: Text(change)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ReleaseEntry {
  final String version;
  final int build;
  final List<String> changes;

  const _ReleaseEntry({
    required this.version,
    required this.build,
    required this.changes,
  });
}
