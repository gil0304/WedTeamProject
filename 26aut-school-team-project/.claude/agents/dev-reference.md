# 実装ルール集（dev-agent 用）

dev-agent が実装の前に読むルール。前半は毎回使う内容、最後の「必要なときだけ読む節」は該当する作業のときだけ読めばよい。

## 技術スタック

- Ruby 3.4.1 / Sinatra 3.2 / ActiveRecord 7.0（sinatra-activerecord）/ PostgreSQL / ERB。サーバーは Puma。
- Gemfile と Gemfile.lock は変えない（gem の追加・バージョン変更をしない）。配布した状態で起動することが保証されている組み合わせなので、変えると Cloud9 で動かなくなる恐れがあるため。必要なもの（`faraday`・`dotenv`・`rack-test`・`bcrypt`）は最初から入っている。
- JS フレームワーク（React、Vue など）は使わない。HTML と ERB、必要なら素の JavaScript を少しだけ。
- 見た目は `views/layout.erb` で CDN 読み込み済みの Tailwind CSS（typography プラグイン付き）・DaisyUI 4・Phosphor Icons・Google Fonts（Noto Sans JP / Inter）・marked.js を使う。ビューにはユーティリティクラスを直書きする。`public/css/style.css` は Tailwind で書けないもの（独自アニメーション、特殊な疑似要素など）にだけ使う。
- `bundle` は `~/.rbenv/shims/bundle` を使う（`/usr/bin/bundle` は古い Ruby を使ってしまうため）。DB の準備は `~/.rbenv/shims/bundle exec rake db:create db:schema:load db:seed`。

## Cloud9 の起動設定

`app.rb` の次の2行は消さない・変えない。Cloud9 のプレビューは `0.0.0.0` にバインドした 8080〜8082 番しか見られないため（8080 はアプリ、8081 はモックの配信に使う）。

```ruby
set :bind, '0.0.0.0'
set :port, 8080
```

## ファイル構成と分割

基本はテンプレートの構成のまま作る。

```
app.rb            # ルート（get / post）と ask_ai
models.rb         # ActiveRecord のモデル定義
db/schema.rb      # テーブル定義（ActiveRecord::Schema.define の中に create_table を書く）
db/seeds.rb       # 初期データ
config/database.yml
views/layout.erb  # 共通の枠（CDN 読み込み、data-theme、markdown 整形）
views/*.erb       # 画面
public/css/style.css
public/uploads/   # アップロード画像の保存先（.gitkeep あり、.gitignore 済み）
test/smoke_test.rb  # スモークテスト（必要になったら作る）
```

`app.rb` がメンバーにとって読みづらいほど長くなったとき（目安 300 行超）だけ、分割してよい。

- ルートが多い → `routes/posts.rb` のように機能ごとに分け、`app.rb` から `require_relative` する
- 同じ処理を複数のルートで使う → `helpers/` に切り出す

分割は「メンバーがどこに書いてあるか分からなくなる」のを防ぐためだけに行う。「綺麗に見せたい」「プロっぽくしたい」だけの理由では分けない。エラーハンドリング専用のファイルは作らない。

## コーディングの原則

読むのはプログラミング初心者の中高生なので、短く、読める形にする。

- 余計なことをしない。頼まれていない機能、エラーハンドリング（`rescue`、エラーページ）、バリデーションは足さない。コードが長くなって読めなくなるため。
- ログインや認証は作らない（`bcrypt` は入っているが、メンターと相談して決める領域のため）。tasks にあるときだけ実装する。
- 1つのルート（get / post）に1つの役割。
- 変数名・ルート名・テーブル名は英語で短く。コメントは日本語で、「何をしているか」を細かい単位で書く。
- ルートごとに見出しコメントのブロックを付ける。

