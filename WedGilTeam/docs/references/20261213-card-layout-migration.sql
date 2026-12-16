-- すでにSupabaseを使っている環境に、寄せ書きの配置データを追加する。
-- Supabase Dashboard → SQL Editor に貼って、一度だけ Run する。

alter table cards
  add column if not exists layout jsonb not null default '[]'::jsonb;
