-- کناف — اسکیمای Supabase سازگار با اپ فعلی
-- در Dashboard → SQL Editor این فایل را Run کنید
--
-- نکته: در مرحله توسعه، سفارش‌ها با شناسه متنی (مثل ord_...) ذخیره می‌شوند
-- و هنوز به auth.users وابسته نیستند تا تست آسان باشد.

-- پاک‌سازی نسخه‌های قبلی در صورت نیاز (اختیاری — فقط اگر از نو می‌سازید)
-- drop table if exists public.order_items cascade;
-- drop table if exists public.orders cascade;
-- drop table if exists public.products cascade;
-- drop table if exists public.profiles cascade;

create table if not exists public.profiles (
  id text primary key,
  phone text unique,
  full_name text,
  role text not null default 'customer'
    check (role in ('customer', 'seller', 'admin', 'staff')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.products (
  id text primary key,
  code text,
  name text not null,
  category text not null default '',
  subcategory text not null default '',
  unit text not null default 'عدد',
  price numeric(14,0) not null default 0,
  is_active boolean not null default true,
  image_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.orders (
  id text primary key,
  order_number text not null unique,
  customer_id text not null,
  customer_name text,
  seller_id text,
  status text not null default 'pending_price'
    check (status in (
      'pending_price', 'priced', 'confirmed',
      'preparing', 'ready', 'delivered', 'cancelled'
    )),
  estimated_total numeric(14,0),
  quoted_total numeric(14,0),
  seller_note text,
  customer_note text,
  quoted_at timestamptz,
  customer_confirmed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists orders_customer_idx on public.orders (customer_id);
create index if not exists orders_status_idx on public.orders (status);
create index if not exists orders_created_idx on public.orders (created_at desc);

create table if not exists public.order_items (
  id text primary key,
  order_id text not null references public.orders(id) on delete cascade,
  product_id text not null,
  product_name text not null,
  quantity int not null default 1 check (quantity > 0),
  unit_price numeric(14,0),
  ready_at timestamptz,
  customer_requested_at timestamptz,
  status text not null default 'pending'
    check (status in ('pending', 'preparing', 'ready', 'completed')),
  sort_order int not null default 0
);

alter table public.order_items
  add column if not exists customer_requested_at timestamptz;

alter table public.order_items
  add column if not exists status text not null default 'pending';

create index if not exists order_items_order_idx on public.order_items (order_id);

-- Realtime (اگر از قبل اضافه شده بود، خطا را نادیده بگیرید)
do $$
begin
  begin
    alter publication supabase_realtime add table public.orders;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.order_items;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.products;
  exception when duplicate_object then null;
  end;
end $$;

alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

-- سیاست موقت توسعه: باز برای anon (بعداً محدود می‌شود)
drop policy if exists "dev_profiles_all" on public.profiles;
create policy "dev_profiles_all" on public.profiles for all using (true) with check (true);

drop policy if exists "dev_products_all" on public.products;
create policy "dev_products_all" on public.products for all using (true) with check (true);

drop policy if exists "dev_orders_all" on public.orders;
create policy "dev_orders_all" on public.orders for all using (true) with check (true);

drop policy if exists "dev_order_items_all" on public.order_items;
create policy "dev_order_items_all" on public.order_items for all using (true) with check (true);
