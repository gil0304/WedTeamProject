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

# iPhoneアプリと共通で使う、寄せ書きの色名。
# DB内の値をこの一覧に通してからCSSへ渡し、想定外の文字列をstyle属性に入れない。
MESSAGE_TEXT_COLORS = {
  'ink' => '#3b3340',
  'pink' => '#e0607e',
  'blue' => '#5b9bd5',
  'green' => '#4fae8f',
  'orange' => '#e27a3f'
}.freeze

STICKY_NOTE_COLORS = {
  'yellow' => '#fff08c',
  'pink' => '#ffc7d6',
  'blue' => '#c2e6ff',
  'green' => '#c2efd1',
  'white' => '#ffffff'
}.freeze

STICKY_NOTE_SHAPES = %w[square heart star circle].freeze

CARD_COLORS = {
  'pink' => ['#e0607e', '#fbe4ea'],
  'yellow' => ['#d49a2a', '#fff5d8'],
  'blue' => ['#5b9bd5', '#e8f3fc'],
  'green' => ['#4fae8f', '#e7f6f0']
}.freeze

# ============================================
# 画面に出す文字を HTML 用に安全にする関数
# 寄せ書きの名前や本文は使う人が入力するので、そのまま出すと危ないため
# ============================================
helpers do
  def h(text)
    Rack::Utils.escape_html(text.to_s)
  end

  def clamped_number(value, default:, minimum:, maximum:)
    number = Float(value)
    [[number, minimum].max, maximum].min
  rescue ArgumentError, TypeError
    default
  end

  # まだ配置が保存されていない古いカードにも、自動で初期位置を付ける。
  def default_message_layout(message_id, index, count)
    columns = count == 1 ? 1 : 2
    rows = [(count.to_f / columns).ceil, 1].max
    column = index % columns
    row = index / columns

    {
      'message_id' => message_id.to_s,
      'x' => columns == 1 ? 0.5 : (column.zero? ? 0.28 : 0.72),
      'y' => (row + 1).to_f / (rows + 1),
      'width' => columns == 1 ? 0.68 : 0.40,
      'height' => 0.18,
      'rotation' => index.even? ? -2 : 2,
      'text_color' => 'ink',
      'sticky_color' => %w[yellow pink blue green white][index % 5],
      'sticky_shape' => 'square'
    }
  end

  # DBから来たlayoutを、表示に使える範囲と色だけに正規化する。
  def normalized_message_layout(raw_layout)
    raw = raw_layout.is_a?(Hash) ? raw_layout : {}
    text_color = raw['text_color'] || raw[:text_color]
    sticky_color = raw['sticky_color'] || raw[:sticky_color]
    sticky_shape = (raw['sticky_shape'] || raw[:sticky_shape]).to_s
    x = clamped_number(raw['x'] || raw[:x], default: 0.5, minimum: 0.08, maximum: 0.92)
    y = clamped_number(raw['y'] || raw[:y], default: 0.5, minimum: 0.08, maximum: 0.92)
    width = clamped_number(raw['width'] || raw[:width], default: 0.4, minimum: 0.25, maximum: 0.82)
    height = clamped_number(raw['height'] || raw[:height], default: 0.18, minimum: 0.10, maximum: 0.80)
    font_size = 0.78 + ((width - 0.25) / (0.82 - 0.25)) * 0.72

    {
      x_percent: (x * 100).round(3),
      y_percent: (12 + y * 84).round(3),
      width_percent: (width * 100).round(3),
      height_percent: (height * 100).round(3),
      font_size_rem: font_size.round(3),
      dense_font_size_rem: [[font_size * 0.82, 0.68].max, 1.2].min.round(3),
      author_font_size_rem: [[font_size * 0.68, 0.62].max, 1.0].min.round(3),
      rotation: clamped_number(raw['rotation'] || raw[:rotation], default: 0, minimum: -180, maximum: 180).round(3),
      ink: MESSAGE_TEXT_COLORS.fetch(text_color.to_s, MESSAGE_TEXT_COLORS['ink']),
      sticky: STICKY_NOTE_COLORS.fetch(sticky_color.to_s, STICKY_NOTE_COLORS['yellow']),
      sticky_shape: STICKY_NOTE_SHAPES.include?(sticky_shape) ? sticky_shape : 'square'
    }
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
# ============================================
get '/cards/:id' do
  # ID で寄せ書きを探す（見つからなければ nil。ID の形がおかしいときも nil になる）
  @card = Card.find_by(id: params[:id])
  # 寄せ書きが無いときは、やさしいお知らせの画面を出して止める
  halt 404, erb(:not_found) unless @card

  # この寄せ書きのメッセージを、書かれた順に取り出す
  @messages = @card.group.messages.order(:created_at).to_a

  saved_layouts = if @card.respond_to?(:layout)
                    Array(@card.layout).each_with_object({}) do |layout, result|
                      next unless layout.is_a?(Hash)

                      message_id = layout['message_id'] || layout[:message_id]
                      result[message_id.to_s] = layout if message_id
                    end
                  else
                    {}
                  end

  @message_layouts = @messages.each_with_index.map do |message, index|
    raw_layout = saved_layouts[message.id.to_s] || default_message_layout(message.id, index, @messages.size)
    [message, normalized_message_layout(raw_layout)]
  end

  @card_shape = @card.shape == 'card' ? 'card' : 'letter'
  @canvas_rows = [(@messages.size.to_f / 2).ceil, 1].max
  @accent_color, @canvas_color = CARD_COLORS.fetch(@card.color.to_s, CARD_COLORS['pink'])

  # 保存した配置を反映する card_layout.erb を表示する。
  # 以前の card.erb は、見た目を比較できるように残してある。
  erb :card_layout
end
