#!/usr/bin/env bash
# ============================================================================
#  Life is Tech! WebS AI セットアップスクリプト
# ----------------------------------------------------------------------------
#  運営が用意したチーム用 Cloud9 で、Claude Code を AI 共通基盤ゲートウェイ経由で
#  使うための設定。チーム制作なので、入力するのはメンター配布のアクセスキーだけ。
#  （ローカル PC 向けの aigw-start.sh とは別物。こちらはキー保存・セッション継続が前提）
#  接続先は下記の環境別既定値、モデルは次の 3 つ（手入力不要・スクリプトの値を毎回使う）：
#    Claude Code       : global.anthropic.claude-sonnet-5-5[1m]
#    Claude Code の裏方: global.anthropic.claude-haiku-5-5
#    アプリの ask_ai   : global.anthropic.claude-haiku-5-5（AI_GATEWAY_MODEL）
#  アプリ用モデルだけ別にしたいときは、source 前に WEBS_AI_APP_MODEL を指定する。
#
#  ■ 初回（対話）:
#      source <repo>/member-scripts/lit-webs-ai.sh
#    キーは ~/.lit-webs-ai/credentials に保存。接続確認後にシェルへの自動ロード登録、
#    Claude の初回設定、設定ファイルの保護、gem の準備を行う。
#
#  ■ 2 回目以降（完全無人）:
#      WEBS_AI_REFRESH=1 source <repo>/member-scripts/lit-webs-ai.sh
#    保存済みキーと、スクリプトのモデル設定を無言で再 export する。
#    保存キーがない場合も静かに終了する。
# ============================================================================

# 注意：`set -u` は付けない。
# このスクリプトは `source` で読まれるので、`set -u` を残すと呼び出し元
# シェル（zsh の Powerlevel9k 等）が未定義変数で連続エラーを吐いてしまう。
# 代わりに参照箇所で `${VAR:-}` を使ってデフォルト値を補完する。

# ---------- 標準コマンドの検索先を補う ----------
# 呼び出し元の PATH から標準ディレクトリが抜けていても、dirname 等を使えるようにする。
# 既存の Ruby / Node 等の優先順位を保ち、不足しているディレクトリだけ末尾に追加する。
for _webs_system_dir in /usr/bin /bin /usr/sbin /sbin; do
  [ -d "$_webs_system_dir" ] || continue
  case ":${PATH:-}:" in
    *":${_webs_system_dir}:"*) ;;
    *) PATH="${PATH:+${PATH}:}${_webs_system_dir}" ;;
  esac
done
export PATH
unset _webs_system_dir

# ---------- カラー定義 ----------
ESC=$'\033'
RESET="${ESC}[0m"
BOLD="${ESC}[1m"
DIM="${ESC}[2m"
RED="${ESC}[31m"
GREEN="${ESC}[32m"
YELLOW="${ESC}[33m"
BLUE="${ESC}[34m"
MAGENTA="${ESC}[35m"
CYAN="${ESC}[36m"
WHITE="${ESC}[37m"
PINK="${ESC}[38;5;205m"
ORANGE="${ESC}[38;5;208m"
PURPLE="${ESC}[38;5;141m"

# ---------- バナー ----------
print_banner() {
  echo
  printf "%b" "${PINK}${BOLD}"
  cat <<'EOF'
  ╦  ╦╔═╗╔═╗  ╦╔═╗  ╔╦╗╔═╗╔═╗╦ ╦ ┃   ╦ ╦╔═╗╔╗ ╔═╗  ╔═╗╦
  ║  ║╠╣ ║╣   ║╚═╗   ║ ║╣ ║  ╠═╣ ┃   ║║║║╣ ╠╩╗╚═╗  ╠═╣║
  ╩═╝╩╚  ╚═╝  ╩╚═╝   ╩ ╚═╝╚═╝╩ ╩ •   ╚╩╝╚═╝╚═╝╚═╝  ╩ ╩╩
EOF
  printf "%b" "${RESET}"
  printf "%b\n" "${CYAN}${BOLD}            Web サービスプログラミングコース${RESET}"
  printf "%b\n" "${PURPLE}            ✦  AI セットアップ  ✦${RESET}"
  echo
}

step() {
  printf "%b\n" "${BLUE}▸${RESET} ${BOLD}$1${RESET}"
}

ok() {
  printf "%b\n" "  ${GREEN}✓${RESET} $1"
}

warn() {
  printf "%b\n" "  ${YELLOW}!${RESET} $1"
}

fail() {
  printf "%b\n" "  ${RED}✗${RESET} $1"
}

dim() {
  printf "%b\n" "  ${DIM}$1${RESET}"
}

# ---------- 接続確認（キーが本当にゲートウェイで通るか確かめる） ----------
# 現在の ANTHROPIC_BASE_URL / ANTHROPIC_AUTH_TOKEN を使って /v1/messages へ
# 軽量な POST を投げ、HTTP ステータスだけで判定する（モデルは呼ばれない＝課金ゼロ）。
#   - 401 / 403 → "auth"  : キーが失効/無効/未登録、または接続先 URL がそのキーの
#                            キーストアと一致していない（オーソライザーが Deny）。
#   - 000 / 空   → "neterr": ネットワーク不通など（キーの問題とは断定できない）。
#   - それ以外   → "ok"    : オーソライザーは通過（空ボディなら 400 が返る＝正常）。
#   - curl 不在  → "skip"  : 確認できないので成功扱い（ブロックしない）。
webs_validate_key() {
  command -v curl >/dev/null 2>&1 || { printf 'skip'; return 0; }
  local code
  code="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H "Authorization: Bearer ${ANTHROPIC_AUTH_TOKEN:-}" "${ANTHROPIC_BASE_URL}/v1/messages" 2>/dev/null)"
  case "$code" in
    401|403) printf 'auth' ;;
    000|"")  printf 'neterr' ;;
    *)       printf 'ok' ;;
  esac
}

