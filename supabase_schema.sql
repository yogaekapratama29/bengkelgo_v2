-- ═══════════════════════════════════════════════════════════════
-- BengkelGo — Supabase Schema Setup
-- Jalankan script ini di Supabase SQL Editor
-- ═══════════════════════════════════════════════════════════════

-- ─── 1. Tabel profiles ───────────────────────────────────────────
-- Menyimpan data user & role (pengguna / teknisi / bengkel)

create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  email       text not null,
  name        text not null default 'Pengguna',
  role        text not null default 'pengguna'
                check (role in ('pengguna', 'teknisi', 'bengkel')),
  phone       text,
  avatar_url  text,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- Aktifkan Row Level Security
alter table public.profiles enable row level security;

-- Policy: User hanya bisa baca/edit profil sendiri
create policy "Users can view own profile"
  on public.profiles for select
  using (auth.uid() = id);

create policy "Users can update own profile"
  on public.profiles for update
  using (auth.uid() = id);

create policy "Users can insert own profile"
  on public.profiles for insert
  with check (auth.uid() = id);

-- ─── 2. Tabel orders ─────────────────────────────────────────────
-- Menyimpan semua order layanan darurat kendaraan

create table if not exists public.orders (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references public.profiles(id),
  technician_id  uuid references public.profiles(id),
  bengkel_id     uuid references public.profiles(id),
  service_type   text not null,
  status         text not null default 'pending'
                   check (status in ('pending', 'accepted', 'in_progress', 'done', 'cancelled')),
  latitude       double precision,
  longitude      double precision,
  price          numeric(12,2),
  notes          text,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

alter table public.orders enable row level security;

-- Pengguna bisa lihat order miliknya
create policy "Pengguna can view own orders"
  on public.orders for select
  using (auth.uid() = user_id);

-- Teknisi bisa lihat order yang di-assign ke mereka
create policy "Teknisi can view assigned orders"
  on public.orders for select
  using (auth.uid() = technician_id);

-- Bengkel bisa lihat semua order pending + order bengkelnya
create policy "Bengkel can view orders"
  on public.orders for select
  using (
    auth.uid() = bengkel_id
    or status = 'pending'
  );

-- Pengguna bisa buat order baru
create policy "Pengguna can create orders"
  on public.orders for insert
  with check (auth.uid() = user_id);

-- Teknisi & Bengkel bisa update status order
create policy "Teknisi can update order status"
  on public.orders for update
  using (auth.uid() = technician_id or auth.uid() = bengkel_id);

-- ─── 3. Tabel technicians ────────────────────────────────────────
-- Info tambahan untuk teknisi (status online, rating, dll)

create table if not exists public.technicians (
  id           uuid primary key references public.profiles(id) on delete cascade,
  is_online    boolean not null default false,
  rating       numeric(3,2) default 5.0,
  total_trips  integer default 0,
  latitude     double precision,
  longitude    double precision,
  updated_at   timestamptz not null default now()
);

alter table public.technicians enable row level security;

create policy "Technicians are publicly readable"
  on public.technicians for select
  using (true);

create policy "Technician can update own record"
  on public.technicians for update
  using (auth.uid() = id);

-- ─── 4. Realtime — aktifkan untuk tabel orders & technicians ─────
-- Di Supabase Dashboard → Database → Replication → aktifkan:
--   public.orders  (INSERT, UPDATE, DELETE)
--   public.technicians (UPDATE)

-- Atau via SQL:
alter publication supabase_realtime add table public.orders;
alter publication supabase_realtime add table public.technicians;

-- ─── 5. Trigger: auto update `updated_at` ────────────────────────

create or replace function public.handle_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger orders_updated_at
  before update on public.orders
  for each row execute function public.handle_updated_at();

create trigger profiles_updated_at
  before update on public.profiles
  for each row execute function public.handle_updated_at();

create trigger technicians_updated_at
  before update on public.technicians
  for each row execute function public.handle_updated_at();

-- ─── 6. Trigger: auto-create profile saat user baru signup ───────
-- (Opsional jika menggunakan Supabase Auth)

create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, name, role)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'name', 'Pengguna'),
    coalesce(new.raw_user_meta_data->>'role', 'pengguna')
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ═══════════════════════════════════════════════════════════════
-- Selesai! Sekarang set URL dan Anon Key di:
-- lib/core/services/supabase_service.dart
-- ═══════════════════════════════════════════════════════════════
