require 'bundler/setup'
Bundler.require

# .env ファイルから DATABASE_URL（Supabase の接続文字列）を読む。
# データベースに接続する「前」に読むこと（app.rb の Dotenv.load より先に接続が走るため）。
require 'dotenv'
Dotenv.load

# データベースへの接続。DATABASE_URL があればそれを使い、なければ config/database.yml を使う。
# （引数なしだと database.yml が優先されるため、URL は明示的に渡す）
if ENV['DATABASE_URL']
  ActiveRecord::Base.establish_connection(ENV['DATABASE_URL'])
else
  ActiveRecord::Base.establish_connection
end

Time.zone = 'Tokyo'
ActiveRecord.default_timezone = :local

# ============================================
# グループ（コードで参加する単位。iPhone アプリで作られる）
# ============================================
class Group < ActiveRecord::Base
  has_many :messages, dependent: :destroy
  has_one :card, dependent: :destroy
end

# ============================================
# メッセージ（グループの中で、1人1つ）
# kind が 'voice' のときは audio_url に音声の場所が入る
# ============================================
class Message < ActiveRecord::Base
  belongs_to :group
end

# ============================================
# 寄せ書き（id が NFC タグの URL に入る。layout はiPhoneで決めた配置）
# ============================================
class Card < ActiveRecord::Base
  belongs_to :group
end
