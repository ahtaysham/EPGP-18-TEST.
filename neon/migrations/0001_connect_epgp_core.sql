-- Connect EPGP core schema
-- Apply ONLY to a dedicated EPGP Network staging Neon database.
-- This migration intentionally creates no client access policies or grants.
-- RLS is enabled on every table (default deny) until the verified-auth model
-- and server-side access layer have been tested end-to-end.

begin;

create schema if not exists connect_epgp;

create table if not exists connect_epgp.member_profiles (
  id uuid primary key default gen_random_uuid(),
  auth_subject text not null unique,
  account_type text not null check (account_type in ('student','alumni')),
  cohort_code text not null,
  full_name text not null,
  iimk_email text not null,
  roll_number text,
  graduation_year integer,
  current_organisation text,
  designation text,
  industry text,
  city text,
  country text,
  professional_bio text,
  expertise_tags text[] not null default '{}',
  linkedin_url text,
  profile_visibility text not null default 'members' check (profile_visibility in ('hidden','members')),
  contact_visibility text not null default 'hidden' check (contact_visibility in ('hidden','members')),
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected','suspended')),
  verified_at timestamptz,
  verified_by uuid references connect_epgp.member_profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((account_type <> 'student') or roll_number is not null)
);

create index if not exists member_profiles_cohort_idx on connect_epgp.member_profiles(cohort_code);
create index if not exists member_profiles_directory_idx on connect_epgp.member_profiles(verification_status, profile_visibility, full_name);
create index if not exists member_profiles_industry_idx on connect_epgp.member_profiles(industry);

create table if not exists connect_epgp.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  event_type text not null default 'networking',
  starts_at timestamptz not null,
  ends_at timestamptz,
  timezone text not null default 'Asia/Kolkata',
  venue text,
  meeting_url text,
  host_profile_id uuid not null references connect_epgp.member_profiles(id),
  capacity integer check (capacity is null or capacity > 0),
  status text not null default 'draft' check (status in ('draft','published','cancelled','completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or ends_at > starts_at)
);
create index if not exists events_published_start_idx on connect_epgp.events(starts_at) where status='published';

create table if not exists connect_epgp.event_registrations (
  event_id uuid not null references connect_epgp.events(id) on delete cascade,
  profile_id uuid not null references connect_epgp.member_profiles(id) on delete cascade,
  registration_status text not null default 'registered' check (registration_status in ('registered','waitlisted','cancelled','attended')),
  registered_at timestamptz not null default now(),
  primary key (event_id, profile_id)
);

create table if not exists connect_epgp.mentorship_offers (
  id uuid primary key default gen_random_uuid(),
  mentor_profile_id uuid not null references connect_epgp.member_profiles(id) on delete cascade,
  headline text not null,
  expertise_tags text[] not null default '{}',
  industries text[] not null default '{}',
  available_slots integer not null default 0 check (available_slots >= 0),
  format text not null default 'online' check (format in ('online','in_person','hybrid')),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists connect_epgp.mentorship_requests (
  id uuid primary key default gen_random_uuid(),
  offer_id uuid not null references connect_epgp.mentorship_offers(id) on delete cascade,
  mentee_profile_id uuid not null references connect_epgp.member_profiles(id) on delete cascade,
  goals text not null,
  status text not null default 'pending' check (status in ('pending','accepted','declined','withdrawn','completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (offer_id, mentee_profile_id)
);

create table if not exists connect_epgp.opportunities (
  id uuid primary key default gen_random_uuid(),
  posted_by uuid not null references connect_epgp.member_profiles(id),
  opportunity_type text not null check (opportunity_type in ('job','referral','project','consulting','internship')),
  title text not null,
  organisation text,
  description text not null,
  location text,
  work_mode text check (work_mode in ('onsite','hybrid','remote')),
  application_url text,
  closes_at timestamptz,
  status text not null default 'pending_review' check (status in ('pending_review','published','closed','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists opportunities_published_idx on connect_epgp.opportunities(opportunity_type, created_at desc) where status='published';

create table if not exists connect_epgp.referrals (
  id uuid primary key default gen_random_uuid(),
  opportunity_id uuid not null references connect_epgp.opportunities(id) on delete cascade,
  requester_profile_id uuid not null references connect_epgp.member_profiles(id) on delete cascade,
  note text not null,
  status text not null default 'requested' check (status in ('requested','in_review','referred','declined','withdrawn')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (opportunity_id, requester_profile_id)
);

create table if not exists connect_epgp.community_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  group_type text not null default 'interest' check (group_type in ('cohort','industry','interest','regional','academic')),
  visibility text not null default 'members' check (visibility in ('members','private')),
  created_by uuid not null references connect_epgp.member_profiles(id),
  status text not null default 'active' check (status in ('active','archived','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists connect_epgp.group_members (
  group_id uuid not null references connect_epgp.community_groups(id) on delete cascade,
  profile_id uuid not null references connect_epgp.member_profiles(id) on delete cascade,
  member_role text not null default 'member' check (member_role in ('member','moderator','owner')),
  membership_status text not null default 'pending' check (membership_status in ('pending','active','removed','blocked')),
  joined_at timestamptz not null default now(),
  primary key (group_id, profile_id)
);

create table if not exists connect_epgp.conversations (
  id uuid primary key default gen_random_uuid(),
  conversation_type text not null default 'direct' check (conversation_type in ('direct','group')),
  created_by uuid not null references connect_epgp.member_profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists connect_epgp.conversation_members (
  conversation_id uuid not null references connect_epgp.conversations(id) on delete cascade,
  profile_id uuid not null references connect_epgp.member_profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  last_read_at timestamptz,
  primary key (conversation_id, profile_id)
);

create table if not exists connect_epgp.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references connect_epgp.conversations(id) on delete cascade,
  sender_profile_id uuid not null references connect_epgp.member_profiles(id),
  body text not null check (length(body) between 1 and 10000),
  sent_at timestamptz not null default now(),
  edited_at timestamptz,
  deleted_at timestamptz
);
create index if not exists messages_conversation_sent_idx on connect_epgp.messages(conversation_id, sent_at desc);

create table if not exists connect_epgp.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_profile_id uuid not null references connect_epgp.member_profiles(id),
  reported_profile_id uuid references connect_epgp.member_profiles(id),
  target_type text not null check (target_type in ('profile','event','opportunity','group','message')),
  target_id uuid not null,
  reason text not null,
  details text,
  status text not null default 'open' check (status in ('open','investigating','resolved','dismissed')),
  reviewed_by uuid references connect_epgp.member_profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists connect_epgp.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_profile_id uuid not null references connect_epgp.member_profiles(id) on delete cascade,
  notification_type text not null,
  title text not null,
  body text,
  target_type text,
  target_id uuid,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_inbox_idx on connect_epgp.notifications(recipient_profile_id, created_at desc);

create table if not exists connect_epgp.audit_log (
  id bigint generated always as identity primary key,
  actor_subject text,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Default-deny until policies are designed against the actual Neon Auth token claims.
do $$
declare t text;
begin
  foreach t in array array[
    'member_profiles','events','event_registrations','mentorship_offers',
    'mentorship_requests','opportunities','referrals','community_groups',
    'group_members','conversations','conversation_members','messages',
    'reports','notifications','audit_log'
  ] loop
    execute format('alter table connect_epgp.%I enable row level security', t);
  end loop;
end $$;

commit;
