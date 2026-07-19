-- =====================================================================
-- GCE MASTER — INITIAL SCHEMA
-- Module 2: Supabase Configuration & Database Design
--
-- Run via: supabase db push
-- or paste into the Supabase SQL editor in order.
-- =====================================================================

-- ---------------------------------------------------------------------
-- EXTENSIONS
-- ---------------------------------------------------------------------
create extension if not exists "uuid-ossp";
create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------
-- ENUM TYPES
-- ---------------------------------------------------------------------
create type subscription_status as enum ('free', 'pending', 'premium', 'expired', 'suspended');
create type subscription_plan as enum ('monthly', 'quarterly', 'yearly');
create type exam_level as enum ('O_LEVEL', 'A_LEVEL');
create type payment_status as enum ('pending', 'approved', 'rejected');
create type paper_number as enum ('paper_1', 'paper_2', 'paper_3', 'practical');
create type notification_type as enum ('new_paper', 'subscription_expiry', 'exam_reminder', 'announcement', 'payment_update');
create type ai_role as enum ('user', 'assistant');

-- ---------------------------------------------------------------------
-- PROFILES  (extends auth.users — 1:1)
-- ---------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text not null unique,
  phone text,
  school text,
  class text,                                  -- e.g. "Upper Sixth Science"
  subscription_status subscription_status not null default 'free',
  expiry_date timestamptz,
  ai_messages_used_today int not null default 0,
  ai_messages_reset_at date not null default current_date,
  is_suspended boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_profiles_subscription_status on public.profiles(subscription_status);

-- ---------------------------------------------------------------------
-- ADMIN_USERS  (separate allow-list — never inferred from profiles)
-- ---------------------------------------------------------------------
create table public.admin_users (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'admin' check (role in ('admin', 'super_admin')),
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- SUBSCRIPTIONS  (billing history — profiles.subscription_status is the
-- current cached state, this table is the source of truth / audit trail)
-- ---------------------------------------------------------------------
create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  plan subscription_plan not null,
  started_at timestamptz not null default now(),
  expires_at timestamptz not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create index idx_subscriptions_user on public.subscriptions(user_id);
create index idx_subscriptions_active on public.subscriptions(user_id, is_active);

-- ---------------------------------------------------------------------
-- SUBJECTS
-- ---------------------------------------------------------------------
create table public.subjects (
  id uuid primary key default gen_random_uuid(),
  name text not null,                          -- "Mathematics"
  level exam_level not null,                   -- O_LEVEL / A_LEVEL
  slug text not null,                          -- "mathematics-o-level"
  icon_url text,
  description text,
  sort_order int not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (slug)
);

create index idx_subjects_level on public.subjects(level);

-- ---------------------------------------------------------------------
-- PAPERS  (one row per paper document, per subject/year/paper number)
-- ---------------------------------------------------------------------
create table public.papers (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  year int not null check (year between 2009 and extract(year from now())::int + 1),
  paper_number paper_number not null,
  title text not null,                         -- "2023 Mathematics Paper 1"
  file_path text not null,                     -- Supabase Storage object path
  file_size_bytes bigint,
  topic text,                                  -- for topical search/filter
  is_demo boolean not null default false,      -- free-tier accessible
  uploaded_by uuid references public.admin_users(id),
  created_at timestamptz not null default now(),
  unique (subject_id, year, paper_number)
);

create index idx_papers_subject_year on public.papers(subject_id, year);
create index idx_papers_topic on public.papers using gin (to_tsvector('english', coalesce(topic, '')));

-- ---------------------------------------------------------------------
-- ANSWERS  (official answers, linked 1:1 to a paper)
-- ---------------------------------------------------------------------
create table public.answers (
  id uuid primary key default gen_random_uuid(),
  paper_id uuid not null references public.papers(id) on delete cascade,
  file_path text not null,
  uploaded_by uuid references public.admin_users(id),
  created_at timestamptz not null default now(),
  unique (paper_id)
);

-- ---------------------------------------------------------------------
-- SOLUTIONS  (worked/step-by-step solutions, linked 1:1 to a paper)
-- ---------------------------------------------------------------------
create table public.solutions (
  id uuid primary key default gen_random_uuid(),
  paper_id uuid not null references public.papers(id) on delete cascade,
  file_path text,                              -- optional PDF
  content text,                                -- optional inline markdown solution
  uploaded_by uuid references public.admin_users(id),
  created_at timestamptz not null default now(),
  unique (paper_id)
);

-- ---------------------------------------------------------------------
-- AI_HISTORY  (AI Tutor chat log, per user)
-- ---------------------------------------------------------------------
create table public.ai_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  role ai_role not null,
  content text not null,
  related_paper_id uuid references public.papers(id) on delete set null,
  created_at timestamptz not null default now()
);

