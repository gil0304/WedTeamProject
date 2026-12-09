# WedGil プロジェクト（全体）

水曜チームの制作リポジトリ。2つのプロジェクトが入っている。

| 名前 | 場所 | 中身 | 詳細ルール |
| --- | --- | --- | --- |
| アプリ | `WedGilTeam/` | iPhone アプリ（SwiftUI / Xcode） | `WedGilTeam/CLAUDE.md`、`WedGilTeam/docs/` |
| Web | `26aut-school-team-project/` | Sinatra の Web サービス（Ruby） | `26aut-school-team-project/.claude/CLAUDE.md` |

## 作業の進め方
- ルートで起動すると、アプリとWebの両方を同時に編集できる。頼まれた内容がどちらか（または両方か）を判断して作業する。迷ったら聞く。
- 頼まれていない側のファイルは触らない。
- **パスはルートからの相対で扱う**。各プロジェクトのルールやスキルが書いている `docs/...` `app.rb` `views/...` などは、アプリなら `WedGilTeam/` 配下、Webなら `26aut-school-team-project/` 配下のこと。Bash は `cd` してから実行する（`xcodebuild` は `WedGilTeam/`、`bundle exec ruby app.rb` は `26aut-school-team-project/`）。
- アプリの話し方・docs の記録ルールは `WedGilTeam/CLAUDE.md`、Webのルールは `26aut-school-team-project/.claude/` のものに従う。作業中のプロジェクトのルールを優先する。

## 読み込んでいるもの
- スキル（`.claude/skills/` は各プロジェクトへのシンボリックリンク。本体は元のフォルダ。編集は元のフォルダ側で）
  - アプリ: `/iphone-mockup` `/iphone-implementation`
  - Web: `/speckit-start` `/speckit-specify` `/speckit-plan` `/speckit-tasks` `/speckit-build` `/speckit-feedback` `/web-design`
- エージェント（`.claude/agents/`）: Web の `dev-agent` `dev-reference` `doc-agent`
- 各プロジェクトの指示（下の @ で取り込み）

@../WedGilTeam/CLAUDE.md

@../26aut-school-team-project/.claude/CLAUDE.md

## 起動方法（AI Gateway 経由）
ルートで `bash start-claude.sh` を実行すると、アプリ／Web を選んで起動できる。個別に起動する場合：

- アプリ：`cd WedGilTeam && bash aigw-start.sh`（キーを入力 → Claude が起動。終了するとキーは消える）
- Web：`cd 26aut-school-team-project && source member-scripts/lit-webs-ai.sh` のあと `claude`
  （2回目以降は `WEBS_AI_REFRESH=1 source member-scripts/lit-webs-ai.sh`）

アクセスキーはメンター配布のもの。コミットしない・チャットに貼らない。
