#!/bin/bash
# WedGil 共通ランチャー: アプリ / Web を選んで Claude を AI Gateway 経由で起動する
# 使い方: bash start-claude.sh [app|web]
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

choice="${1:-}"
if [ -z "$choice" ]; then
  echo "どちらで Claude を起動しますか？"
  echo "  1) app  : iPhone アプリ (WedGilTeam)"
  echo "  2) web  : Web サービス (26aut-school-team-project)"
  printf '番号 or 名前: '
  read -r choice
fi

case "$choice" in
  1|app)
    cd "$ROOT/WedGilTeam" && exec bash aigw-start.sh
    ;;
  2|web)
    cd "$ROOT/26aut-school-team-project" || exit 1
    # shellcheck disable=SC1091
    source member-scripts/lit-webs-ai.sh
    exec claude
    ;;
  *)
    echo "app か web を指定してください"; exit 1
    ;;
esac