```ruby
# ============================================
# トップページを表示するルート
# ブラウザで「/」にアクセスしたときに動く
# ============================================
get '/' do
  # データベースから全ての投稿を、新しい順に取り出す
  @posts = Post.order(created_at: :desc)

  # index.erb という画面を表示する
  erb :index
end
```

- テーブルは `db/schema.rb` に `create_table` で書く（マイグレーションファイルは作らない。テンプレートが schema.rb 方式のため）。DB への反映は `rake db:schema:load`（テーブルを作り直すのでデータは消える。続けて `db:seed`）。`rake db:migrate` は実行しない（DB の中身で `schema.rb` が上書きされ、書いたテーブルが消えるため）。モデルは `models.rb` に `class Post < ActiveRecord::Base` の形で足す。
- `views/layout.erb` の `data-theme` は、plan.md の「デザイン仕様（固定）」のテーマに書き換える。`<title>` もサービス名にする。

## 絵文字を生成物に入れない

`views/*.erb`、`app.rb`、`models.rb`、`db/*.rb`、`public/css/`、spec などの書類に絵文字を書かない。絵文字は「生成 AI が作った感」が強く出て、サービスが安っぽく見えるため。アイコンが欲しいところは Phosphor Icons（`<i class="ph ph-heart"></i>`、塗りは `ph-fill`）を使う。

## AI を使う機能（ask_ai）

AI は `app.rb` の `ask_ai(messages)` だけを使う。

- `ask_ai` の中身は書き換えない・作り直さない。接続先・キー・モデルは、セットアップ（`member-scripts/lit-webs-ai.sh`）が設定した環境変数 `ANTHROPIC_BASE_URL`・`ANTHROPIC_AUTH_TOKEN`・`AI_GATEWAY_MODEL` から読む。`.env` にキーやモデル名を書かない（鍵をプロジェクトに残さないため）。他の AI API を直接呼ばない。
- `messages` は Converse 形式。`content` は文字列ではなく `[{ text: '...' }]` の配列にする。キャラ設定や指示文は、先頭に `role: 'user'` のメッセージとして足す。
- web 検索は `ask_ai` に組み込み済みで、AI が必要と判断したら自動で検索する。呼び出し側に追加のコードは要らない。
- 失敗したときは例外ではなく「エラーが発生しました（ステータス）」という文字列が返る。
- 返答は markdown で返ってくる。プレーンテキストに直したり `gsub("\n", "<br>")` したりせず、`data-markdown` を付けた要素に入れる。`layout.erb` の marked.js が読み込み時に HTML に変換し、`prose` で整える。

```ruby
# ============================================
# 入力した内容を AI に相談して、結果を表示するルート
# ============================================
post '/advice' do
  # AI への指示文と、ユーザーの入力をまとめる
  messages = [
    { role: 'user', content: [{ text: 'あなたは部活の先輩です。やさしく短く答えてください。' }] },
    { role: 'user', content: [{ text: params[:question] }] }
  ]
  # AI の返答（markdown）をそのまま受け取る
  @result = ask_ai(messages)
  erb :advice
end
```

```erb
<div data-markdown><%= @result %></div>
```

