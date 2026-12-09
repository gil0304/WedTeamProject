require 'bundler/setup'
Bundler.require

require 'sinatra/reloader' if development?

require './models.rb'

# .env ファイルに書いた設定（AI Gateway のキーなど）を読み込む
Dotenv.load

# Cloud9 のプレビューで見られるように 0.0.0.0 で起動する
# ポートは、Render など公開サーバーが指定する PORT を使う（無ければ 8080）
set :bind, '0.0.0.0'
set :port, ENV.fetch('PORT', 8080).to_i

# ============================================
# 寄せ書きの下に出す「アプリはこちら」の URL
# 【デモ用】まだ本当の URL がない。本番の URL が決まったら、この1行だけ書き換える
# ============================================
APP_URL = 'https://example.com/yosegaki-app-demo'

# ============================================
# 画面に出す文字を HTML 用に安全にする関数
# 寄せ書きの名前や本文は使う人が入力するので、そのまま出すと危ないため
# ============================================
helpers do
  def h(text)
    Rack::Utils.escape_html(text.to_s)
  end
end

# ============================================
# AI Gateway に質問を送って回答をもらう関数（最初から用意されている道具）
# AI に問い合わせるサービスを作るときに使う。
# messages に質問を渡すと、AI の回答テキストを返してくれる。
# 接続先・アクセスキー・モデルは、セットアップ時に用意された環境変数を自動で使うので、
# .env に鍵を書く必要はない（鍵をプロジェクトに残さない＝流出防止）。
# ============================================
def ask_ai(messages)
  # 接続先・アクセスキー・モデルは、セットアップが用意した環境変数を使う（.env に鍵を書かない）
  url = ENV['ANTHROPIC_BASE_URL']
  key = ENV['ANTHROPIC_AUTH_TOKEN']
  # サービス用のモデル（セットアップが設定する。軽くて速い Haiku。Claude Code 本体の Sonnet とは別）
  model = ENV['AI_GATEWAY_MODEL']

  # AI Gateway への通信を準備する（JSON でやり取りする）
  conn = Faraday.new(url: url) do |f|
    f.request :json
    f.response :json
    f.adapter Faraday.default_adapter
  end

  # AI Gateway にメッセージを送信する
  response = conn.post('v1/chat/completions') do |req|
    req.headers['Authorization'] = "Bearer #{key}"
    # ネット検索が入ると時間がかかることがあるので、タイムアウトを長めにする
    req.options.timeout = 60
    req.body = {
      model: model,
      messages: messages,
      inferenceConfig: { maxTokens: 1024 },
      # AI が必要と判断したら、ネットで最新情報を検索する（検索はゲートウェイが実行）
      toolConfig: {
        tools: [
          {
            toolSpec: {
              name: 'web_search',
              description: 'Search the web for current, up-to-date information.',
              inputSchema: {
                json: {
                  type: 'object',
                  properties: { query: { type: 'string' } },
                  required: ['query']
                }
              }
            }
          }
        ],
        toolChoice: { auto: {} }
      }
    }
  end

  # 通信が成功したら AI の回答テキストだけを取り出して返す
  if response.status == 200
    data = response.body
    data.dig('output', 'message', 'content', 0, 'text')
  else
    "エラーが発生しました（#{response.status}）"
  end
end

# ============================================
# トップページを表示するルート
# 寄せ書きは、もらったリンクか QR コードから開く作りなので、ここは案内だけ
# ============================================
get '/' do
  erb :index
end

# ============================================
# 寄せ書きを1つ表示するルート（NFC タグや QR コードから開かれる）
# 例：/cards/00000000-0000-4000-8000-000000000001
# ?view=letters で封筒の表示、&letter=番号 で封筒を1通ひらく
# ============================================
get '/cards/:id' do
  # ID で寄せ書きを探す（見つからなければ nil。ID の形がおかしいときも nil になる）
  @card = Card.find_by(id: params[:id])
  # 寄せ書きが無いときは、やさしいお知らせの画面を出して止める
  halt 404, erb(:not_found) unless @card

  # 表示の切り替え：ふきだし（bubbles）か封筒（letters）。指定がなければふきだし
  @view = params[:view] == 'letters' ? 'letters' : 'bubbles'

  # この寄せ書きのメッセージを、書かれた順に取り出す
  @messages = @card.group.messages.order(:created_at).to_a

  # 封筒で開く手紙の番号（1〜件数の範囲のときだけ開く。それ以外は閉じたまま）
  @letter_no = params[:letter].to_i
  @letter_no = nil unless @letter_no.between?(1, @messages.size)

  # card.erb という画面を表示する
  erb :card
end
