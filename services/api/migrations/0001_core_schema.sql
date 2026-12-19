-- Websachat core domain schema.
--
-- Identity is owned by Supabase Auth. profiles.id is the Supabase auth user
-- UUID and intentionally has no cross-database foreign key.
--
-- Target: empty Neon PostgreSQL database. This migration is applied once.

-- @@
create table if not exists profiles (
    id uuid primary key,
    handle text not null,
    display_name text not null,
    bio text,
    is_private boolean not null default false,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint profiles_handle_format check (handle ~ '^[a-z0-9_]{3,30}$'),
    constraint profiles_display_name_length
        check (char_length(btrim(display_name)) between 1 and 80),
    constraint profiles_bio_length check (bio is null or char_length(bio) <= 300)
);

-- @@
create unique index if not exists profiles_handle_key on profiles (handle);

-- @@
create table if not exists media_assets (
    id uuid primary key default gen_random_uuid(),
    owner_id uuid not null references profiles (id) on delete cascade,
    provider text not null default 'r2',
    storage_key text not null,
    mime_type text not null,
    byte_size bigint not null,
    width integer,
    height integer,
    duration_ms integer,
    status text not null default 'pending',
    created_at timestamptz not null default now(),
    constraint media_assets_provider_valid check (provider in ('r2')),
    constraint media_assets_storage_key_not_blank
        check (char_length(btrim(storage_key)) > 0),
    constraint media_assets_mime_type_not_blank
        check (char_length(btrim(mime_type)) > 0),
    constraint media_assets_byte_size_positive check (byte_size > 0),
    constraint media_assets_width_positive check (width is null or width > 0),
    constraint media_assets_height_positive check (height is null or height > 0),
    constraint media_assets_duration_non_negative
        check (duration_ms is null or duration_ms >= 0),
    constraint media_assets_status_valid
        check (status in ('pending', 'ready', 'failed', 'removed')),
    constraint media_assets_provider_key_unique unique (provider, storage_key)
);

-- @@
create index if not exists media_assets_owner_created_idx
    on media_assets (owner_id, created_at desc);

-- @@
create table if not exists posts (
    id uuid primary key default gen_random_uuid(),
    author_id uuid not null references profiles (id) on delete cascade,
    caption text,
    visibility text not null default 'public',
    status text not null default 'published',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint posts_caption_length check (caption is null or char_length(caption) <= 2200),
    constraint posts_visibility_valid check (visibility in ('public', 'followers', 'private')),
    constraint posts_status_valid check (status in ('draft', 'published', 'removed'))
);

-- @@
create index if not exists posts_author_created_idx
    on posts (author_id, created_at desc);

-- @@
create index if not exists posts_public_feed_idx
    on posts (created_at desc)
    where status = 'published' and visibility = 'public';

-- @@
create table if not exists post_media (
    post_id uuid not null references posts (id) on delete cascade,
    media_id uuid not null references media_assets (id) on delete restrict,
    position smallint not null,
    primary key (post_id, position),
    constraint post_media_position_valid check (position between 0 and 9),
    constraint post_media_media_unique unique (post_id, media_id)
);

-- @@
create index if not exists post_media_media_idx on post_media (media_id);

-- @@
create table if not exists comments (
    id uuid primary key default gen_random_uuid(),
    post_id uuid not null references posts (id) on delete cascade,
    author_id uuid not null references profiles (id) on delete cascade,
    parent_id uuid references comments (id) on delete cascade,
    body text not null,
    status text not null default 'visible',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint comments_body_length check (char_length(btrim(body)) between 1 and 1000),
    constraint comments_status_valid check (status in ('visible', 'hidden', 'removed'))
);

-- @@
create index if not exists comments_post_created_idx
    on comments (post_id, created_at);

-- @@
create index if not exists comments_author_created_idx
    on comments (author_id, created_at desc);

-- @@
create table if not exists post_likes (
    post_id uuid not null references posts (id) on delete cascade,
    user_id uuid not null references profiles (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (post_id, user_id)
);

-- @@
create index if not exists post_likes_user_created_idx
    on post_likes (user_id, created_at desc);

-- @@
create table if not exists post_saves (
    post_id uuid not null references posts (id) on delete cascade,
    user_id uuid not null references profiles (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (post_id, user_id)
);

-- @@
create index if not exists post_saves_user_created_idx
    on post_saves (user_id, created_at desc);

-- @@
create table if not exists follows (
    follower_id uuid not null references profiles (id) on delete cascade,
    following_id uuid not null references profiles (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (follower_id, following_id),
    constraint follows_not_self check (follower_id <> following_id)
);

-- @@
create index if not exists follows_following_created_idx
    on follows (following_id, created_at desc);
