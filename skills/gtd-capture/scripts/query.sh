#!/bin/bash
# query.sh - Query tasks from tasks.jsonl
# Usage: query.sh [options]
#   --pending    Show unprocessed tasks
#   --today      Show tasks due today
#   --high       Show high priority tasks
#   --all        Show all tasks (default)
#   --count      Return count only

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

if [ ! -f "$TASKS_FILE" ]; then
    echo "[]"
    exit 0
fi

MODE="${1:---all}"

case "$MODE" in
    --pending)
        jq -s '[.[] | select(.status == "'"$STATUS_UNPROCESSED"'")]' "$TASKS_FILE" 2>/dev/null || echo "[]"
        ;;
    --today)
        TODAY=$(date +%Y-%m-%d)
        jq -s "[.[] | select(.due_date | startswith(\"$TODAY\"))]" "$TASKS_FILE" 2>/dev/null || echo "[]"
        ;;
    --high)
        jq -s '[.[] | select(.priority == "'"$PRIORITY_HIGH"'")]' "$TASKS_FILE" 2>/dev/null || echo "[]"
        ;;
    --count)
        wc -l < "$TASKS_FILE" | tr -d ' '
        ;;
    --all|*)
        jq -s '.' "$TASKS_FILE" 2>/dev/null || echo "[]"
        ;;
esac