- JSON を返させる用途（クイズ生成など）は、表示ではなくデータとして使う。AI が ```` ```json ```` のコードフェンスで囲って返すことがあるので、取り除いてから `JSON.parse` する（`data-markdown` は使わない）。

```ruby
# コードフェンス（```json と ```）を取り除いてから JSON として読む
text = ask_ai(messages).to_s.gsub(/```(json)?/, '').strip
@quiz = JSON.parse(text)
```

- AI の予想や生成物は、画面に「AI の予想」「AI が作ったもの」と分かる表示を付ける。正確さが必要な事実（実在店の営業時間など）を AI に作らせない。

## seed（db/seeds.rb）

画面にデータが並んだ状態で触ってもらうため、DB を使うサービスでは seed を必ず入れる。

| サービスの種類 | 件数の目安 |
|---|---|
| 投稿・日記・メモなど（作成・一覧が中心） | 10〜20 件 |
| 情報サイト・検索・図鑑・ランキング | 50〜100 件 |
| カテゴリ・タグ・エリアなどのマスタ | マスタは全件、コンテンツは 50 件以上 |

- テーマに合った、日本語のリアルなデータにする。「テスト1」「サンプル」のような無味なデータは入れない。完成モックがあれば、そのサンプルの雰囲気と内容を土台にする。
- 実在の人・チーム・作品・イベント・店が主役のサービスでは、名前・日付・対戦相手・イベント名などの識別情報は実在のものを入れる。架空にするとサービスとして嘘になるため。架空にしてよいのは紹介文やコメントなどの飾りのフィールドと、対象そのものが創作のとき。spec / plan に実在か架空かの判断が書いてあればそれに従う。
- 静的なカタログ（紹介・図鑑・まとめ）は、テーマに合った架空データを量産してよい。
- 作ってはいけないデータ: 今の現実の状態（混雑、在庫、待ち時間、現在地、リアルタイムの価格）と、正確さが必要な実データ（実在店の本当の営業時間、時刻表）。固定値で入れると更新されない「動くフリ」や嘘になるため。spec がこれを求めているように読めたら、作らずに報告の備考に書く。
- 画像パスが要るときは、存在するファイルか空（`nil`）にする。存在しないパスを入れると画像が壊れて表示されるため。

書き方（何度実行しても同じ状態になるよう、最初に消してから入れる）:

```ruby
# ============================================
# ダミーデータの投入（rake db:seed で実行される）
# ============================================

# 既存のデータを消してから入れ直す（子テーブルから先に消す）
Comment.destroy_all
Post.destroy_all

posts_data = [
  { title: '甲子園カレー', stadium: '阪神甲子園球場', price: 800, category: 'カレー' },
  { title: 'ドームドッグ', stadium: '東京ドーム', price: 600, category: 'ホットドッグ' },
  # ... 目安の件数まで続ける
]

posts_data.each { |data| Post.create!(data) }
puts "#{Post.count} 件のデータを投入しました"
```

## 画像のローカル保存

画像のアップロードは外部サービスを使わず、`public/uploads/` に保存する（フォルダと `.gitignore` の設定は用意済み）。フォームには `enctype="multipart/form-data"` を付ける。

```ruby
# ============================================
# 投稿を保存するルート（画像つき）
# ============================================
post '/posts' do
  image_path = nil
  # 画像が選ばれていたら public/uploads/ に保存する
  if params[:image] && params[:image][:tempfile]
    # 同じ名前で上書きしないよう、先頭に時刻を付ける
    filename = "#{Time.now.to_i}_#{params[:image][:filename]}"
    File.open("public/uploads/#{filename}", 'wb') do |f|
      f.write(params[:image][:tempfile].read)
    end
    # データベースには「/uploads/ファイル名」の形で保存する
    image_path = "/uploads/#{filename}"
  end
  Post.create(image_path: image_path, body: params[:body])
  redirect '/'
end
```

表示は `<img src="<%= post.image_path %>">`。

## スモークテスト

ユニットテスト・結合テストは書かない。書くのは、サービスが壊れていないことを確かめるスモークテスト `test/smoke_test.rb` だけ（`rack-test` は Gemfile に入っている）。メンバーには見せないので、テストの存在を画面や書類に出さない。

確かめること:

- `app.rb` の GET ルートを一通り（主要なものだけで済ませない）。`:id` 付きは seed にある実在の id を使う。`destroy_all` で入れ直すと id は 1 に戻らないので、`Post.first.id` のように取る。
- POST のフォーム送信を一通り。妥当な値を入れて送り、リダイレクトを追って 200 になり、結果が画面に出る（作ったものが表示される、削除で消える）ところまで。メンバーが最初にエラーに当たりやすいのがフォーム送信のため。画像アップロードなど値を用意しにくいものは、フォームの表示確認まででよい。
- AI を使うサービスなら、実際に `ask_ai` を1回呼んで応答を確かめる。

実行: `~/.rbenv/shims/bundle exec ruby test/smoke_test.rb`。見た目だけの修正のあとは `SMOKE_SKIP_AI=1` を付けて AI の通信を省いてよい。

雛形（ルートと値はアプリに合わせて書き換える）:

```ruby
# test/smoke_test.rb
# サーバーが起動し、全ての画面とフォーム送信が動くかを確かめる
require_relative '../app'
require 'rack/test'

class SmokeTest
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  def run_all
    test_get_routes
    test_post_flows
    test_ai_connection
    puts 'All smoke tests passed!'
  end

  # 表示するだけのルートを全部開く
  def test_get_routes
    check_get('/')
    # check_get("/posts/#{Post.first.id}")
  end

  # フォーム送信を、リダイレクト先の表示まで通しで確かめる
  def test_post_flows
    # post '/posts', title: 'スモーク確認の投稿', body: '本文'
    # follow_redirect! if last_response.redirect?
    # raise "POST /posts failed: #{last_response.status}" unless last_response.ok?
    # raise 'POST /posts: 作成した投稿が表示されない' unless last_response.body.include?('スモーク確認の投稿')
  end

  # AI を使うサービスだけ、実際に応答が返るか確かめる
  def test_ai_connection
    return if ENV['SMOKE_SKIP_AI'] == '1'
    return unless defined?(ask_ai)
    # セットアップ前（キーが無い）なら通信できないので飛ばす
    return if ENV['ANTHROPIC_AUTH_TOKEN'].to_s.empty?
    res = ask_ai([{ role: 'user', content: [{ text: 'テスト。「ok」とだけ返して。' }] }])
    raise "AI connection failed: #{res}" if res.to_s.strip.empty? || res.include?('エラーが発生しました')
  end

  def check_get(path)
    get path
    follow_redirect! if last_response.redirect?
    raise "GET #{path} failed: #{last_response.status}" unless last_response.ok?
  end
end

SmokeTest.new.run_all if __FILE__ == $0
```

`RACK_ENV` は `test` にしない。`config/database.yml` に test 環境が無く、seed も開発用 DB に入っているため。テストで作ったデータは、次の `rake db:seed` で消える。

---

## 必要なときだけ読む節

### CSS ライブラリを差し替える（plan.md で指定されたとき）

デザイン仕様で Tailwind＋DaisyUI 以外のライブラリ（レトロゲーム風の NES.css、Windows 風の 98.css など）が指定されていたら、`views/layout.erb` を次のように直す。

1. Tailwind と DaisyUI の `<script>` / `<link>` を、消さずに ERB コメント（`<%# %>`）か HTML コメントで囲んで無効にする（戻せるようにするため）。
2. 新しいライブラリの CDN（jsdelivr、unpkg など無料のもの）を `<head>` に足す。バージョンを固定した URL にする。
3. Phosphor Icons・Google Fonts・marked.js と、`data-markdown` を整形する `<script>` は残す。Tailwind を外すと `prose` が効かなくなるので、AI の返答を表示するなら `style.css` で見出し・リストの最低限の見た目を足す。

### Cloudinary（メンターと一緒のときだけ）

画像の保存先は基本は `public/uploads/`。Cloudinary は、メンターが一緒に設定すると決めたときだけ使う。tasks に明記されていなければ使わない。

- キーはメンターが `.env` に入れる（`CLOUD_NAME`・`CLOUDINARY_API_KEY`・`CLOUDINARY_API_SECRET`）。`.env` は `.gitignore` 済み。キーの値をコードやチャットに書かない。
- Gemfile に cloudinary gem は無い。gem を足すかどうかはメンターの判断なので、dev-agent は追加せず、必要な手作業として報告の備考に書く。
- `.env` を変えたらサーバーの再起動が要る。