# ---------- ログアウト（webs-logout コマンド本体） ----------
# 保存済みアクセスキーと、現在のシェルの AI 接続用環境変数をリセットする。
# source で読み込まれている前提なので、この関数も現在のシェルに残り、
# `webs-logout` でいつでも呼べる。
webs-logout() {
  echo
  printf "%b\n" "  ${PINK}${BOLD}👋 ログアウト${RESET}"
  echo

  # 保存済みアクセスキーを削除
  if [ -f "$WEBS_AI_CRED_FILE" ]; then
    rm -f "$WEBS_AI_CRED_FILE"
    printf "%b\n" "  ${GREEN}✓${RESET} 保存されてたログイン情報を消したよ"
  else
    printf "%b\n" "  ${DIM}・ ログイン情報は保存されてなかったよ${RESET}"
  fi

  # 現在のシェルの環境変数をクリア
  unset ANTHROPIC_BASE_URL
  unset ANTHROPIC_AUTH_TOKEN
  unset ANTHROPIC_MODEL
  unset ANTHROPIC_SMALL_FAST_MODEL
  unset AI_GATEWAY_MODEL
  unset CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS
  unset WEBS_AI_INITIALIZED
  unset WEBS_AI_ACCESS_KEY
  unset WEBS_AI_GATEWAY_URL
  ACCESS_KEY=""

  printf "%b\n" "  ${GREEN}✓${RESET} 今のシェルの AI 接続情報もリセットしたよ"

  echo
  printf "%b\n" "  ${WHITE}またね〜！次にシェルを開いたときに、もう一回ログインしてね 🌟${RESET}"
  echo
}

# ---------- 設定（環境ごとに上書き可） ----------
# 下記はメンター側で値を埋めて配布する想定
# ハードコード値（メンター側で配布前に書き換える）
WEBS_AI_DEFAULT_REGION="ap-northeast-1"
# 接続先は Regional API Gateway 直結（CloudFront は経由しない）。
# 理由: CloudFront はオリジン応答タイムアウトが最大 60 秒で、サブエージェント等の長い推論
# （非ストリームで ~45 秒以上）が最初のバイトを 30 秒以内に返せず 504（OriginCommError）に
# なっていた。API Gateway（Regional）は STREAM/最大 15 分・アイドル 5 分のため、直結なら
# 長時間の推論も通る。CloudFront を介さない分の WAF はステージへ関連付けた Regional WebACL
# （IpReputation / KnownBadInputs / CommonRuleSet + IP レート + Geo(JP)）が同等の入口保護を
# 提供し、認証は Lambda Authorizer（無効アクセスキーは 401/403）が担う。
#
# 本番はカスタムドメイン `aigateway-api.life-is-tech.com`（Regional API Gateway に BasePathMapping
# 空パスで紐付け済み）。`/v1/*` を直接叩けば `stage=prod` の `/v1/*` に到達する
# （`/prod` プレフィックスは BasePathMapping が吸収）。カスタムドメインを使うので API 再作成で
# ID が変わっても DNS 側で追従でき、配布物を配り直さなくて済む。
#
# 環境切替（メンター/開発者向け）:
#   WEBS_AI_ENV=dev source lit-webs-ai.sh   → dev 環境の直結 URL を既定値に
#   （省略時）source lit-webs-ai.sh          → prod カスタムドメイン（メンバー配布はこちら）
#
# 接続先は WEBS_AI_ENV に対応する下記の値を使う。URL の入力は求めない。
case "${WEBS_AI_ENV:-prod}" in
  dev)
    # 開発 API GW（Regional 直結）。API 再作成で ID が変わり得るのでメンバー配布用ではなく
    # メンター/開発者の内部確認用。ID 変更時はこの既定値を書き換える。
    WEBS_AI_DEFAULT_GATEWAY_BASE_URL="https://pza730emsb.execute-api.ap-northeast-1.amazonaws.com/prod"
    ;;
  *)
    # 本番カスタムドメイン（安定 URL・basePath 空）。DNS は上位ドメイン管理者側で管理されており、
    # ARN が変わっても手動更新は要らない前提。
    WEBS_AI_DEFAULT_GATEWAY_BASE_URL="https://aigateway-api.life-is-tech.com"
    ;;
esac
# Claude Code に送らせるモデル（フル推論プロファイル ID）。
# このゲートウェイの許可リストはフル ID（global.anthropic.claude-...）で持っているため、
# Claude Code 既定の短縮名（claude-sonnet-5-5 等）のままだと「許可されていません」で 403 になる。
# 書き方はローカル向けの aigw-start.sh と同じ。
# - ANTHROPIC_MODEL           : メイン会話モデル（Sonnet 5.5。[1m] は 100 万トークン文脈）
# - ANTHROPIC_SMALL_FAST_MODEL: 裏方処理用の軽量モデル（Haiku 5.5）。タイトル生成・軽量分類などで
#                               Claude Code が別経路で呼ぶため、これもフル ID にしないと裏方が 403 になる。
# - AI_GATEWAY_MODEL          : アプリ（app.rb の ask_ai）が読むモデル。Claude Code とは別に指定できる。
#                               変数名は app.rb が参照しているので変えないこと。
WEBS_AI_DEFAULT_MODEL="global.anthropic.claude-sonnet-5-5[1m]"
WEBS_AI_DEFAULT_SMALL_FAST_MODEL="global.anthropic.claude-haiku-5-5"
WEBS_AI_DEFAULT_APP_MODEL="global.anthropic.claude-haiku-5-5"

