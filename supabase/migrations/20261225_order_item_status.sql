-- اجرای یک‌باره در Supabase SQL Editor برای پایگاه‌های داده موجود
alter table public.order_items
  add column if not exists status text not null default 'pending';

alter table public.order_items
  drop constraint if exists order_items_status_check;

alter table public.order_items
  add constraint order_items_status_check
  check (status in ('pending', 'preparing', 'ready', 'completed'));
