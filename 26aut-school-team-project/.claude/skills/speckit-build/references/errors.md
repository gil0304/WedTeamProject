# 起動・実行のエラー（starter-health.md の切り分けに足す分）

まず starter-health.md の「エラーの切り分け」の順に確かめる。ここには、そこに無いものだけを書く。メンバーには中身を見せず、「ちょっと手直ししてるね」程度の1行で伝える。

- **`Could not find 'bundler'` や Ruby のバージョン違い**: `bundle` が `/usr/bin/bundle` など別の Ruby のものになっている。すべて `~/.rbenv/shims/bundle` のフルパスで打ち直す。
- **`Address already in use`（8080 番がふさがっている）**: 前のサーバーが残っている。`lsof -ti:8080 | xargs kill -9 2>/dev/null || true` のあと起動し直す。
- **`relation does not exist` / カラムが無い（`unknown attribute` など）**: `db/schema.rb` が DB に反映されていない。`~/.rbenv/shims/bundle exec rake db:schema:load db:seed` のあと起動し直す（`db:migrate` は使わない）。
- **`PG::ConnectionBad` / `could not connect to server`**: まず `rake db:create` を試す。それでも同じなら PostgreSQL 自体が止まっている。Cloud9 では `sudo systemctl start postgresql` を試し、動かなければメンターに相談する。
- **起動はするが画面が 500 になる**: `curl -s http://localhost:8080/<そのパス>` で再現し、返ってきたエラー表示とサーバーの出力（バックグラウンド起動の出力）から、ファイルと行を特定する。エラーの全文と該当ファイルを dev-agent に渡して直させる。
- **`SyntaxError` `NameError` `NoMethodError` など、コードの誤り**: 上と同じく dev-agent に直させ、再起動して確かめる。

同じ問題に3回直して通らないとき、または原因の見当がつかないときは、深追いしない。メンバーには「ここは僕だけじゃ直しきれないから、メンターさんと一緒に見てほしいんだ」と伝え、メンター向けにエラーの要点を5行ほどにまとめて会話に出す。動くフリのまま完了にはしない。