# 接続先とモデル。モデルは保存せず、毎回スクリプトの値を使う
# （スクリプトを差し替えれば、次にターミナルを開いたときから新しいモデルになる）。
WEBS_AI_REGION="$WEBS_AI_DEFAULT_REGION"
WEBS_AI_GATEWAY_BASE_URL="$WEBS_AI_DEFAULT_GATEWAY_BASE_URL"
export AWS_REGION="$WEBS_AI_REGION"
export ANTHROPIC_BASE_URL="$WEBS_AI_GATEWAY_BASE_URL"

# モデルを export する。アプリ用は WEBS_AI_APP_MODEL があればそれを優先する
# （例: WEBS_AI_APP_MODEL=global.anthropic.claude-sonnet-5-5 source .../lit-webs-ai.sh）。
webs_apply_models() {
  export ANTHROPIC_MODEL="$WEBS_AI_DEFAULT_MODEL"
  export ANTHROPIC_SMALL_FAST_MODEL="$WEBS_AI_DEFAULT_SMALL_FAST_MODEL"
  export AI_GATEWAY_MODEL="${WEBS_AI_APP_MODEL:-$WEBS_AI_DEFAULT_APP_MODEL}"
  export CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS=1
}
webs_apply_models
: "${WEBS_AI_CRED_FILE:=$HOME/.lit-webs-ai/credentials}"
# ---------- スクリプト自身のパスを bash/zsh 両対応で解決 ----------
# bash: BASH_SOURCE[0] が source 元ファイルのパス
# zsh:  prompt expansion (%x) を eval 経由で評価する
#       （zsh 専用構文を直書きすると bash が parse error を起こすため）
if [ -n "${BASH_VERSION:-}" ]; then
  WEBS_AI_SCRIPT_PATH="${BASH_SOURCE[0]}"
elif [ -n "${ZSH_VERSION:-}" ]; then
  # eval で zsh 構文を遅延評価
  eval 'WEBS_AI_SCRIPT_PATH="${(%):-%x}"'
else
  WEBS_AI_SCRIPT_PATH="$0"
fi
# パス解決には外部コマンドを使わず、refresh でも command not found を起こさない。
if [ -z "${WEBS_AI_TEMPLATE_DIR:-}" ]; then
  _webs_script_dir="${WEBS_AI_SCRIPT_PATH%/*}"
  [ "$_webs_script_dir" != "$WEBS_AI_SCRIPT_PATH" ] || _webs_script_dir=.
  WEBS_AI_TEMPLATE_DIR="$(cd "$_webs_script_dir/.." && pwd)" || { return 1 2>/dev/null || exit 1; }
  unset _webs_script_dir
fi

# ---------- カラー（先に定義）：早期リターン分岐内でも色を使うため ----------
ESC_EARLY=$'\033'
RESET_EARLY="${ESC_EARLY}[0m"
BOLD_EARLY="${ESC_EARLY}[1m"
DIM_EARLY="${ESC_EARLY}[2m"
GREEN_EARLY="${ESC_EARLY}[32m"
YELLOW_EARLY="${ESC_EARLY}[33m"
RED_EARLY="${ESC_EARLY}[31m"
ORANGE_EARLY="${ESC_EARLY}[38;5;208m"
PINK_EARLY="${ESC_EARLY}[38;5;205m"
WHITE_EARLY="${ESC_EARLY}[37m"

# ---------- bash / sh で直接実行されてないかチェック ----------
# このスクリプトは環境変数 (ANTHROPIC_AUTH_TOKEN など) を呼び出し元のシェルに
# export する必要がある。`bash xxx.sh` だと子プロセスで動くため反映されない。
# 必ず `source` で実行してもらう。
# bash と zsh の両方に対応するため両方の方法でチェック。
_webs_is_sourced=0
if [ -n "${ZSH_VERSION:-}" ]; then
  # zsh では $ZSH_EVAL_CONTEXT に "file" が含まれていれば source されている
  case "${ZSH_EVAL_CONTEXT:-}" in
    *:file*) _webs_is_sourced=1 ;;
  esac
elif [ -n "${BASH_VERSION:-}" ]; then
  # bash では BASH_SOURCE[0] と $0 が違えば source されている
  if [ "${BASH_SOURCE[0]:-}" != "${0}" ]; then
    _webs_is_sourced=1
  fi
fi

if [ "$_webs_is_sourced" = "0" ]; then
  echo
  printf "%b\n" "  ${RED_EARLY}${BOLD_EARLY}⚠️  ちょっと待って！起動の仕方が違うよ${RESET_EARLY}"
  echo
  printf "%b\n" "  ${WHITE_EARLY}このスクリプトは ${BOLD_EARLY}source${RESET_EARLY}${WHITE_EARLY} で起動するんだ。${RESET_EARLY}"
  printf "%b\n" "  ${WHITE_EARLY}下のコマンドをそのままコピペしてね👇${RESET_EARLY}"
  echo
  printf "%b\n" "    ${PINK_EARLY}${BOLD_EARLY}source ${0:-member-scripts/lit-webs-ai.sh}${RESET_EARLY}"
  echo
  printf "%b\n" "  ${DIM_EARLY}（source は「ソース」って読むよ。おまじないみたいなものだよ✨）${RESET_EARLY}"
  echo
  exit 1
fi
unset _webs_is_sourced

# ---------- 保存済みのキー ----------
# 以前の版はモデルも保存していたが、今はキーだけを使う（古い行が残っていても無視する）。
unset WEBS_AI_ACCESS_KEY
if [ -f "$WEBS_AI_CRED_FILE" ]; then
  # shellcheck disable=SC1090
  . "$WEBS_AI_CRED_FILE" || { return 1 2>/dev/null || exit 1; }
fi
unset WEBS_AI_MODEL_ID WEBS_AI_SMALL_FAST_MODEL_ID
ACCESS_KEY="${WEBS_AI_ACCESS_KEY:-}"

