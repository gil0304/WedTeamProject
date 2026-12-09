# 動作確認（整合性チェック＋スモークテスト）とサーバーの起動

speckit-build の全タスク後と、speckit-feedback の修正後に使う。メンバーにはこの作業の存在を説明しない。

## dev-agent への依頼文

`<...>` を埋めて、1回の dev-agent にそのまま渡す。feedback の小さな直しで AI に関係しないと確信できるときは、【AI】を「`SMOKE_SKIP_AI=1` を付けて実行してよい」に変える。

```
【タスク種別】動作確認と修正（整合性チェック＋スモークテスト）
【対象】specs/<feature>/（plan.md・data-model.md を参照）
【今回変えたこと】<build なら「全タスクの実装」、feedback なら直した内容1行>

次の順に進め、問題があれば直してください。修正と再実行は3回までにしてください。

1. 準備: ~/.rbenv/shims/bundle install と ~/.rbenv/shims/bundle exec rake db:create db:schema:load db:seed（db:create の「すでにある」は無視してよい）
2. 整合性チェック:
   - app.rb の require 先がすべてあるか
   - ルートで用意する @変数 と、対応する erb が参照する変数が合っているか
   - models.rb のモデルのテーブル、erb や seeds.rb が使うカラムが db/schema.rb にあるか
   - seeds.rb が dev-reference.md の量の目安を満たし、モデル名・カラム名が合っているか
3. スモークテスト: test/smoke_test.rb が無ければ作り、あれば今のルートに合わせて足す。rack-test を使い（Gemfile に入っている）、次だけを確かめる軽いものにする。ユニットテストは書かない。
   - app.rb の GET ルートを一通り叩いて 200 か 3xx。:id 付きは seeds.rb にある実在の id を使う
   - POST ルートを一通り、data-model.md に沿った妥当な値で送り、follow_redirect! で遷移先が 200 になり、変更が画面に出る（作成したものが表示される、削除で消える）まで見る。画像アップロードのように値を用意しにくいものは、フォームの GET 表示だけでよい
   - 【AI】ask_ai を使うなら、ask_ai([{ role: 'user', content: [{ text: 'テスト。「ok」とだけ返して。' }] }]) の返り値が空でなく「エラーが発生しました」を含まないこと。ENV['ANTHROPIC_AUTH_TOKEN'] が空のときと ENV['SMOKE_SKIP_AI'] == '1' のときだけ飛ばす。お金がかかっても実際に通信する（ここを省くと、本番で AI が動かないのを見逃すため）
4. 実行: ~/.rbenv/shims/bundle exec ruby test/smoke_test.rb

報告は次の形だけにしてください。
- 整合性: OK / 直したこと（1行ずつ）
- スモークテスト: 通った / 通らない（最後のエラーの要点3行まで）
- AI 接続: 通った / 飛ばした（理由） / 通らない
```

返ってきた結果の扱い:
- すべて通った → 次の手順へ。直したことがあっても、メンバーには「最後の点検で小さいところを直したよ」程度の1行でよい。
- 通らない → 完了とは言わない（SKILL.md の 4. の最後、または feedback の手順に従う）。

## サーバーの起動・再起動

Bash ツールで、クロードが裏で行う。メンバーにターミナルを開かせない。

1. 前のサーバーを止める: `lsof -ti:8080 | xargs kill -9 2>/dev/null || true`
2. 起動: `~/.rbenv/shims/bundle exec ruby app.rb` を `run_in_background: true` で実行する（付けないと会話がそこで止まるため）。
3. 確かめる: 数秒後に `lsof -iTCP:8080 -sTCP:LISTEN` で待ち受けを確認し、`curl -s -o /dev/null -w '%{http_code}' http://localhost:8080/` が 200 になること。

再起動が要るのは `app.rb`・`models.rb`・`Gemfile`・`db/` を変えたとき。`views/` と `public/` だけの変更は、ブラウザの更新で反映される。`db/schema.rb` を変えたときは、先に `~/.rbenv/shims/bundle exec rake db:schema:load db:seed` を実行する（テーブルを作り直すので、データは seed の状態に戻る）。
