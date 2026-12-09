# 🤖 AI セットアップ

AI（クロード）を使えるようにする手順だよ！チームの Cloud9 で、最初に1回だけやってね。

## やること（最初の1回だけ）

### 1. ターミナルを開く

### 2. 下のコマンドをコピペして Enter

```bash
source member-scripts/lit-webs-ai.sh
```

メンターにもらったアクセスキーを貼り付けてね！
接続先 URL とモデル名の入力は不要だよ。モデルはスクリプトに書いてある次の値を使うよ。

- Claude Code：`global.anthropic.claude-sonnet-5-5[1m]`（Sonnet 5.5）
- Claude Code の裏方：`global.anthropic.claude-haiku-5-5`（Haiku 5.5）
- アプリの AI（`ask_ai`）：`global.anthropic.claude-haiku-5-5`（`AI_GATEWAY_MODEL`）

## 2回目以降は何もしなくてOK ✨

最初のログインが成功すると、`~/.bashrc`（zsh の人は `~/.zshrc`）に「自動で読み込む設定」が
1 行だけ登録されるよ。だから次からは **ターミナルを開くだけ** で AI に繋がる状態になる。
毎回 `source` し直す必要はないよ。

- 仕組み: シェルが起動するたびに `WEBS_AI_REFRESH=1 source <このスクリプト>` を無人で実行し、
  保存済みのアクセスキー（`~/.lit-webs-ai/credentials`）を読み込む。接続先 URL とモデルは毎回スクリプトの値を使う。
- アクセスキーは失効しない限り期限切れにならないので、再ログインは基本不要。
- キーを入れ直したい / ログアウトしたいときは `webs-logout` を実行してね。

## 起動できているか確認したいとき

`claude` の起動画面のモデル名が **Sonnet 5.5**（フル ID `global.anthropic.claude-sonnet-5-5[1m]`）に
なっていれば OK。別のモデル名や `Not logged in` と出る場合は読み込みができていないので、
もう一度 `source member-scripts/lit-webs-ai.sh` を実行してね。

## メンター向け：アプリの AI だけモデルを変えたいとき

アプリ（`app.rb` の `ask_ai`）は `AI_GATEWAY_MODEL` を読む。既定は Haiku 5.5。
変えたいときは `WEBS_AI_APP_MODEL` を付けて source する（Claude Code 側のモデルは変わらない）。

```bash
WEBS_AI_APP_MODEL=global.anthropic.claude-sonnet-5-5 source member-scripts/lit-webs-ai.sh
```

ターミナルを開き直しても残したいときは、`~/.bashrc` の自動読み込みの行より前に
`export WEBS_AI_APP_MODEL=...` を書く。