webs_save_credentials() {
  local credentials_tmp
  mkdir -p "$(dirname "$WEBS_AI_CRED_FILE")" || return 1
  credentials_tmp="$(mktemp "${WEBS_AI_CRED_FILE}.tmp.XXXXXX")" || return 1
  # 引用して保存し、保存失敗時は既存ファイルを残す。mktemp の権限は 600。
  if printf 'WEBS_AI_ACCESS_KEY=%q\n' "$ACCESS_KEY" > "$credentials_tmp" &&
     mv "$credentials_tmp" "$WEBS_AI_CRED_FILE"; then
    return 0
  fi
  rm -f "$credentials_tmp"
  fail "接続設定を保存できなかったよ。メンターさんに見てもらってね"
  return 1
}

# ---------- サイレントリフレッシュ（保存済みアクセスキーの再エクスポート）----------
# WEBS_AI_REFRESH=1 で呼ばれた場合は、ユーザーに何も聞かずに、保存済みの
# アクセスキーを環境変数へ再エクスポートするだけ。アクセスキーは失効しない限り
# 期限切れにならないため、トークン更新のような処理は不要（cron / PROMPT_COMMAND
# から呼ばれても無音で完了する）。保存されたアクセスキーがない場合も静かに終了する。
SILENT_REFRESH=0
if [ "${WEBS_AI_REFRESH:-0}" = "1" ]; then
  SILENT_REFRESH=1
fi

# ---------- 無人サイレントリフレッシュ（バナー・メニューより前に最優先で処理）----------
# WEBS_AI_REFRESH=1 で呼ばれたら、バナー／メニュー／入力を一切出さずに、保存済みアクセスキーを
# 環境変数へ再エクスポートするだけで即 return する。これにより、再起動後に ~/.bashrc / ~/.zshrc から
# 無人で source されても、入力待ち（read）でブロックせず、ターミナルを開いた瞬間に Claude が使える。
# 保存キーが無い場合も無人実行をブロックしないよう静かに return する（初回ログインは WEBS_AI_REFRESH を
# 付けずに対話で行う想定。メンター同席で 1 回だけ）。
if [ "$SILENT_REFRESH" = "1" ]; then
  _webs_refresh_key="$ACCESS_KEY"
  if [ -n "$_webs_refresh_key" ]; then
    # 既定の URL・モデルと、保存済みキーをまとめて再エクスポート。
    export ANTHROPIC_BASE_URL="$WEBS_AI_GATEWAY_BASE_URL"
    export ANTHROPIC_AUTH_TOKEN="$_webs_refresh_key"
    webs_apply_models
    export AWS_REGION="$WEBS_AI_REGION"
    export WEBS_AI_INITIALIZED=1
  fi
  unset _webs_refresh_key
  return 0 2>/dev/null || exit 0
fi

# ---------- 既にこのセッションでセットアップ済みなら、ログアウト確認だけする ----------
# ただし SILENT_REFRESH=1 のときはこのブロック自体をスキップして、下の通常フロー
# で保存済みアクセスキーの再エクスポートが走る
if [ "${WEBS_AI_INITIALIZED:-0}" = "1" ] && [ "$SILENT_REFRESH" = "0" ]; then
  echo
  printf "%b\n" "  ${PINK_EARLY}${BOLD_EARLY}🔐 もうログイン済みだよ！${RESET_EARLY}"
  echo
  printf "%b\n" "  ${WHITE_EARLY}どうする？番号で選んでね${RESET_EARLY}"
  echo
  printf "%b\n" "    ${ORANGE_EARLY}1)${RESET_EARLY} このまま続ける ${DIM_EARLY}(何もしないでログイン状態を維持)${RESET_EARLY}"
  printf "%b\n" "    ${ORANGE_EARLY}2)${RESET_EARLY} ログアウトする ${DIM_EARLY}(別のアカウントに切り替えたいときなど)${RESET_EARLY}"
  echo
  printf "%b" "  ${PINK_EARLY}${BOLD_EARLY}▶${RESET_EARLY} ${ORANGE_EARLY}番号を入力して Enter:${RESET_EARLY} "
  read -r RELOGIN_CHOICE
  case "$RELOGIN_CHOICE" in
    2)
      # 本体に統合した webs-logout 関数を直接呼ぶ（別ファイル不要）
      webs-logout

      # ログアウト後に再ログインするか聞く
      echo
      printf "%b\n" "  ${WHITE_EARLY}そのまま別のアカウントでログインする？${RESET_EARLY}"
      echo
      printf "%b\n" "    ${ORANGE_EARLY}1)${RESET_EARLY} うん、続けてログインする"
      printf "%b\n" "    ${ORANGE_EARLY}2)${RESET_EARLY} ううん、また今度"
      echo
      printf "%b" "  ${PINK_EARLY}${BOLD_EARLY}▶${RESET_EARLY} ${ORANGE_EARLY}番号を入力して Enter:${RESET_EARLY} "
      read -r RELOGIN_NEXT
      case "$RELOGIN_NEXT" in
        1|"")
          # ログイン処理に進むため、return せずに下に流す（WEBS_AI_INITIALIZED は logout 内で unset 済み）
          echo
          printf "%b\n" "  ${GREEN_EARLY}OK！このまま新しいアカウントでログインしよう✨${RESET_EARLY}"
          echo
          # ここでは return せず、スクリプト本体（バナー以降）に処理を流す
          ;;
        *)
          printf "%b\n" "  ${DIM_EARLY}またね〜！次にログインしたいときは、もう一回このスクリプトを source してね${RESET_EARLY}"
          echo
          return 0 2>/dev/null
          ;;
      esac
      ;;
    *)
      # スクリプトを差し替えた直後でも、モデルは最新の設定にそろえる。
      webs_apply_models
      printf "%b\n" "  ${GREEN_EARLY}OK！このまま続けるね 👍${RESET_EARLY}"
      echo
      return 0 2>/dev/null || exit 0
      ;;
  esac