create index idx_ai_history_user on public.ai_history(user_id, created_at desc);

-- ---------------------------------------------------------------------
-- PAYMENTS  (manual verification workflow)
-- ---------------------------------------------------------------------
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  plan subscription_plan not null,
  amount numeric(10,2) not null,
  phone_number text not null,
  transaction_id text not null,
  screenshot_path text not null,               -- Supabase Storage object path
  status payment_status not null default 'pending',
  reviewed_by uuid references public.admin_users(id),
  reviewed_at timestamptz,
  rejection_reason text,
  created_at timestamptz not null default now()
);

create index idx_payments_status on public.payments(status);
create index idx_payments_user on public.payments(user_id);

-- ---------------------------------------------------------------------
-- NOTIFICATIONS  (per-user delivered notifications)
-- ---------------------------------------------------------------------
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete cascade,  -- null = broadcast
  type notification_type not null,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  metadata jsonb default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index idx_notifications_user on public.notifications(user_id, is_read);

-- ---------------------------------------------------------------------
-- ANNOUNCEMENTS  (admin-authored, broadcast to all / segment)
-- ---------------------------------------------------------------------
create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  target_segment text not null default 'all' check (target_segment in ('all', 'free', 'premium')),
  created_by uuid not null references public.admin_users(id),
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- APP_SETTINGS  (key/value config: prices, maintenance mode, etc.)
-- ---------------------------------------------------------------------
create table public.app_settings (
  key text primary key,
  value jsonb not null,
  updated_by uuid references public.admin_users(id),
  updated_at timestamptz not null default now()
);

insert into public.app_settings (key, value) values
  ('subscription_prices', '{"monthly": 2000, "quarterly": 5000, "yearly": 15000, "currency": "XAF"}'),
  ('maintenance_mode', '{"enabled": false, "message": ""}'),
  ('ai_free_tier_daily_limit', '{"limit": 5}');

-- =====================================================================
-- updated_at TRIGGER HELPER
-- =====================================================================
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- =====================================================================
-- AUTO-CREATE PROFILE ON SIGNUP
-- =====================================================================
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, full_name, email, phone, school, class)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    new.email,
    new.raw_user_meta_data->>'phone',
    new.raw_user_meta_data->>'school',
    new.raw_user_meta_data->>'class'
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger trg_on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =====================================================================
-- HELPER: is_admin()  — used across RLS policies
-- =====================================================================
create or replace function public.is_admin()
returns boolean as $$
  select exists (
    select 1 from public.admin_users where id = auth.uid()
  );
$$ language sql stable security definer;

-- =====================================================================
-- HELPER: is_premium()  — active, non-expired premium subscription
-- =====================================================================
create or replace function public.is_premium()
returns boolean as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and subscription_status = 'premium'
      and (expiry_date is null or expiry_date > now())
  );
$$ language sql stable security definer;

-- =====================================================================
-- ROW LEVEL SECURITY
-- =====================================================================
alter table public.profiles enable row level security;
alter table public.admin_users enable row level security;
alter table public.subscriptions enable row level security;
alter table public.subjects enable row level security;
alter table public.papers enable row level security;
alter table public.answers enable row level security;
alter table public.solutions enable row level security;
alter table public.ai_history enable row level security;
alter table public.payments enable row level security;
alter table public.notifications enable row level security;
alter table public.announcements enable row level security;
alter table public.app_settings enable row level security;

