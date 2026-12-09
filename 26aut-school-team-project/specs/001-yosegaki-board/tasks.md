# やることリスト：寄せ書きを表示する（Web）

- [X] T001 Supabase 用の表の定義を `db/supabase_schema.sql` に置く
- [X] T002 ActiveRecord の表・モデル（Group / Message / Card）を `db/schema.rb` と `models.rb` に書く
- [X] T003 寄せ書きのデモデータを `db/seeds.rb` と `db/supabase_demo_seed.sql` に入れる
- [X] T004 `GET /cards/:id`（ふきだし表示 S01）を `views/card.erb` で作る
- [X] T005 封筒の表示（S02）と、封筒をひらいた手紙（S03・前後移動）を作る
- [X] T006 寄せ書きが無いときの 404 画面を作る
- [X] T007 下に「アプリはこちら」（デモ URL・QR の枠）を出す（`views/_app_guide.erb`）
- [X] T008 モックの見た目を `public/css/style.css` と `views/layout.erb` に移す
- [X] T009 入力された文字をエスケープして出す（HTML が混ざらないように）
- [X] T010 ローカルのテスト DB で起動と各ページを確かめる（Supabase への接続は未確認）