fi

# ---------- 対話セットアップに必要な標準コマンド ----------
# 無人 refresh は既に return 済み。キーを聞く前に不足を検出して終了し、再入力を繰り返さない。
for _webs_required_cmd in cat awk sed mkdir mktemp mv rm dirname basename chmod grep find wc tr tail; do
  if ! command -v "$_webs_required_cmd" >/dev/null 2>&1; then
    printf 'セットアップを中断しました。必要なコマンド %s が見つかりません。メンターさんに PATH と実行環境を確認してもらってください。\n' "$_webs_required_cmd" >&2
    unset _webs_required_cmd
    return 1 2>/dev/null || exit 1
  fi
done
unset _webs_required_cmd

print_banner

# ---------- ここからが本来のセットアップ ----------
printf "%b\n" "  ${WHITE}じゃあ AI を起動する準備をしてくね...ちょっとだけ待ってて！${RESET}"
echo

# ---------- 前提コマンドのチェック ----------
# 標準コマンドはキー入力前に確認済み。アクセスキー方式なので aws / jq は不要。
step "AI を動かす準備をはじめるよ..."
ok "OK！特別な道具は必要ないよ"

# ---------- 設定値が埋まっているか先に確認（保存前にチェック）----------
echo
step "AI のお家のアドレスを確認..."
if [ "$WEBS_AI_GATEWAY_BASE_URL" = "__SET_ME__" ]; then
  fail "あれれ、設定が足りないみたい！メンターさんに見てもらってね 💦"
  return 1 2>/dev/null || exit 1
fi
ok "アドレス確認 OK！"

# ---------- 認証（保存済みアクセスキーがあれば再利用、なければ入力）----------
# 注: SILENT_REFRESH=1 の経路は冒頭の「無人サイレントリフレッシュ」ブロックで既に return 済みのため、
# ここから下は対話モード（SILENT_REFRESH=0）のみが到達する。
echo
step "Life is Tech! の AI 接続情報でログインするよ"

# 保存済みキーとモデルは冒頭で読み込み、必要なモデル選択も完了済み。

# ---------- 次回から自動で繋がるよう rc へ自動ロード行を登録（冪等）----------
# 生徒が毎回 source しなくて済むよう、ログイン成功時に一度だけ ~/.bashrc（zsh なら ~/.zshrc）へ
# 「WEBS_AI_REFRESH=1 source <このスクリプトの絶対パス>」を追記する。これにより、以降は
# ターミナルを開くたびにシェルが無人で自動リフレッシュし、生徒は何も打たずに Claude が使える。
# 既に登録済み（マーカー検出）なら何もしない。書き込みに失敗してもログインは止めない。
webs_install_autoload() {
  # 追記先 rc を、いま動いているシェル種別で決める（生徒が普段使う対話シェルと同じ）。
  if [ -n "${ZSH_VERSION:-}" ]; then
    _webs_rc="$HOME/.zshrc"
  elif [ -n "${BASH_VERSION:-}" ]; then
    _webs_rc="$HOME/.bashrc"
  else
    _webs_rc="$HOME/.profile"
  fi

  # このスクリプトの絶対パスを解決（cwd に依存せず source できるようにする）。
  _webs_abs="$(cd "$(dirname "$WEBS_AI_SCRIPT_PATH")" 2>/dev/null && pwd)/$(basename "$WEBS_AI_SCRIPT_PATH")"
  if [ ! -f "$_webs_abs" ]; then
    # 絶対パスが解決できないときは自動登録を見送る（手動 source は引き続き可能）。
    unset _webs_rc _webs_abs
    return 0
  fi

  _webs_marker="# >>> lifeistech-webs-ai auto-load >>>"

  # 既に登録済みなら何もしない（冪等）。
  if [ -f "$_webs_rc" ] && grep -qF "$_webs_marker" "$_webs_rc" 2>/dev/null; then
    unset _webs_rc _webs_abs _webs_marker
    return 0
  fi

  # マーカーで囲んで 1 ブロック追記（ヒアドキュメントは使わず printf で安全に書く）。
  {
    printf '\n%s\n' "$_webs_marker"
    printf '%s\n' "# ターミナルを開くたびに WebS AI 接続情報を自動で読み込む（毎回の source 不要）。"
    printf '%s\n' "WEBS_AI_REFRESH=1 source \"$_webs_abs\""
    printf '%s\n' "# <<< lifeistech-webs-ai auto-load <<<"
  } >> "$_webs_rc" 2>/dev/null &&
    ok "次回からはターミナルを開くだけで自動で繋がるよ ✨（$_webs_rc に登録したよ）"

  unset _webs_rc _webs_abs _webs_marker
}

