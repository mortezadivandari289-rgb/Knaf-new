# کناف (Knaf)

اپلیکیشن مدیریت سفارش و فروشگاه (مشتری + فروشنده)

## ویژگی‌ها
- رابط کاربری کاملاً راست‌چین (RTL)
- پشتیبانی از فارسی
- اندروید و iOS (اولویت اندروید)
- رنگ‌بندی: آبی آسمانی، طوسی، سفید

## مراحل پروژه
1. پنل مشتری و سفارش‌گیری
2. پنل فروشنده و مدیریت دسترسی‌ها
3. کارتابل و سیستم اعلان‌ها
4. مدیریت محصولات و انبار
5. مدیریت تأمین‌کنندگان و خریدها
6. حسابداری و امور مالی
7. گزارش‌های مدیریتی

## تکنولوژی
- Flutter
- Material 3
- GitHub Actions (بیلد اتوماتیک APK)

## اجرای محلی

```bash
git clone https://github.com/mortezadivandari289-rgb/Knaf-new.git
cd Knaf-new

# اگر پوشه android/یا ios ندارید:
flutter create . --project-name knaf --org com.knaf.app --platforms=android,ios

flutter pub get
flutter run
```

## GitHub Actions

فایل workflow در مسیر `.github/workflows/flutter_ci.yml` قرار دارد.

با هر push به `main` یا اجرای دستی (تب **Actions**):
1. کد آنالیز می‌شود
2. APK اندروید (release) ساخته می‌شود
3. فایل APK به عنوان **Artifact** قابل دانلود است

برای اجرای دستی:
1. برو به تب **Actions** مخزن
2. workflow به نام **Flutter CI** را انتخاب کن
3. روی **Run workflow** کلیک کن

## Development storage

The current test build uses local device storage only. Supabase integration and its setup files have been removed from this branch. Address and notification data are also persisted locally for the current test phase.