-- --- PROFILES ---
create policy "profiles_select_own_or_admin"
  on public.profiles for select
  using (auth.uid() = id or public.is_admin());

create policy "profiles_update_own"
  on public.profiles for update
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    -- Prevent self-service privilege escalation: students cannot set
    -- their own subscription_status/expiry_date directly. Those fields
    -- are only ever changed by admin actions or the payment-approval
    -- Edge Function (which runs with the service role, bypassing RLS).
    and subscription_status = (select subscription_status from public.profiles where id = auth.uid())
    and expiry_date is not distinct from (select expiry_date from public.profiles where id = auth.uid())
  );

create policy "profiles_admin_update_all"
  on public.profiles for update
  using (public.is_admin());

-- --- ADMIN_USERS --- (no client-side insert/update/delete; managed via SQL/service role only)
create policy "admin_users_select_self"
  on public.admin_users for select
  using (auth.uid() = id or public.is_admin());

-- --- SUBSCRIPTIONS ---
create policy "subscriptions_select_own_or_admin"
  on public.subscriptions for select
  using (auth.uid() = user_id or public.is_admin());

create policy "subscriptions_admin_write"
  on public.subscriptions for all
  using (public.is_admin())
  with check (public.is_admin());

-- --- SUBJECTS --- (public read, admin write)
create policy "subjects_select_all"
  on public.subjects for select
  using (true);

create policy "subjects_admin_write"
  on public.subjects for insert with check (public.is_admin());
create policy "subjects_admin_update"
  on public.subjects for update using (public.is_admin());
create policy "subjects_admin_delete"
  on public.subjects for delete using (public.is_admin());

-- --- PAPERS --- (demo papers visible to everyone signed in; full papers only to premium/admin)
create policy "papers_select_demo_or_premium"
  on public.papers for select
  using (
    is_demo = true
    or public.is_premium()
    or public.is_admin()
  );

create policy "papers_admin_write"
  on public.papers for insert with check (public.is_admin());
create policy "papers_admin_update"
  on public.papers for update using (public.is_admin());
create policy "papers_admin_delete"
  on public.papers for delete using (public.is_admin());

-- --- ANSWERS / SOLUTIONS --- (same gating as parent paper)
create policy "answers_select_gated"
  on public.answers for select
  using (
    public.is_admin()
    or exists (
      select 1 from public.papers p
      where p.id = paper_id
        and (p.is_demo = true or public.is_premium())
    )
  );
create policy "answers_admin_write" on public.answers for insert with check (public.is_admin());
create policy "answers_admin_update" on public.answers for update using (public.is_admin());
create policy "answers_admin_delete" on public.answers for delete using (public.is_admin());

create policy "solutions_select_gated"
  on public.solutions for select
  using (
    public.is_admin()
    or exists (
      select 1 from public.papers p
      where p.id = paper_id
        and (p.is_demo = true or public.is_premium())
    )
  );
create policy "solutions_admin_write" on public.solutions for insert with check (public.is_admin());
create policy "solutions_admin_update" on public.solutions for update using (public.is_admin());
create policy "solutions_admin_delete" on public.solutions for delete using (public.is_admin());

-- --- AI_HISTORY --- (strictly private to the owning user; admin read-only for support/analytics)
create policy "ai_history_select_own_or_admin"
  on public.ai_history for select
  using (auth.uid() = user_id or public.is_admin());

create policy "ai_history_insert_own"
  on public.ai_history for insert
  with check (auth.uid() = user_id);

-- --- PAYMENTS --- (students submit + view their own; only admins approve/reject)
create policy "payments_select_own_or_admin"
  on public.payments for select
  using (auth.uid() = user_id or public.is_admin());

create policy "payments_insert_own"
  on public.payments for insert
  with check (auth.uid() = user_id and status = 'pending');

create policy "payments_admin_update"
  on public.payments for update
  using (public.is_admin());

-- --- NOTIFICATIONS ---
create policy "notifications_select_own_or_broadcast"
  on public.notifications for select
  using (user_id = auth.uid() or user_id is null or public.is_admin());

