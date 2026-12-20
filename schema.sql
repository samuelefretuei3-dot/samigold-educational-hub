-- SAMIGOLD EDUCATIONAL HUB
-- Run this file in Supabase SQL Editor. Review policies before production launch.
create extension if not exists pgcrypto;

create type public.app_role as enum ('student','tutor','admin');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  username text unique,
  email text,
  phone text,
  avatar_url text,
  bio text default '',
  school text default '',
  location text default '',
  role public.app_role not null default 'student',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.subjects (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text default '',
  created_at timestamptz not null default now()
);

create table public.topics (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  title text not null,
  description text default '',
  sort_order int default 0
);

create table public.lessons (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid references public.subjects(id) on delete set null,
  topic_id uuid references public.topics(id) on delete set null,
  title text not null,
  description text default '',
  content text default '',
  media_url text,
  media_type text check (media_type in ('video','audio','document','none')),
  is_published boolean not null default false,
  allow_download boolean not null default false,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.questions (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid references public.subjects(id) on delete set null,
  topic_id uuid references public.topics(id) on delete set null,
  question_text text not null,
  options jsonb not null check (jsonb_typeof(options)='array' and jsonb_array_length(options)=4),
  correct_option smallint not null check (correct_option between 0 and 3),
  explanation text default '',
  difficulty text default 'medium',
  is_published boolean not null default false,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.exam_sessions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id),
  mode text not null check (mode in ('practice','exam')),
  question_ids uuid[] not null,
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  score int,
  total int,
  synced_at timestamptz
);

create table public.exam_answers (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.exam_sessions(id) on delete cascade,
  question_id uuid not null references public.questions(id),
  selected_option smallint check (selected_option between 0 and 3),
  is_correct boolean,
  unique(session_id, question_id)
);

create table public.competitions (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text default '',
  starts_at timestamptz,
  ends_at timestamptz,
  is_published boolean not null default false,
  created_by uuid references public.profiles(id)
);

create table public.competition_entries (
  id uuid primary key default gen_random_uuid(),
  competition_id uuid not null references public.competitions(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  score int not null default 0,
  submitted_at timestamptz default now(),
  unique(competition_id, student_id)
);

create table public.study_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text default '',
  invite_code text not null unique default upper(substr(encode(gen_random_bytes(8),'hex'),1,8)),
  created_by uuid not null references public.profiles(id),
  created_at timestamptz default now()
);

create table public.group_members (
  group_id uuid references public.study_groups(id) on delete cascade,
  student_id uuid references public.profiles(id) on delete cascade,
  member_role text default 'member',
  joined_at timestamptz default now(),
  primary key(group_id,student_id)
);

create table public.group_messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  created_at timestamptz default now()
);

create table public.live_classes (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  subject_id uuid references public.subjects(id),
  instructor_id uuid references public.profiles(id),
  description text default '',
  starts_at timestamptz,
  duration_minutes int default 60,
  meeting_url text,
  thumbnail_url text,
  status text not null default 'upcoming' check(status in ('upcoming','live','completed','cancelled')),
  created_at timestamptz default now()
);

create table public.class_attendance (
  class_id uuid references public.live_classes(id) on delete cascade,
  student_id uuid references public.profiles(id) on delete cascade,
  joined_at timestamptz default now(),
  primary key(class_id,student_id)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  action_url text,
  created_at timestamptz default now(),
  read_at timestamptz
);

create table public.private_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  created_at timestamptz default now(),
  read_at timestamptz
);

create table public.student_questions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id),
  title text not null,
  body text not null,
  status text not null default 'open' check(status in ('open','answered','closed')),
  created_at timestamptz default now()
);

create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  published_at timestamptz default now(),
  created_by uuid references public.profiles(id)
);

create table public.lesson_progress (
  student_id uuid references public.profiles(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete cascade,
  completed_at timestamptz,
  progress_percent smallint default 0 check(progress_percent between 0 and 100),
  primary key(student_id,lesson_id)
);

-- Create profile automatically after Supabase Auth registration.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id,full_name,username,email)
  values(new.id,coalesce(new.raw_user_meta_data->>'full_name','New Student'),
    nullif(new.raw_user_meta_data->>'username',''),new.email)
  on conflict(id) do nothing;
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- Role helper: users cannot set their own role through profile updates.
create or replace function public.current_app_role()
returns public.app_role language sql stable security definer set search_path=public as $$
  select role from public.profiles where id=auth.uid()
$$;

alter table public.profiles enable row level security;
alter table public.subjects enable row level security;
alter table public.topics enable row level security;
alter table public.lessons enable row level security;
alter table public.questions enable row level security;
alter table public.exam_sessions enable row level security;
alter table public.exam_answers enable row level security;
alter table public.competitions enable row level security;
alter table public.competition_entries enable row level security;
alter table public.study_groups enable row level security;
alter table public.group_members enable row level security;
alter table public.group_messages enable row level security;
alter table public.live_classes enable row level security;
alter table public.class_attendance enable row level security;
alter table public.notifications enable row level security;
alter table public.private_messages enable row level security;
alter table public.student_questions enable row level security;
alter table public.announcements enable row level security;
alter table public.lesson_progress enable row level security;

