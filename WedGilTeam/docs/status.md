# 今の状態

<!-- 新しいセッションは最初にこのファイルだけを読む。区切りごとに上書きし、40行までに保つ。 -->

- 段階：制作中（メッセージ配置は実装済み。DB更新・公開反映・実機確認待ち）
  <!-- モック作成前 → モック確認中 → 制作中 → 実装完了 -->
- 直近の作業：[メッセージ配置エディタとWeb表示（#3）](log/20261213-2307-message-layout-editor.md) — Canva風の直接操作、手書き文字、4形状の付箋、NFC先Web、音声再生UIを追加
- 次にやること（次の授業で最初にすること）：
  - Supabase SQL Editorで`docs/references/20261213-card-layout-migration.sql`を一度実行する
  - 正式Webの`26aut-school-team-project/`をRenderへ再デプロイする
  - Xcodeの右上の▶︎（⌘R）で、移動・拡大縮小・回転・手書き文字・4形状の付箋保存を試す
  - 文字と音声を1件ずつ送り、WebプレビューとNFC先で確認する
- 確認待ち：
  - Web実装は`26aut-school-team-project/`に反映済み。公開Renderは再デプロイ待ち
  - このMacはXcode本体を参照しておらず、今回はSwift構文確認まで
  - 別の端末で参加したグループが見えない件（ログインはメンターと相談）

## ドキュメント
- [企画と仕様](plan.md)
- [モックの設計](mock.md)（見本として残すモックの説明）
- [実装の設計](implementation.md)
- [作業ログ](log/)（新しいものだけ読む）
- [資料](references/)（Supabase の表の定義）
