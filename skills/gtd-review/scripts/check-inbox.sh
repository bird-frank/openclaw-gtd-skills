#!/bin/bash
# check-inbox.sh - Check inbox status
# Usage: check-inbox.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

if [ ! -f "$TASKS_FILE" ]; then
  echo '{"count":0,"tasks":[],"status":"ok","suggestion":"收件箱已清空"}'
  exit 0
fi

RESULT=$(jq -s "[.[] | select(.status == \"$STATUS_UNPROCESSED\")] | sort_by(.created_at)" "$TASKS_FILE" 2>/dev/null || echo "[]")
COUNT=$(echo "$RESULT" | jq 'length')

if [ "$COUNT" -eq 0 ]; then
  echo '{"count":0,"tasks":[],"status":"ok","suggestion":"收件箱已清空"}'
else
  STATUS="warning"
  SUGGESTION="请清理收件箱，澄清这些任务"
  if [ "$COUNT" -gt 5 ]; then
    STATUS="critical"
    SUGGESTION="收件箱积压严重，请尽快清理"
  fi
  echo "$RESULT" | jq --argjson count "$COUNT" --arg status "$STATUS" --arg suggestion "$SUGGESTION" '{
    count: $count,
    tasks: .,
    status: $status,
    suggestion: $suggestion
  }'
fi
