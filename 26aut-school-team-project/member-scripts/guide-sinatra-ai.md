# Sinatra アプリから AI Gateway を使う

Sinatra（Ruby）のアプリから AI Gateway 経由で Claude を呼ぶ方法。

## 1. 接続情報は自動でセット済み（`.env` は基本いらない）

AI につなぐための **URL とアクセスキーは、セットアップスクリプト（`source .../lit-webs-ai.sh`）が
このパソコンの全ターミナルに自動でセット済み**。だからサービス側で URL やキーを書く必要はないよ。

- 別のターミナルを開いても、**同じ環境（同じパソコン）なら接続情報は自動で読み込まれる**
  （`ANTHROPIC_BASE_URL` / `ANTHROPIC_AUTH_TOKEN` という名前で入ってる）。
- **サービス用のモデル名（Haiku）も、セットアップで入れた値が `AI_GATEWAY_MODEL` として自動でセット済み**
  なので、ふつうは何も書かなくて OK。
- もしまだセットアップしてなかったら、先に `source <配布パス>/lit-webs-ai.sh` を 1 回やってね。

> 💡 アプリのモデルを変えたいときは、メンターがセットアップ時に `WEBS_AI_APP_MODEL` を指定する
> （`member-scripts/README.md` の「メンター向け」）。`.env` に `AI_GATEWAY_MODEL` を書いても、
> セットアップが設定した値のほうが優先されるので変わらないよ（dotenv は既にある環境変数を上書きしない）。

## 2. 必要な gem を入れる（多くの場合は自動で済んでる）

このプロジェクトの `Gemfile` に次があれば OK:

```ruby
gem 'dotenv'   # .env でモデルを変えたい人向け（無くても動くけど、入れておくと安心）
gem 'faraday'
```

> ✨ セットアップスクリプト（`source .../lit-webs-ai.sh`）を実行済みなら、**`bundle install` は自動で
> 走ってる**（プロジェクト直下に `Gemfile` がある場合）。だから普通はこの手順を自分でやる必要はないよ。

自動インストールに失敗した／`Gemfile` を後から書き換えたときだけ、手動で:

```bash
bundle install
```

## 3. AI を呼ぶコード（`app.rb` に最初から入っている）

`app.rb` には `ask_ai(messages)` が最初から用意されているので、自分で書かなくていいよ。
中身はこんな形（抜粋）:

```ruby
def ask_ai(messages)
  # 接続先・アクセスキー・モデルは、セットアップが用意した環境変数を使う（.env に鍵を書かない）
  url = ENV['ANTHROPIC_BASE_URL']
  key = ENV['ANTHROPIC_AUTH_TOKEN']
  model = ENV['AI_GATEWAY_MODEL']   # 既定は Haiku 5.5

  conn = Faraday.new(url: url) do |f|
    f.request :json
    f.response :json
    f.adapter Faraday.default_adapter
  end

  response = conn.post('v1/chat/completions') do |req|
    req.headers['Authorization'] = "Bearer #{key}"
    req.options.timeout = 60        # web 検索が入ると時間がかかるので長め
    req.body = {
      model: model,
      messages: messages,
      inferenceConfig: { maxTokens: 1024 },
      toolConfig: { ... }           # web_search ツール（検索はゲートウェイが実行）
    }
  end

  if response.status == 200
    response.body.dig('output', 'message', 'content', 0, 'text')
  else
    "エラーが発生しました（#{response.status}）"
  end
end
```

`messages` は Converse API 形式の配列で渡す。返ってくるのは回答のテキストだけ。

## 4. Sinatra のルートから使う

```ruby
post '/ask' do
  messages = [
    { role: 'user', content: [{ text: params[:question] }] }
  ]
  @answer = ask_ai(messages)
  erb :answer
end
```

AI にキャラクターや答え方を指示したいときは、質問の前に指示文をつなげて1つの `text` にするとかんたん。

## API のポイント

| 項目 | 値 |
|---|---|
| エンドポイント | `POST /v1/chat/completions` |
| 認証 | `Authorization: Bearer sk-aipf-...` |
| モデル | `AI_GATEWAY_MODEL`（既定 `global.anthropic.claude-haiku-5-5`） |
| 形式 | Amazon Bedrock Converse API 形式 |
| web 検索 | `toolConfig` の `web_search`（ゲートウェイが実行） |

## レスポンス例

```json
{
  "output": {
    "message": {
      "role": "assistant",
      "content": [{ "text": "こんにちは！何かお手伝いできることはありますか？" }]
    }
  },
  "stopReason": "end_turn",
  "usage": {
    "inputTokens": 8,
    "outputTokens": 15,
    "totalTokens": 23
  }
}
```

## 困ったとき

- **「AI の接続情報が見つからない」と出る** → セットアップしたのと同じパソコンで動かしてるか確認。まだなら `source <配布パス>/lit-webs-ai.sh` を 1 回実行してね
- **401 エラー** → アクセスキーが間違っている or 失効している（もう一度 `source ...` でログインし直す）
- **403 エラー** → そのモデルが許可されていない（メンターに確認）
- **接続できない** → セットアップ済みのターミナルか確認（`echo $ANTHROPIC_BASE_URL` で空じゃないか見てみる）
