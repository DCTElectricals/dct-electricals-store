create extension if not exists pgcrypto;

create table if not exists public.store_settings (
  id integer primary key default 1 check (id = 1),
  brand text not null default 'D.C.T',
  business_name text not null default 'DCT Electricals and Lightings',
  eyebrow text not null default 'DCT Electricals & Lightings',
  headline text not null default 'Bright ideas.<br><span>Reliable power.</span>',
  intro text not null default 'Find quality electrical supplies and lighting for your home, business or next big project. Thoughtfully selected products, dependable service, and expert help when you need it.',
  phone text not null default '',
  whatsapp text not null default '',
  email text not null default '',
  address text not null default '',
  currency text not null default 'GHS',
  logo_path text,
  hero_image_path text,
  updated_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default '',
  description text not null default '',
  price text not null default '',
  symbol text not null default '✧',
  image_path text,
  position integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.admin_users (
  email text primary key,
  created_at timestamptz not null default now()
);

grant select on public.store_settings, public.products to anon, authenticated;
grant update on public.store_settings to authenticated;
grant insert, update, delete on public.products to authenticated;

create or replace function public.is_store_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.admin_users
    where lower(email) = lower(auth.jwt() ->> 'email')
  );
$$;

revoke all on function public.is_store_admin() from public;
grant execute on function public.is_store_admin() to authenticated;

alter table public.store_settings enable row level security;
alter table public.products enable row level security;
alter table public.admin_users enable row level security;

create table if not exists public.site_visits (
  visit_id uuid primary key,
  visitor_id uuid not null,
  visited_at timestamptz not null default now()
);

create index if not exists site_visits_visited_at_idx on public.site_visits (visited_at);
create index if not exists site_visits_visitor_id_idx on public.site_visits (visitor_id);
alter table public.site_visits enable row level security;

drop policy if exists "Public can read store settings" on public.store_settings;
create policy "Public can read store settings"
  on public.store_settings for select to anon, authenticated using (true);

drop policy if exists "Store admins can update settings" on public.store_settings;
create policy "Store admins can update settings"
  on public.store_settings for update to authenticated
  using (public.is_store_admin()) with check (public.is_store_admin());

drop policy if exists "Public can read products" on public.products;
create policy "Public can read products"
  on public.products for select to anon, authenticated using (true);

drop policy if exists "Store admins can add products" on public.products;
create policy "Store admins can add products"
  on public.products for insert to authenticated with check (public.is_store_admin());

drop policy if exists "Store admins can update products" on public.products;
create policy "Store admins can update products"
  on public.products for update to authenticated
  using (public.is_store_admin()) with check (public.is_store_admin());

drop policy if exists "Store admins can delete products" on public.products;
create policy "Store admins can delete products"
  on public.products for delete to authenticated using (public.is_store_admin());

drop policy if exists "Store admins can view admin list" on public.admin_users;

drop policy if exists "Store admins can view visit totals" on public.site_visits;
create policy "Store admins can view visit totals"
  on public.site_visits for select to authenticated using (public.is_store_admin());

create or replace function public.record_store_visit(p_visitor_id uuid, p_visit_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_visitor_id is null or p_visit_id is null then
    raise exception 'Visit identifiers are required.';
  end if;
  insert into public.site_visits (visitor_id, visit_id)
  values (p_visitor_id, p_visit_id)
  on conflict (visit_id) do nothing;
end;
$$;

revoke all on function public.record_store_visit(uuid, uuid) from public;
grant execute on function public.record_store_visit(uuid, uuid) to anon, authenticated;

create or replace function public.get_store_visitor_stats()
returns table (total_views bigint, unique_visitors bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_store_admin() then
    raise exception 'Only the approved store admin can view visitor totals.'
      using errcode = '42501';
  end if;
  return query
    select count(*), count(distinct visitor_id)
    from public.site_visits;
end;
$$;

revoke all on function public.get_store_visitor_stats() from public;
grant execute on function public.get_store_visitor_stats() to authenticated;

insert into public.store_settings (id)
values (1)
on conflict (id) do nothing;

insert into public.admin_users (email)
values ('dctelectricals@gmail.com')
on conflict (email) do nothing;

insert into public.products (name, category, description, symbol, position)
select seed.name, seed.category, seed.description, seed.symbol, seed.position
from (values
  ('Electrical wires & cables', 'Electricals', 'Dependable wiring options for home and project installations.', '⌁', 1),
  ('LED lights & bulbs', 'Lighting', 'Bright, efficient lighting for all kinds of spaces.', '✧', 2),
  ('Switches & sockets', 'Electricals', 'Everyday electrical fittings with practical, clean designs.', '⏻', 3),
  ('Chandeliers & pendants', 'Lighting', 'Make a statement with lighting that brings a room together.', '♧', 4)
) as seed(name, category, description, symbol, position)
where not exists (select 1 from public.products);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'dct-store-images',
  'dct-store-images',
  true,
  15728640,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can view DCT store images" on storage.objects;
create policy "Public can view DCT store images"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'dct-store-images');

drop policy if exists "Store admins can upload DCT images" on storage.objects;
create policy "Store admins can upload DCT images"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'dct-store-images' and public.is_store_admin());

drop policy if exists "Store admins can update DCT images" on storage.objects;
create policy "Store admins can update DCT images"
  on storage.objects for update to authenticated
  using (bucket_id = 'dct-store-images' and public.is_store_admin())
  with check (bucket_id = 'dct-store-images' and public.is_store_admin());

drop policy if exists "Store admins can delete DCT images" on storage.objects;
create policy "Store admins can delete DCT images"
  on storage.objects for delete to authenticated
  using (bucket_id = 'dct-store-images' and public.is_store_admin());

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'products'
  ) then
    alter publication supabase_realtime add table public.products;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'store_settings'
  ) then
    alter publication supabase_realtime add table public.store_settings;
  end if;
end
$$;
