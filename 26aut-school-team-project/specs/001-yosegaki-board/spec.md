# 寄せ書きを表示する（Web）

## 目的
iPhone アプリで作った寄せ書きを、NFC カードや QR コードから開いて読めるようにする。

## 画面
- S01 寄せ書き（ふきだし表示）: `GET /cards/:id`（既定）。書いた人ごとに色と形が変わる紙に、メッセージを並べる
- S02 寄せ書き（封筒表示）: `GET /cards/:id?view=letters`。封筒を並べる
- S03 封筒をひらいたところ: `GET /cards/:id?view=letters&letter=番号`。手紙を大きく出し、前の手紙・次の手紙・とじるで移動する
- 寄せ書きが無いとき: 404 のお知らせ画面
- トップ `GET /`: 案内の文とアプリへの案内のみ

## データ（Supabase の PostgreSQL）
- groups / messages / cards の3表。定義は `db/supabase_schema.sql`（Supabase で一度だけ実行）
- Web は読むだけ。書き込みは iPhone アプリが行う
- cards.id が NFC タグと QR の URL に入る（書き直しても変えない）

## 決めたこと
- DB は Supabase。接続は環境変数 `DATABASE_URL`（キーはファイルに書かない）
- ログインはなし（名前を入れるだけの体験。ログインはメンターと相談）
- 音声メッセージは MUST。音声は Supabase Storage の `voices` バケットに置き、messages.audio_url に入る。Web は再生だけ
- アプリへの案内 URL は `app.rb` の `APP_URL`（今はデモの値。本番の URL が決まったら書き換える）

## 範囲外（WANT・後で）
- Web から寄せ書きを作る・編集する画面
- 寄せ書きの一覧ページ
- 寄せ書きの見た目の「色紙」「手紙」の切り替え（cards.shape / color は保存するが、見た目にはまだ使わない）
