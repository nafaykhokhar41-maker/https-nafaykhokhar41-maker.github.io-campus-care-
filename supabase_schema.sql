-- CampusCare Supabase setup
-- Run the complete script in Supabase Dashboard > SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null default '',
  roll_number text,
  role text not null default 'student' check (role in ('student','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.complaints (
  id uuid primary key default gen_random_uuid(),
  complaint_code text not null unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  student_email text not null,
  student_name text not null,
  title text not null,
  category text not null,
  location text,
  details text not null,
  department text,
  assigned_worker text,
  status text not null default 'Pending'
    check (status in ('Pending','Assigned','In Progress','Resolved')),
  solution text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists complaints_user_id_idx on public.complaints(user_id);
create index if not exists complaints_created_at_idx on public.complaints(created_at desc);

-- Every newly registered account is a student by default.
-- Never accept an admin role from the browser during sign-up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, roll_number, role)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'roll_number',
    'student'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

create or replace function public.is_campuscare_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

alter table public.profiles enable row level security;
alter table public.complaints enable row level security;

drop policy if exists "Read own profile or admin reads all" on public.profiles;
create policy "Read own profile or admin reads all"
on public.profiles for select to authenticated
using (id = auth.uid() or public.is_campuscare_admin());

drop policy if exists "Students read own complaints and admins read all" on public.complaints;
create policy "Students read own complaints and admins read all"
on public.complaints for select to authenticated
using (user_id = auth.uid() or public.is_campuscare_admin());

drop policy if exists "Students submit their own complaints" on public.complaints;
create policy "Students submit their own complaints"
on public.complaints for insert to authenticated
with check (
  user_id = auth.uid()
  and not public.is_campuscare_admin()
);

drop policy if exists "Only admins update complaints" on public.complaints;
create policy "Only admins update complaints"
on public.complaints for update to authenticated
using (public.is_campuscare_admin())
with check (public.is_campuscare_admin());

-- Enable live database change events for the complaints table.
do $$
begin
  alter publication supabase_realtime add table public.complaints;
exception when duplicate_object then
  null;
end $$;

-- IMPORTANT: after registering your real admin account, promote it manually:
-- update public.profiles set role = 'admin' where email = 'your-real-admin-email@university.edu';
