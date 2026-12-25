-- کناف - ساختار دیتابیس Supabase (رایگان)
-- این فایل را در SQL Editor پروژه Supabase اجرا کنید

create type user_role as enum ('customer', 'seller', 'admin', 'staff');

create type order_status as enum (
  'pending_price',
  'priced',
  'confirmed',
  'preparing',
  'ready',
  'delivered',
  'cancelled'
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  phone text unique,
  full_name text,
  role user_role not null default 'customer',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  base_price numeric(14,0) not null default 0,
  category text,
  image_url text,
  stock int not null default 0,
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text unique not null,
  customer_id uuid not null references public.profiles(id),
  seller_id uuid references public.profiles(id),
  status order_status not null default 'pending_price',
  quoted_total numeric(14,0),
  prep_hours int,
  seller_note text,
  quoted_at timestamptz,
  customer_confirmed_at timestamptz,
  customer_note text,
  estimated_total numeric(14,0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id),
  product_name text not null,
  quantity int not null default 1 check (quantity > 0),
  unit_price numeric(14,0),
  line_total numeric(14,0),
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id),
  customer_id uuid not null references public.profiles(id),
  amount numeric(14,0) not null,
  method text,
  paid_at timestamptz not null default now(),
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  body text,
  order_id uuid references public.orders(id),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_orders_customer on public.orders(customer_id);
create index if not exists idx_orders_seller on public.orders(seller_id);
create index if not exists idx_orders_status on public.orders(status);
create index if not exists idx_notifications_user on public.notifications(user_id, is_read);

create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger products_updated_at before update on public.products
  for each row execute function public.set_updated_at();
create trigger orders_updated_at before update on public.orders
  for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payments enable row level security;
alter table public.notifications enable row level security;

create policy "products_read_all" on public.products for select using (true);
create policy "profiles_select_own" on public.profiles for select using (auth.uid() = id);
create policy "profiles_update_own" on public.profiles for update using (auth.uid() = id);
create policy "orders_customer_select" on public.orders for select using (auth.uid() = customer_id);
create policy "orders_customer_insert" on public.orders for insert with check (auth.uid() = customer_id);
create policy "orders_customer_update_confirm" on public.orders for update using (auth.uid() = customer_id);
create policy "orders_seller_select" on public.orders for select using (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('seller', 'admin', 'staff'))
);
create policy "orders_seller_update" on public.orders for update using (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('seller', 'admin', 'staff'))
);
create policy "order_items_select" on public.order_items for select using (true);
create policy "order_items_insert" on public.order_items for insert with check (true);
create policy "order_items_update" on public.order_items for update using (true);
create policy "notifications_own" on public.notifications for select using (auth.uid() = user_id);
create policy "notifications_update_own" on public.notifications for update using (auth.uid() = user_id);
