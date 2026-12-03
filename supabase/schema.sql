-- HealthBridge database schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  role text not null default 'patient' check (role in ('patient','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.doctors (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  specialty text not null,
  consultation_fee integer not null default 0 check (consultation_fee >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.appointments (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles(id) on delete cascade,
  doctor_id uuid not null references public.doctors(id),
  appointment_date timestamptz not null,
  reason text not null,
  status text not null default 'pending' check (status in ('pending','confirmed','completed','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles(id) on delete cascade,
  appointment_id uuid references public.appointments(id) on delete set null,
  amount_pkr integer not null check (amount_pkr > 0),
  provider text not null check (provider in ('jazzcash','easypaisa','bank','card')),
  status text not null default 'pending' check (status in ('pending','paid','failed','refunded')),
  provider_reference text,
  created_at timestamptz not null default now()
);

-- Create profile automatically after signup.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''));
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- Helper function avoids recursive profile RLS when checking admin role.
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'admin'
  );
$$;

alter table public.profiles enable row level security;
alter table public.doctors enable row level security;
alter table public.appointments enable row level security;
alter table public.payments enable row level security;

drop policy if exists "profile select own or admin" on public.profiles;
create policy "profile select own or admin" on public.profiles for select
using (id = (select auth.uid()) or public.is_admin());
drop policy if exists "profile update own" on public.profiles;
create policy "profile update own" on public.profiles for update
using (id = (select auth.uid())) with check (id = (select auth.uid()) and role = 'patient');

drop policy if exists "doctors visible" on public.doctors;
create policy "doctors visible" on public.doctors for select using (active or public.is_admin());
drop policy if exists "admin manage doctors" on public.doctors;
create policy "admin manage doctors" on public.doctors for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "patient view own appointments" on public.appointments;
create policy "patient view own appointments" on public.appointments for select
using (patient_id = (select auth.uid()) or public.is_admin());
drop policy if exists "patient create own appointment" on public.appointments;
create policy "patient create own appointment" on public.appointments for insert
with check (patient_id = (select auth.uid()));
drop policy if exists "admin update appointments" on public.appointments;
create policy "admin update appointments" on public.appointments for update
using (public.is_admin()) with check (public.is_admin());

drop policy if exists "patient view own payments" on public.payments;
create policy "patient view own payments" on public.payments for select
using (patient_id = (select auth.uid()) or public.is_admin());
-- Payment rows should be created/updated only by trusted server-side payment verification.
drop policy if exists "admin manage payments" on public.payments;
create policy "admin manage payments" on public.payments for all
using (public.is_admin()) with check (public.is_admin());

grant usage on schema public to anon, authenticated;
grant select on public.doctors to anon, authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update on public.appointments to authenticated;
grant select on public.payments to authenticated;
grant execute on function public.is_admin() to authenticated;

insert into public.doctors(name,specialty,consultation_fee) values
('Dr. Ayesha Khan','General Physician',1500),
('Dr. Hamza Ali','Cardiologist',2500),
('Dr. Sara Ahmed','Dermatologist',2000)
on conflict do nothing;

-- IMPORTANT: After the first user signs up, promote that user from the SQL Editor:
-- update public.profiles set role = 'admin' where id = 'AUTH_USER_UUID';
-- Never let a public signup form choose its own role.
