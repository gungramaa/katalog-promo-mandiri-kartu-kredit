-- Jalankan SELURUH isi file ini SEKALI di Supabase: SQL Editor -> New query -> Run

create table areas (id bigint generated always as identity primary key, name text not null unique check (length(name) between 1 and 50));
create table categories (id bigint generated always as identity primary key, name text not null unique check (length(name) between 1 and 50));
create table promos (
  id bigint generated always as identity primary key,
  merchant_name text not null check (length(merchant_name) between 1 and 120),
  headline text not null check (length(headline) between 1 and 255),
  promo_url text not null check (promo_url ~* '^https?://' and length(promo_url) <= 500),
  logo_path text,
  start_date date not null,
  end_date date not null,
  category_id bigint not null references categories(id) on delete restrict,
  description text check (length(description) <= 1000),
  is_active boolean not null default true,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  check (end_date >= start_date)
);
create table promo_areas (
  promo_id bigint not null references promos(id) on delete cascade,
  area_id bigint not null references areas(id) on delete restrict,
  primary key (promo_id, area_id)
);
create table admins (user_id uuid primary key references auth.users(id) on delete cascade);

insert into areas (name) values ('Bali'), ('NTB'), ('NTT');
insert into categories (name) values ('Travel'), ('Hotel'), ('Resto'), ('Beauty'), ('Entertainment'), ('Shopping'), ('Lainnya');

create or replace function is_admin() returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.admins where user_id = auth.uid()) $$;

create or replace function touch_updated_at() returns trigger language plpgsql as $$ begin new.updated_at = now(); return new; end $$;
create trigger promos_touch before update on promos for each row execute function touch_updated_at();

-- Keamanan (Row Level Security)
alter table areas enable row level security;
alter table categories enable row level security;
alter table promos enable row level security;
alter table promo_areas enable row level security;
alter table admins enable row level security;

create policy "baca area" on areas for select to anon, authenticated using (true);
create policy "baca kategori" on categories for select to anon, authenticated using (true);
-- Publik hanya melihat promo aktif dan sedang berlaku (zona waktu WITA); admin melihat semua
create policy "baca promo" on promos for select to anon, authenticated using (
  is_admin() or (is_active and (now() at time zone 'Asia/Makassar')::date between start_date and end_date));
create policy "baca promo_areas" on promo_areas for select to anon, authenticated
  using (exists (select 1 from promos p where p.id = promo_areas.promo_id));
create policy "cek admin sendiri" on admins for select to authenticated using (user_id = auth.uid());

create policy "admin kelola area" on areas for all to authenticated using (is_admin()) with check (is_admin());
create policy "admin kelola kategori" on categories for all to authenticated using (is_admin()) with check (is_admin());
create policy "admin kelola promo" on promos for all to authenticated using (is_admin()) with check (is_admin());
create policy "admin kelola promo_areas" on promo_areas for all to authenticated using (is_admin()) with check (is_admin());

-- Simpan promo + area dalam satu transaksi (mengikuti RLS: hanya admin yang berhasil)
create or replace function save_promo(p_id bigint, p jsonb, area_ids bigint[]) returns bigint
language plpgsql security invoker set search_path = public as $$
declare v_id bigint;
begin
  if coalesce(array_length(area_ids, 1), 0) = 0 then raise exception 'Pilih minimal satu area'; end if;
  if p_id is null then
    insert into promos (merchant_name, headline, promo_url, logo_path, start_date, end_date, category_id, description, is_active)
    values (p->>'merchant_name', p->>'headline', p->>'promo_url', p->>'logo_path', (p->>'start_date')::date, (p->>'end_date')::date,
            (p->>'category_id')::bigint, p->>'description', (p->>'is_active')::boolean) returning id into v_id;
  else
    update promos set merchant_name = p->>'merchant_name', headline = p->>'headline', promo_url = p->>'promo_url', logo_path = p->>'logo_path',
      start_date = (p->>'start_date')::date, end_date = (p->>'end_date')::date, category_id = (p->>'category_id')::bigint,
      description = p->>'description', is_active = (p->>'is_active')::boolean where id = p_id returning id into v_id;
    if v_id is null then raise exception 'Promo tidak ditemukan atau akses ditolak'; end if;
  end if;
  delete from promo_areas where promo_id = v_id;
  insert into promo_areas (promo_id, area_id) select v_id, unnest(area_ids);
  return v_id;
end $$;

-- Penyimpanan logo: publik boleh melihat, hanya admin yang boleh mengelola; JPG/PNG/WEBP maks. 2 MB
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('logos', 'logos', true, 2097152, array['image/jpeg', 'image/png', 'image/webp']) on conflict (id) do nothing;
create policy "admin upload logo" on storage.objects for insert to authenticated with check (bucket_id = 'logos' and is_admin());
create policy "admin ubah logo" on storage.objects for update to authenticated using (bucket_id = 'logos' and is_admin());
create policy "admin hapus logo" on storage.objects for delete to authenticated using (bucket_id = 'logos' and is_admin());

-- LANGKAH TERAKHIR (setelah membuat user di Authentication -> Users), jadikan user itu admin:
-- insert into admins (user_id) select id from auth.users where email = 'EMAIL_ADMIN_ANDA';
