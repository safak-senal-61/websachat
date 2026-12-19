-- Video/voice call bookkeeping. Media itself never touches this API; Agora or
-- Cloudflare RealtimeKit carry it. These tables bind each channel to one
-- provider and track participant minutes so free monthly quotas are never exceeded.
-- @@
create table if not exists call_channels (
    channel text primary key,
    provider text not null check (provider in ('agora', 'realtimekit')),
    rtk_meeting_id text,
    created_by uuid not null,
    created_at timestamptz not null default now()
);

-- @@
create table if not exists call_sessions (
    id uuid primary key default gen_random_uuid(),
    channel text not null references call_channels (channel) on delete cascade,
    user_id uuid not null,
    provider text not null check (provider in ('agora', 'realtimekit')),
    started_at timestamptz not null default now(),
    ended_at timestamptz,
    minutes integer
);

-- @@
create index if not exists call_sessions_provider_started_idx
    on call_sessions (provider, started_at);
-- @@
create index if not exists call_sessions_user_open_idx
    on call_sessions (user_id, channel) where ended_at is null;