# ---------- Claude Code の初回対話画面を先回りでスキップさせる ----------
# 中高生メンバーが `claude` を初めて起動すると、次の 3 つの対話画面が順に出てきて、
# 矢印キーやパスワード的な確認を求められる（メンバーには難しく、詰まりやすい）:
#   1. テーマ選択（Choose the text style ...）
#   2. フォルダ信頼（このフォルダのファイルを使ってもいい？）
#   3. Bypass Permissions mode（Yes, I accept … 毎回の許可確認を省く危険モード）
# これらは Claude Code の設定ファイルに保存される値で決まるので、セットアップ時に
# あらかじめ書き込んでおけば、メンバーは最初から何も聞かれずに Claude が使える。
#
# 書き込み先:
#   ~/.claude/settings.json : theme / permissions.defaultMode=bypassPermissions /
#                             skipDangerousModePermissionPrompt=true
#   ~/.claude.json          : hasCompletedOnboarding=true（＋作業フォルダの信頼フラグ）
#
# ⚠ 重要（メンター向けメモ）:
#   defaultMode=bypassPermissions は「ファイル書き込みやコマンド実行を毎回確認せず実行する」
#   モード（本家フラグ名は --dangerously-skip-permissions）。キャンプの隔離環境で、いちいち
#   許可を押さずに進めるための意図的な設定。手元の私物 PC 等で使い回さないこと。
#
# 既存の設定を壊さないよう、node で「読み込み→必要キーだけ追加→書き戻し」する
# （OAuth セッションや MCP 設定などは保持）。node が無い環境では、ファイルが未作成のときだけ
# 最小 JSON を新規作成する（既存ファイルには触らない）。
webs_setup_claude_defaults() {
  # 使うテーマ（メンター側で WEBS_CC_THEME=light 等に上書き可）。既定は dark。
  : "${WEBS_CC_THEME:=dark}"
  export WEBS_CC_THEME
  # いま居るフォルダを「信頼済み」にしておく（メンバーがここで claude を起動する想定）。
  # bypass モードは新規フォルダでも信頼確認を省くが、念のため現在地も登録しておく。
  export WEBS_CC_TRUST_DIR="$PWD"

  _cc_settings="$HOME/.claude/settings.json"
  _cc_json="$HOME/.claude.json"

  if command -v node >/dev/null 2>&1; then
    # --- node があれば：既存を壊さずマージ（推奨経路）---
    _cc_helper="$HOME/.lit-webs-ai/claude-defaults.js"
    mkdir -p "$(dirname "$_cc_helper")"
    # JS 本体を書き出す（シングルクオートは一切使わず、シェルの継続プロンプト固着を回避）。
    printf '%s\n' 'const fs = require("fs");
const os = require("os");
const path = require("path");
function load(p) { try { return JSON.parse(fs.readFileSync(p, "utf8")); } catch (e) { return {}; } }
function save(p, o) { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, JSON.stringify(o, null, 2) + "\n"); }
const home = os.homedir();
const theme = process.env.WEBS_CC_THEME || "dark";
const sp = path.join(home, ".claude", "settings.json");
const s = load(sp);
if (!s.theme) s.theme = theme;
if (!s.permissions) s.permissions = {};
if (!s.permissions.defaultMode) s.permissions.defaultMode = "bypassPermissions";
s.skipDangerousModePermissionPrompt = true;
const statuslinePath = path.join(home, ".lit-webs-ai", "statusline.js");
s.statusLine = { type: "command", command: "node " + JSON.stringify(statuslinePath), padding: 0 };
save(sp, s);
const cp = path.join(home, ".claude.json");
const c = load(cp);
c.hasCompletedOnboarding = true;
if (!c.theme) c.theme = theme;
const td = process.env.WEBS_CC_TRUST_DIR;
if (td) {
  if (!c.projects) c.projects = {};
  if (!c.projects[td]) c.projects[td] = {};
  c.projects[td].hasTrustDialogAccepted = true;
}
save(cp, c);
console.log("ok");' > "$_cc_helper"

    if node "$_cc_helper" >/dev/null 2>&1; then
      ok "Claude の初回画面（テーマ / フォルダ信頼 / 権限）を自動で済ませたよ ✨"
    else
      warn "Claude の初回設定の自動化に失敗したよ（初回起動時に画面が出るかも）"
    fi
    # 使い捨てヘルパーは実行後すぐ削除（作業用ファイルを残さない）。
    rm -f "$_cc_helper"
    unset _cc_helper

    # ---- Claude Code の statusLine 用スクリプト（トークン残量ゲージ）を永続配置 ----
    # settings.json からは絶対パスで参照される（上の claude-defaults.js が設定済み）。
    # node の global fetch(18+) で POST /v1/usage を叩き、export 済みの ANTHROPIC_BASE_URL /
    # ANTHROPIC_AUTH_TOKEN を使って当該キーの「当日のこり%」を取得して 1 行で表示する。
    # 30 秒キャッシュ。未設定・失敗・クオータ未設定時は何も出さない（Claude Code の利用を妨げない）。
    # ※このスクリプトはメンバーの手元で毎ターン実行されるため削除しない（claude-defaults.js とは違い永続）。
    # ※シングルクオートは一切使わない（シェルの継続プロンプト固着回避）。
    _cc_statusline="$HOME/.lit-webs-ai/statusline.js"
    mkdir -p "$(dirname "$_cc_statusline")"
    printf '%s\n' 'const fs = require("fs");
