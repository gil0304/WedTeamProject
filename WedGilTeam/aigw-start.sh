#!/bin/bash
# AI Gateway で Claude Code を起動する（Mac / Cloud9 / Linux）
# 使い方: bash ~/Downloads/aigw-start.sh
# キーはこのスクリプトの中だけで使い、Claude を終了すると消える

if ! command -v claude >/dev/null 2>&1; then
  if [ -x "$HOME/.local/bin/claude" ]; then
    PATH="$HOME/.local/bin:$PATH"
  else
    echo "claude が見つかりません。先にインストールしてください:"
    echo "  curl -fsSL https://claude.ai/install.sh | bash"
    exit 1
  fi
fi

printf 'key: '
read -rs K
echo
K=$(printf '%s' "$K" | tr -d '[:space:]')
if [ -z "$K" ]; then
  echo "キーが入力されていません"
  exit 1
fi

export ANTHROPIC_BASE_URL=https://aigateway-api.life-is-tech.com
export ANTHROPIC_AUTH_TOKEN="$K"
export ANTHROPIC_MODEL='global.anthropic.claude-sonnet-5-5[1m]'
export ANTHROPIC_SMALL_FAST_MODEL=global.anthropic.claude-haiku-5-5
export CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS=1
unset K ANTHROPIC_API_KEY CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX

# 接続確認
STATUS=$(curl -s -o /dev/null -w '%{http_code}' -X POST "$ANTHROPIC_BASE_URL/v1/usage" -H "Authorization: Bearer $ANTHROPIC_AUTH_TOKEN")
if [ "$STATUS" != "200" ]; then
  echo "AI Gateway に接続できません（HTTP $STATUS）"
  echo "  401/403: キーのコピーミス・停止・期限切れ"
  echo "  000: ネットワーク（Wi-Fi）を確認"
  exit 1
fi

clear
exec claude "$@"
