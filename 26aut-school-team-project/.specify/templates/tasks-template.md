# タスク: [サービス名]

- 書類: `specs/[NNN-name]/spec.md`、`plan.md`
- 移植元のモック: `mock/[vN]/index.html`

書き方: `- [ ] T001 [P] 説明（ファイルパス）（T000 に依存）`。[P] は、ほかと違うファイルを触り、終わっていないタスクに依存しないときだけ付ける。依存がなければ「に依存」は書かない。

## 土台

- [ ] T001 [テーブル] を作る（db/schema.rb、models.rb）
- [ ] T002 [P] data-theme を [テーマ] に変え、フォントを読み込む（views/layout.erb）
- [ ] T003 [内容と件数] の seed を入れる（db/seeds.rb）（T001 に依存）

## S01 [画面名]

- [ ] T004 [P] mock/[vN]/index.html の section#S01 を移植し、mock-only を除き、サンプルを ERB の表示に置き換える（views/index.erb）
- [ ] T005 GET / で [データ] を読み込んで渡す（app.rb）（T001, T004 に依存）

## S02 [画面名]

...
