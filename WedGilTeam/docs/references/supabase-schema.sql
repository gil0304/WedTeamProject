-- 寄せ書きアプリの共通データベース（Supabase / PostgreSQL）
-- iPhone アプリと Web サイトの両方がこの表を使う。
-- 手順：Supabase の SQL Editor に全部貼って Run（一度だけ）。
-- ログインはまだないので、デモ用に anon（公開キー）から読み書きできる設定にしてある。
-- 本番のログインはメンターと相談してから決める。

create extension if not exists pgcrypto;

-- グループ（コードで参加する単位）
create table if not exists groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  code text not null unique,
  created_by text not null,
  created_at timestamptz not null default now()
);

-- メッセージ（1人1つ。書き直すと置き換わる）
create table if not exists messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references groups(id) on delete cascade,
  author_name text not null,
  kind text not null default 'text' check (kind in ('text', 'voice')),
  body text,
  audio_url text,
  created_at timestamptz not null default now(),
  unique (group_id, author_name)
);

-- 寄せ書き（グループにつき1つ）
-- id は NFC タグに書く URL の一部になるので、書き直しても変えない。
create table if not exists cards (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null unique references groups(id) on delete cascade,
  title text not null,
  shape text not null default 'letter' check (shape in ('letter', 'card')),
  color text not null default 'pink',
  -- メッセージごとの位置・幅・高さ・傾き・文字色・付箋色・付箋形状。iPhone と Web で共用する。
  layout jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

-- すでに cards 表を作ってある環境にも layout を追加する。
alter table cards add column if not exists layout jsonb not null default '[]'::jsonb;

-- デモ用の公開設定（ログインなし）
alter table groups enable row level security;
alter table messages enable row level security;
alter table cards enable row level security;

create policy "demo: groups all" on groups for all to anon using (true) with check (true);
create policy "demo: messages all" on messages for all to anon using (true) with check (true);
create policy "demo: cards all" on cards for all to anon using (true) with check (true);

-- 音声メッセージの保存先（公開バケット「voices」）
insert into storage.buckets (id, name, public)
values ('voices', 'voices', true)
on conflict (id) do nothing;

create policy "demo: voices all" on storage.objects for all to anon
  using (bucket_id = 'voices') with check (bucket_id = 'voices');