-- Profiles: authenticated users can view student directory fields; owners update their own safe fields.
create policy "profiles readable by authenticated" on public.profiles for select to authenticated using(true);
create policy "profile owner updates safe fields" on public.profiles for update to authenticated
using(id=auth.uid()) with check(id=auth.uid() and role=(select p.role from public.profiles p where p.id=auth.uid()));
create policy "admins manage profiles" on public.profiles for all to authenticated
using(public.current_app_role()='admin') with check(public.current_app_role()='admin');

create policy "subjects visible" on public.subjects for select to authenticated using(true);
create policy "topics visible" on public.topics for select to authenticated using(true);
create policy "published lessons visible" on public.lessons for select to authenticated using(is_published or created_by=auth.uid() or public.current_app_role()='admin');
create policy "published questions visible" on public.questions for select to authenticated using(is_published or created_by=auth.uid() or public.current_app_role()='admin');
create policy "admins manage subjects" on public.subjects for all to authenticated using(public.current_app_role()='admin') with check(public.current_app_role()='admin');
create policy "admins manage topics" on public.topics for all to authenticated using(public.current_app_role()='admin') with check(public.current_app_role()='admin');
create policy "admins manage lessons" on public.lessons for all to authenticated using(public.current_app_role()='admin') with check(public.current_app_role()='admin');
create policy "admins manage questions" on public.questions for all to authenticated using(public.current_app_role()='admin') with check(public.current_app_role()='admin');

create policy "students own exam sessions" on public.exam_sessions for all to authenticated using(student_id=auth.uid() or public.current_app_role()='admin') with check(student_id=auth.uid() or public.current_app_role()='admin');
create policy "students own answers" on public.exam_answers for all to authenticated using(exists(select 1 from public.exam_sessions s where s.id=session_id and s.student_id=auth.uid()) or public.current_app_role()='admin') with check(exists(select 1 from public.exam_sessions s where s.id=session_id and s.student_id=auth.uid()) or public.current_app_role()='admin');
create policy "competitions visible" on public.competitions for select to authenticated using(is_published or public.current_app_role()='admin');
create policy "students own competition entries" on public.competition_entries for all to authenticated using(student_id=auth.uid() or public.current_app_role()='admin') with check(student_id=auth.uid() or public.current_app_role()='admin');
create policy "group members can view groups" on public.study_groups for select to authenticated using(exists(select 1 from public.group_members gm where gm.group_id=id and gm.student_id=auth.uid()) or created_by=auth.uid() or public.current_app_role()='admin');
create policy "students create groups" on public.study_groups for insert to authenticated with check(created_by=auth.uid());
create policy "group membership visible to members" on public.group_members for select to authenticated using(student_id=auth.uid() or exists(select 1 from public.group_members gm where gm.group_id=group_id and gm.student_id=auth.uid()) or public.current_app_role()='admin');
create policy "students join groups" on public.group_members for insert to authenticated with check(student_id=auth.uid());
create policy "group messages visible to members" on public.group_messages for select to authenticated using(exists(select 1 from public.group_members gm where gm.group_id=group_id and gm.student_id=auth.uid()));
create policy "members send group messages" on public.group_messages for insert to authenticated with check(sender_id=auth.uid() and exists(select 1 from public.group_members gm where gm.group_id=group_id and gm.student_id=auth.uid()));
create policy "classes visible" on public.live_classes for select to authenticated using(true);
create policy "admins and tutors manage classes" on public.live_classes for all to authenticated using(public.current_app_role() in ('admin','tutor')) with check(public.current_app_role() in ('admin','tutor'));
create policy "students own attendance" on public.class_attendance for all to authenticated using(student_id=auth.uid() or public.current_app_role() in ('admin','tutor')) with check(student_id=auth.uid());
create policy "notifications own" on public.notifications for all to authenticated using(recipient_id=auth.uid() or (recipient_id is null and public.current_app_role()='admin')) with check(recipient_id=auth.uid() or public.current_app_role()='admin');
create policy "private messages participants" on public.private_messages for select to authenticated using(sender_id=auth.uid() or recipient_id=auth.uid());
create policy "send private messages as self" on public.private_messages for insert to authenticated with check(sender_id=auth.uid());
create policy "recipient marks messages read" on public.private_messages for update to authenticated using(recipient_id=auth.uid()) with check(recipient_id=auth.uid());
create policy "student questions own or staff" on public.student_questions for select to authenticated using(student_id=auth.uid() or public.current_app_role() in ('admin','tutor'));
create policy "students submit questions" on public.student_questions for insert to authenticated with check(student_id=auth.uid());
create policy "staff answer questions" on public.student_questions for update to authenticated using(public.current_app_role() in ('admin','tutor')) with check(public.current_app_role() in ('admin','tutor'));
create policy "announcements visible" on public.announcements for select to authenticated using(true);
create policy "admins manage announcements" on public.announcements for all to authenticated using(public.current_app_role()='admin') with check(public.current_app_role()='admin');
create policy "students own lesson progress" on public.lesson_progress for all to authenticated using(student_id=auth.uid()) with check(student_id=auth.uid());

insert into public.subjects(name) values
('English Language'),('Mathematics'),('Biology'),('Chemistry'),('Physics'),('Government'),('Economics'),('Literature in English'),('Christian Religious Studies'),('Geography')
on conflict(name) do nothing;

-- IMPORTANT SECURITY NOTE:
-- Promote the first administrator manually from the Supabase SQL editor after creating their account:
-- update public.profiles set role='admin' where email='YOUR_VERIFIED_ADMIN_EMAIL';
-- Never expose the service_role key in frontend code.