create policy "notifications_update_own_read_state"
  on public.notifications for update
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy "notifications_admin_write"
  on public.notifications for insert with check (public.is_admin());

-- --- ANNOUNCEMENTS --- (public read, admin write)
create policy "announcements_select_all"
  on public.announcements for select using (true);
create policy "announcements_admin_write"
  on public.announcements for insert with check (public.is_admin());

-- --- APP_SETTINGS --- (public read for prices; admin write)
create policy "app_settings_select_all"
  on public.app_settings for select using (true);
create policy "app_settings_admin_write"
  on public.app_settings for update using (public.is_admin());

-- =====================================================================
-- STORAGE BUCKETS  (run once — Supabase Storage uses its own RLS model
-- via storage.objects policies)
-- =====================================================================
insert into storage.buckets (id, name, public)
values
  ('papers', 'papers', false),
  ('answers', 'answers', false),
  ('solutions', 'solutions', false),
  ('payment-screenshots', 'payment-screenshots', false),
  ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- Papers bucket: readable only if the matching row in public.papers passes
-- the same is_demo/is_premium gate; writable only by admins.
create policy "papers_bucket_read"
  on storage.objects for select
  using (
    bucket_id = 'papers'
    and (
      public.is_admin()
      or exists (
        select 1 from public.papers p
        where p.file_path = storage.objects.name
          and (p.is_demo = true or public.is_premium())
      )
    )
  );

create policy "papers_bucket_admin_write"
  on storage.objects for insert
  with check (bucket_id = 'papers' and public.is_admin());

-- Payment screenshots: a student can upload their own; only admins can read all.
create policy "payment_screenshots_insert_own"
  on storage.objects for insert
  with check (
    bucket_id = 'payment-screenshots'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "payment_screenshots_select_own_or_admin"
  on storage.objects for select
  using (
    bucket_id = 'payment-screenshots'
    and (
      public.is_admin()
      or (storage.foldername(name))[1] = auth.uid()::text
    )
  );

-- Avatars: public read, owner write.
create policy "avatars_public_read"
  on storage.objects for select
  using (bucket_id = 'avatars');

create policy "avatars_owner_write"
  on storage.objects for insert
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- =====================================================================
-- SEED: SUBJECTS (O Level + A Level, per spec)
-- =====================================================================
insert into public.subjects (name, level, slug, sort_order) values
  ('Mathematics', 'O_LEVEL', 'mathematics-o-level', 1),
  ('English Language', 'O_LEVEL', 'english-language-o-level', 2),
  ('Physics', 'O_LEVEL', 'physics-o-level', 3),
  ('Chemistry', 'O_LEVEL', 'chemistry-o-level', 4),
  ('Biology', 'O_LEVEL', 'biology-o-level', 5),
  ('History', 'O_LEVEL', 'history-o-level', 6),
  ('Geography', 'O_LEVEL', 'geography-o-level', 7),
  ('Economics', 'O_LEVEL', 'economics-o-level', 8),
  ('Religious Studies', 'O_LEVEL', 'religious-studies-o-level', 9),
  ('Literature', 'O_LEVEL', 'literature-o-level', 10),
  ('French', 'O_LEVEL', 'french-o-level', 11),
  ('Mathematics', 'A_LEVEL', 'mathematics-a-level', 12),
  ('Further Mathematics', 'A_LEVEL', 'further-mathematics-a-level', 13),
  ('Physics', 'A_LEVEL', 'physics-a-level', 14),
  ('Chemistry', 'A_LEVEL', 'chemistry-a-level', 15),
  ('Biology', 'A_LEVEL', 'biology-a-level', 16),
  ('Computer Science', 'A_LEVEL', 'computer-science-a-level', 17),
  ('Economics', 'A_LEVEL', 'economics-a-level', 18),
  ('Geography', 'A_LEVEL', 'geography-a-level', 19),
  ('History', 'A_LEVEL', 'history-a-level', 20),
  ('Literature', 'A_LEVEL', 'literature-a-level', 21),
  ('French', 'A_LEVEL', 'french-a-level', 22);
