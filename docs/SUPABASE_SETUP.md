# راه‌اندازی رایگان Supabase برای کناف

## ۱. ساخت پروژه
1. برو به https://supabase.com و ثبت‌نام کن (رایگان)
2. New project بساز
3. رمز دیتابیس را ذخیره کن

## ۲. اجرای اسکیما
1. از منوی چپ: **SQL Editor**
2. محتوای فایل `supabase/schema.sql` را paste و Run کن

## ۳. Realtime
1. Database → Replication
2. جدول‌های `orders` و `notifications` را برای Realtime فعال کن

## ۴. کلیدهای اپ
1. Project Settings → API
2. این دو مقدار را بعداً در اپ می‌گذاریم:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`

## جریان سفارش در دیتابیس
```
pending_price  → فروشنده قیمت می‌دهد
priced         → مشتری تأیید نهایی می‌زند
confirmed      → آماده‌سازی
preparing / ready / delivered
```

## هزینه
پلن Free برای شروع و حتی فروشگاه متوسط معمولاً کافی است.
