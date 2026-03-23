#!/bin/bash
# get-completion-stats.sh - Get task completion statistics
# Usage: get-completion-stats.sh --period today|week|month [--format json|summary]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

PERIOD=""
FORMAT="json"

while [[ $# -gt 0 ]]; do
  case $1 in
    --period)
      PERIOD="$2"
      shift 2
      ;;
    --format)
      FORMAT="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [ -z "$PERIOD" ]; then
  echo '{"error": "Period parameter required"}' >&2
  exit 1
fi

NOW=$(date +%s)
case $PERIOD in
  today)
    START=$(date -v0H -v0M -v0S +%s 2>/dev/null || date -d '00:00:00' +%s)
    END=$NOW
    ;;
  week)
    START=$(date -v-7d +%s 2>/dev/null || date -d '7 days ago' +%s)
    END=$NOW
    ;;
  month)
    START=$(date -v-30d +%s 2>/dev/null || date -d '30 days ago' +%s)
    END=$NOW
    ;;
  *)
    echo '{"error": "Invalid period"}' >&2
    exit 1
    ;;
esac

if [ ! -f "$COMPLETED_FILE" ]; then
  echo "{
    \"period\": \"$PERIOD\",
    \"period_start\": $START,
    \"period_end\": $END,
    \"completed_count\": 0,
    \"by_project\": [],
    \"by_context\": [],
    \"streak\": {\"current_streak\": 0, \"longest_streak\": 0}
  }"
  exit 0
fi

jq --argjson start "$START" \
   --argjson end "$END" \
   --arg period "$PERIOD" \
   '
  [
    .[] |
    select(.completed_at >= $start and .completed_at <= $end)
  ] |
  {
    period: $period,
    period_start: $start,
    period_end: $end,
    completed_count: length,
    by_project: (
      group_by(.project_id) |
      map({
        project_id: (.[0].project_id // null),
        count: length
      })
    ),
    by_context: (
      group_by(.context) |
      map({
        context: (.[0].context // "@未分类"),
        count: length
      })
    ),
    streak: {
      current_streak: 0,
      longest_streak: 0
    }
  }
' "$COMPLETED_FILE" 2>/dev/null || echo "{
  \"period\": \"$PERIOD\",
  \"period_start\": $START,
  \"period_end\": $END,
  \"completed_count\": 0,
  \"by_project\": [],
  \"by_context\": [],
  \"streak\": {\"current_streak\": 0, \"longest_streak\": 0}
}"
