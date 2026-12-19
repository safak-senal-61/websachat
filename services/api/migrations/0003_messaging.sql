-- Direct messaging for the mobile social screens.
create table if not exists conversations (
    id uuid primary key default gen_random_uuid(),
    created_at timestamptz not null default now()
);
-- @@

create table if not exists conversation_members (
    conversation_id uuid not null references conversations (id) on delete cascade,
    user_id uuid not null references profiles (id) on delete cascade,
    last_read_at timestamptz not null default now(),
    joined_at timestamptz not null default now(),
    primary key (conversation_id, user_id)
);
-- @@

create index if not exists conversation_members_user_idx
    on conversation_members (user_id, joined_at desc);
-- @@

create table if not exists messages (
    id uuid primary key default gen_random_uuid(),
    conversation_id uuid not null references conversations (id) on delete cascade,
    sender_id uuid not null references profiles (id) on delete cascade,
    body text not null,
    created_at timestamptz not null default now(),
    constraint messages_body_length check (char_length(btrim(body)) between 1 and 4000)
);
-- @@

create index if not exists messages_conversation_created_idx
    on messages (conversation_id, created_at desc);
