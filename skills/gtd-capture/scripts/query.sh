#!/bin/bash
# query.sh - Query tasks from inbox.jsonl
# Usage: query.sh [options]
#   --pending    Show unprocessed tasks
#   --today      Show tasks due today
#   --high       Show high priority tasks
#   --all        Show all tasks (default)
#   --count      Return count only

set -e

GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"
INBOX_FILE="$GTD_DATA_DIR/inbox.jsonl"

if [ ! -f "$INBOX_FILE" ]; then
    echo "[]"
    exit 0
fi

MODE="${1:---all}"

case "$MODE" in
    --pending)
        jq -s '[.[] | select(.status == "unprocessed")]' "$INBOX_FILE" 2>/dev/null || echo "[]"
        ;;
    --today)
        TODAY=$(date +%Y-%m-%d)
        jq -s "[.[] | select(.parsed.time | startswith(\"$TODAY\"))]" "$INBOX_FILE" 2>/dev/null || echo "[]"
        ;;
    --high)
        jq -s '[.[] | select(.parsed.priority == "high")]' "$INBOX_FILE" 2>/dev/null || echo "[]"
        ;;
    --count)
        wc -l < "$INBOX_FILE" | tr -d ' '
        ;;
    --all|*)
        jq -s '.' "$INBOX_FILE" 2>/dev/null || echo "[]"
        ;;
esac
