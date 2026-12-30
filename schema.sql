-- DABSHA database schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  full_name text not null default '',
  role text not null default 'student' check (role in ('student','admin')),
  created_at timestamptz not null default now()
);
create table if not exists public.courses (
  id text primary key,
  title text not null,
  description text not null default '',
  level text not null default 'مبتدئ',
  published boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  course_id text not null references public.courses(id) on delete cascade,
  title text not null,
  content text not null default '',
  video_url text,
  position int not null default 0,
  published boolean not null default false
);
create table if not exists public.enrollments (
  student_id uuid not null references public.profiles(id) on delete cascade,
  course_id text not null references public.courses(id) on delete cascade,
  progress int not null default 0 check(progress between 0 and 100),
  created_at timestamptz not null default now(),
  primary key(student_id,course_id)
);
create table if not exists public.lesson_progress (
  student_id uuid not null references public.profiles(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  completed boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key(student_id,lesson_id)
);
create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check(status in ('pending','active','expired','cancelled')),
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now()
);

-- The login page accepts username. This RPC safely resolves it to the auth email
-- used internally. The synthetic email must be used when creating student accounts.
create or replace function public.username_to_email(p_username text)
returns text language sql security definer set search_path = public
as $$
  select u.email
  from public.profiles p join auth.users u on u.id=p.id
  where lower(p.username)=lower(trim(p_username))
  limit 1;
$$;
revoke all on function public.username_to_email(text) from public;
grant execute on function public.username_to_email(text) to anon, authenticated;

alter table public.profiles enable row level security;
alter table public.courses enable row level security;
alter table public.lessons enable row level security;
alter table public.enrollments enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.subscriptions enable row level security;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;

create policy "profiles self or admin read" on public.profiles for select to authenticated using (id=auth.uid() or public.is_admin());
create policy "profiles self update" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid() and role='student');
create policy "courses visible" on public.courses for select to authenticated using(published or public.is_admin());
create policy "admin manages courses" on public.courses for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "lessons visible" on public.lessons for select to authenticated using(published or public.is_admin());
create policy "admin manages lessons" on public.lessons for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "enrollments own or admin" on public.enrollments for select to authenticated using(student_id=auth.uid() or public.is_admin());
create policy "enrollments admin manages" on public.enrollments for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "progress own or admin" on public.lesson_progress for select to authenticated using(student_id=auth.uid() or public.is_admin());
create policy "progress own insert" on public.lesson_progress for insert to authenticated with check(student_id=auth.uid());
create policy "progress own update" on public.lesson_progress for update to authenticated using(student_id=auth.uid()) with check(student_id=auth.uid());
create policy "subscriptions own or admin" on public.subscriptions for select to authenticated using(student_id=auth.uid() or public.is_admin());
create policy "subscriptions admin manages" on public.subscriptions for all to authenticated using(public.is_admin()) with check(public.is_admin());

insert into public.courses(id,title,description,level) values
('web','تطوير الويب','ابدأ من HTML وCSS ثم JavaScript وابنِ مواقع حقيقية.','مبتدئ إلى متقدم'),
('python','لغة Python','تعلم أساسيات البرمجة وحل المشكلات بمشروعات عملية.','مبتدئ'),
('ai','الذكاء الاصطناعي','افهم أساسيات الذكاء الاصطناعي وتطبيقاته الحديثة.','متوسط')
on conflict(id) do nothing;

-- IMPORTANT: create users via Supabase Auth (or a trusted server-side admin tool),
-- using email username@students.dabsha.app and a password set for each student.
-- Then insert a matching profiles row. Never expose the service_role key in the browser.


-- Quizzes and questions
create table if not exists public.quizzes (
  id uuid primary key default gen_random_uuid(),
  course_id text not null references public.courses(id) on delete cascade,
  title text not null,
  published boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists public.quiz_questions (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  question text not null,
  options jsonb not null default '[]'::jsonb,
  correct_option int not null,
  position int not null default 0
);
create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  score int not null default 0,
  submitted_at timestamptz not null default now()
);
alter table public.quizzes enable row level security;
alter table public.quiz_questions enable row level security;
alter table public.quiz_attempts enable row level security;
create policy "published quizzes or admin" on public.quizzes for select to authenticated using(published or public.is_admin());
create policy "admin manages quizzes" on public.quizzes for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "questions for published quizzes" on public.quiz_questions for select to authenticated using(exists(select 1 from public.quizzes q where q.id=quiz_id and (q.published or public.is_admin())));
create policy "admin manages questions" on public.quiz_questions for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "attempts own or admin" on public.quiz_attempts for select to authenticated using(student_id=auth.uid() or public.is_admin());
create policy "student submits own attempt" on public.quiz_attempts for insert to authenticated with check(student_id=auth.uid());
