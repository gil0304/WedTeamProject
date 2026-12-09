# スターターを動く状態に保つ

このスターターは、配布した時点で `bundle install` → `ruby app.rb` で起動する。その状態を壊さないことを最優先にする。「プロっぽくしたい」だけの作り替えで起動しなくなるのが、一番困る結果だから。

## 完了と言う前の確認

`app.rb`・`Gemfile`・`models.rb`・`config/`・`db/` を変えたあとは、次の順で確かめてから完了とする。

1. `~/.rbenv/shims/bundle install`（gem が入っていないのが一番多い原因）
2. `~/.rbenv/shims/bundle exec rake db:create db:schema:load db:seed`（`db/schema.rb` からテーブルを作り直す。`db:migrate` は使わない。DB の中身で `schema.rb` が上書きされ、書いたテーブルが消えるため）
3. スモークテスト（サーバーが起動し、すべての GET ルートが表示でき、AI を使うなら実際に応答が返る）

`bundle` は必ず `~/.rbenv/shims/bundle` を使う（`/usr/bin/bundle` は古い Ruby を使ってしまう）。

## エラーの切り分け

メンバーには技術的な中身を見せず、裏でこの順に確かめる。

1. gem が入っていない（`cannot load such file`、`LoadError`）→ `bundle install`
2. DB が用意できていない（`PG::` 系、`relation does not exist`）→ `rake db:create db:schema:load db:seed`
3. AI が応答しない → セットアップ（`lit-webs-ai.sh`）が済んでいて、`ANTHROPIC_BASE_URL` などの環境変数があるかを確かめる。無ければ、セットアップのやり直しかメンターへの相談を促す。キーの値はチャットに貼らせない
4. コードの誤り（テンプレートの書き間違い、`@変数` と ERB の食い違いなど）→ ログを読んで直す
5. どうしても直らない → 深追いせず、「メンターさんと一緒に直したい」と正直に伝える

エラーを隠して「動くフリ」のまま完了にはしない。