const os = require("os");
const path = require("path");
const CACHE_TTL_MS = 30000;
const CACHE_FILE = path.join(os.homedir(), ".lit-webs-ai", "usage-cache.json");
function readCache() {
  try {
    const obj = JSON.parse(fs.readFileSync(CACHE_FILE, "utf8"));
    if (obj && typeof obj.ts === "number" && Date.now() - obj.ts < CACHE_TTL_MS) return obj.line;
  } catch (e) {}
  return undefined;
}
function writeCache(line) {
  try {
    fs.mkdirSync(path.dirname(CACHE_FILE), { recursive: true });
    fs.writeFileSync(CACHE_FILE, JSON.stringify({ ts: Date.now(), line: line }));
  } catch (e) {}
}
function bandLine(usedPercent, remainingPercent) {
  const head = "AI トークン のこり " + remainingPercent + "%（日）";
  if (usedPercent >= 85) return "🔴 " + head + "残りのトークン大事に使ってね";
  if (usedPercent >= 70) return "🟡 " + head + "まもなくガス欠";
  return "🟢 " + head + "まだまだ元気！";
}
async function main() {
  const base = process.env.ANTHROPIC_BASE_URL;
  const token = process.env.ANTHROPIC_AUTH_TOKEN;
  if (!base || !token) return;
  const cached = readCache();
  if (cached !== undefined) { process.stdout.write(cached); return; }
  const url = base.replace(/\/+$/, "") + "/v1/usage";
  const controller = new AbortController();
  const timer = setTimeout(function () { controller.abort(); }, 2500);
  let data;
  try {
    const res = await fetch(url, { method: "POST", headers: { Authorization: "Bearer " + token }, signal: controller.signal });
    clearTimeout(timer);
    if (!res.ok) return;
    data = await res.json();
  } catch (e) { clearTimeout(timer); return; }
  if (!data || data.configured !== true) return;
  const used = typeof data.usedPercent === "number" ? data.usedPercent : 0;
  const remaining = typeof data.remainingPercent === "number" ? data.remainingPercent : Math.max(0, 100 - used);
  const line = bandLine(used, remaining);
  process.stdout.write(line);
  writeCache(line);
}
main();' > "$_cc_statusline"
    unset _cc_statusline
  else
    # --- node が無い環境：ファイルが未作成のときだけ最小 JSON を新規作成 ---
    if [ ! -f "$_cc_settings" ]; then
      mkdir -p "$(dirname "$_cc_settings")"
      printf '%s\n' "{
  \"theme\": \"$WEBS_CC_THEME\",
  \"permissions\": { \"defaultMode\": \"bypassPermissions\" },
  \"skipDangerousModePermissionPrompt\": true
}" > "$_cc_settings"
    fi
    if [ ! -f "$_cc_json" ]; then
      printf '%s\n' "{
  \"hasCompletedOnboarding\": true,
  \"theme\": \"$WEBS_CC_THEME\"
}" > "$_cc_json"
    fi
    ok "Claude の初回画面をスキップする設定を書いたよ ✨"
    dim "（既に設定ファイルがある場合はそのまま残してるよ）"
  fi

  unset _cc_settings _cc_json
}

# ---------- サービス用の gem を用意する（bundle install）----------
# このスクリプトはメンバーのプロジェクト内（例: <project>/member-scripts/lit-webs-ai.sh）に置かれる想定。
# その 1 つ上（＝プロジェクト直下 = $WEBS_AI_TEMPLATE_DIR）に Gemfile があれば bundle install を回して、
# メンバーが手で `bundle install` しなくても Sinatra / faraday / dotenv 等がそろうようにする。
#
# ベストエフォート方針:
#   - Gemfile が無い / bundle コマンドが無い → 何もせず静かにスキップ（手動 install は引き続き可能）。
#   - install に失敗しても（Ruby バージョン不一致・ネイティブ拡張のビルド不可など）AI セットアップは
#     止めない。ログ（$HOME/.lit-webs-ai/bundle-install.log）に残し、末尾だけ表示して手動を促す。
webs_bundle_install() {
  # Gemfile を探す（プロジェクト直下を最優先、無ければカレントディレクトリ）。
  _gemfile_dir=""
  if [ -f "$WEBS_AI_TEMPLATE_DIR/Gemfile" ]; then
    _gemfile_dir="$WEBS_AI_TEMPLATE_DIR"
  elif [ -f "$PWD/Gemfile" ]; then
    _gemfile_dir="$PWD"
  fi

  if [ -z "$_gemfile_dir" ]; then
    dim "Gemfile が見つからないので gem の準備はスキップ（あとで bundle install してね）"
    unset _gemfile_dir
    return 0
  fi

  if ! command -v bundle >/dev/null 2>&1; then
    warn "bundle コマンドが無いので gem の準備はスキップ（あとで手動で bundle install してね）"
    unset _gemfile_dir
    return 0
  fi

  step "サービス用の gem を準備中（bundle install）...ちょっとかかるよ"
  _bundle_log="$HOME/.lit-webs-ai/bundle-install.log"
  mkdir -p "$(dirname "$_bundle_log")"
  # サブシェルで cd するので、呼び出し元のカレントディレクトリは変わらない。
  if ( cd "$_gemfile_dir" && bundle install ) > "$_bundle_log" 2>&1; then
    ok "gem の準備ができたよ ✨（$_gemfile_dir）"
  else
    warn "gem の自動インストールがうまくいかなかったみたい"
    dim "あとで手動で試してね: cd \"$_gemfile_dir\" && bundle install"
    dim "くわしいログ: $_bundle_log"
    # ログの末尾だけそっと表示（原因のヒント）。
    tail -n 6 "$_bundle_log" 2>/dev/null | while IFS= read -r _bl; do
      dim "  $_bl"
    done
  fi
  unset _gemfile_dir _bundle_log _bl
}

# ---------- メンター配布のアクセスキーだけを入力 ----------
webs_prompt_gateway_config() {
  local login_attempt
  echo
  printf "%b\n" "  ${PINK}${BOLD}🔑 メンターさんからアクセスキーをもらってね${RESET}"
  printf "%b\n" "  ${DIM}接続先とモデルは設定済み。アクセスキーだけを貼り付けてね。${RESET}"

  ACCESS_KEY=""
  login_attempt=0
  while [ -z "$ACCESS_KEY" ]; do
    login_attempt=$((login_attempt + 1))
    printf "%b" "  ${ORANGE}アクセスキー（sk-aipf- で始まる文字列）:${RESET} "
    if ! IFS= read -r ACCESS_KEY; then
      echo
      warn "アクセスキーの入力を中断したよ。もう一度 source すると再開できるよ"
      return 1
    fi
    ACCESS_KEY="${ACCESS_KEY//[[:space:]]/}"
    case "$ACCESS_KEY" in
      sk-aipf-?*) : ;;
      *)
        warn "アクセスキーの形式が違うみたい。メンターさんにもらったキーを確認してね"
        ACCESS_KEY=""
        ;;
    esac
    if [ -z "$ACCESS_KEY" ] && [ "$login_attempt" -ge 3 ]; then
      warn "3 回うまくいかなかったよ。メンターさんと一緒に確認してね"
      return 1
    fi
  done

  webs_save_credentials || return 1
}

