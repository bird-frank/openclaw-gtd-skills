#!/bin/bash
# get-context-distribution.sh - Get task distribution by context
# Usage: get-context-distribution.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

if [ ! -f "$TASKS_FILE" ]; then
  echo '{"contexts":[],"total":0,"no_context_count":0,"suggestion":""}'
  exit 0
fi

RESULT=$(jq -s '
  [ .[] | select(.status == "active" or .status == "waiting" or .status == "unprocessed" or .status == "clarifying") ] as $active_tasks |
  ($active_tasks | length) as $total |
  ($active_tasks | map(select(.context == null or .context == "")) | length) as $no_context |
  ($active_tasks | group_by(.context // "无情境") |
    map({
      context: .[0].context,
      count: length,
      percentage: ((length * 100.0 / $total) | round)
    }) |
    sort_by(-.count)
  ) as $contexts |
  {
    contexts: $contexts,
    total: $total,
    no_context_count: $no_context,
    suggestion: (if $no_context > 0 then "\($no_context) 个任务未分配情境，建议补充" else "" end)
  }
' "$TASKS_FILE" 2>/dev/null || echo '{"contexts":[],"total":0,"no_context_count":0,"suggestion":""}')

echo "$RESULT"
