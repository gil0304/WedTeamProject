# 寄せ書きを表示する（Web）

## 目的
iPhone アプリで作った寄せ書きを、NFC カードや QR コードから開いて読めるようにする。

## 画面
- S01 寄せ書き: `GET /cards/:id`。iPhoneアプリで決めた位置・幅・高さ・傾き・色でメッセージを配置する
- 手紙：文字メッセージは背景なしの手書き風フォント。音声は再生カードで表示する
- 色紙：各メッセージを四角・ハート・星・丸から選んだ付箋の背景付きで表示する
- 寄せ書きが無いとき: 404 のお知らせ画面
- トップ `GET /`: 案内の文とアプリへの案内のみ

## データ（Supabase の PostgreSQL）
- groups / messages / cards の3表。cards.layoutにメッセージごとの配置をJSONで保存する
- 定義は `db/supabase_schema.sql`。既存環境は`db/card_layout_migration.sql`を一度実行する
- Web は読むだけ。書き込みは iPhone アプリが行う
- cards.id が NFC タグと QR の URL に入る（書き直しても変えない）

## 決めたこと
- DB は Supabase。接続は環境変数 `DATABASE_URL`（キーはファイルに書かない）
- ログインはなし（名前を入れるだけの体験。ログインはメンターと相談）
- 音声メッセージは MUST。音声は Supabase Storage の `voices` バケットに置き、messages.audio_url に入る。Webでは配置した再生カードとして表示する
- アプリへの案内 URL は `app.rb` の `APP_URL`（今はデモの値。本番の URL が決まったら書き換える）

## 範囲外（WANT・後で）
- Web から寄せ書きを作る・編集する画面
- 寄せ書きの一覧ページ