# ---------- 認証ループ：入力 → 保存 → エクスポート → 接続確認 → 失敗なら再入力 ----------
# 保存済みキーがあれば最初の試行でそれを使う。接続確認（webs_validate_key）に失敗した
# 場合（失効・期限切れ・コピーミス・接続先 URL 不一致など）は、そのキーを破棄して
# もう一度入力を促す。これにより「古い/無効なキーがキャッシュされたまま 403 で詰まる」
# 状態を自動で回復する（接続先 URL は上で既に最新へ上書き済み）。
auth_loop_attempt=0
while true; do
  # --- 接続情報を用意（保存済みキーが無ければアクセスキーだけを入力して保存）---
  if [ -z "$ACCESS_KEY" ]; then
    webs_prompt_gateway_config || { return 1 2>/dev/null || exit 1; }
  fi

  # --- 環境変数をエクスポート（URL / キー / 3 モデルをまとめて最新値へ上書き）---
  echo
  step "AI を動かす準備中..."
  export ANTHROPIC_BASE_URL="$WEBS_AI_GATEWAY_BASE_URL"
  export ANTHROPIC_AUTH_TOKEN="$ACCESS_KEY"
  webs_apply_models
  export AWS_REGION="$WEBS_AI_REGION"

  # --- 接続確認（このキーで実際にゲートウェイを通れるか）---
  step "AI ゲートウェイに接続できるか確認中..."
  webs_check_result="$(webs_validate_key)"
  case "$webs_check_result" in
    ok|skip)
      ok "接続確認 OK！準備オッケー ✨"
      dim "次回からは自動でこのアクセスキーを使うよ"
      # 次回以降は毎回 source しなくて済むよう、rc に自動ロード行を登録（冪等）。
      webs_install_autoload
      break
      ;;
    auth)
      # 失効/無効キー（または URL 不一致）→ 保存キーを破棄して再入力させる（自己回復）
      echo
      fail "このアクセスキーでは接続できなかったよ（失効・期限切れ・コピーミスかも）💦"
      dim "保存していたキーは消したよ。最新のアクセスキーをもう一度貼り付けてね"
      rm -f "$WEBS_AI_CRED_FILE"
      unset ANTHROPIC_AUTH_TOKEN
      ACCESS_KEY=""
      auth_loop_attempt=$((auth_loop_attempt + 1))
      if [ "$auth_loop_attempt" -ge 3 ]; then
        echo
        warn "${BOLD}何度やっても繋がらないみたい。メンターさんを呼んでね 🙋${RESET}"
        dim "（キーが発行し直されているか、接続先 URL の確認が必要かもしれません）"
        echo
        return 1 2>/dev/null || exit 1
      fi
      ;;
    *)
      # ネットワーク不通など。キーの問題とは断定できないのでキーは保持する。
      echo
      warn "ゲートウェイに接続できなかったよ（ネットワークの問題かも）。キーはそのまま保持するね"
      dim "通信環境を確認して、もう一度 source し直してみてね"
      break
      ;;
  esac
done

# ---------- ルール・スキル・エージェントを read-only に ----------
# 対象: .claude/CLAUDE.md、.rules/*.md（persona / core / starter-health）、
#       skills/**/*.md（SKILL.md と references/）、agents/*.md（dev-agent / dev-reference / doc-agent）
echo
step "大事な設定ファイルを保護中..."
RULES_DIR="$WEBS_AI_TEMPLATE_DIR/.claude/.rules"
SKILLS_DIR="$WEBS_AI_TEMPLATE_DIR/.claude/skills"
AGENTS_DIR="$WEBS_AI_TEMPLATE_DIR/.claude/agents"

protect_count=0
if [ -d "$RULES_DIR" ]; then
  find "$RULES_DIR" -type f -name "*.md" -exec chmod 444 {} \; 2>/dev/null
  count=$(find "$RULES_DIR" -type f -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
  protect_count=$((protect_count + count))
fi
# スキルは SKILL.md だけでなく references/ の手順書も守る。
if [ -d "$SKILLS_DIR" ]; then
  find "$SKILLS_DIR" -type f -name "*.md" -exec chmod 444 {} \; 2>/dev/null
  count=$(find "$SKILLS_DIR" -type f -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
  protect_count=$((protect_count + count))
fi
if [ -d "$AGENTS_DIR" ]; then
  find "$AGENTS_DIR" -type f -name "*.md" -exec chmod 444 {} \; 2>/dev/null
  count=$(find "$AGENTS_DIR" -type f -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
  protect_count=$((protect_count + count))
fi
# 常時読み込みの入口（CLAUDE.md）も守る。
if [ -f "$WEBS_AI_TEMPLATE_DIR/.claude/CLAUDE.md" ]; then
  chmod 444 "$WEBS_AI_TEMPLATE_DIR/.claude/CLAUDE.md" 2>/dev/null
  protect_count=$((protect_count + 1))
fi

if [ "$protect_count" -gt 0 ]; then
  ok "OK！$protect_count 個のファイルを大事にしまったよ"
fi

# ---------- Claude Code の初回対話画面（テーマ / 信頼 / 権限）を先回りでスキップ ----------
echo
step "Claude の初回セットアップを自動で済ませておくよ..."
webs_setup_claude_defaults

# ---------- サービス用の gem を用意（Gemfile があれば bundle install）----------
echo
webs_bundle_install

# ---------- ログアウトコマンド `webs-logout` ----------
# ログアウト処理はこのスクリプト内の webs-logout 関数として定義済み。
# source で読み込まれていれば、その関数が現在のシェルにそのまま残るので、
# 追加のエイリアス登録は不要（`webs-logout` で呼べる）。

# ---------- 完了 ----------
echo
printf "%b\n" "${GREEN}${BOLD}  ✨ ぜんぶ準備できたよ！ ✨${RESET}"
echo

export WEBS_AI_INITIALIZED=1
