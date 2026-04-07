#!/bin/bash
# get-suggestions.sh - Generate smart suggestions for weekly review
# Usage: get-suggestions.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

NOW=$(date +%s)
STALE_DAYS=5

TASKS="[]"
if [ -f "$TASKS_FILE" ]; then
  TASKS=$(jq -s '.' "$TASKS_FILE" 2>/dev/null || echo "[]")
fi

PROJECTS="[]"
if [ -f "$PROJECTS_FILE" ]; then
  PROJECTS=$(jq -s '.' "$PROJECTS_FILE" 2>/dev/null || echo "[]")
fi

STALE_TASKS=$(echo "$TASKS" | jq --argjson now "$NOW" --argjson stale_days "$STALE_DAYS" '
  map(select(.status == "waiting" or .status == "active") |
    ((($now - .created_at) / 86400) | floor) as $age |
    select($age >= $stale_days) |
    {
      id: .id,
      content: .content,
      status: .status,
      age_days: $age,
      suggestion: (if .status == "waiting" then "是否需要跟进或激活？"
                   elif .status == "active" then "已创建 \($age) 天，是否开始执行？"
                   else "" end)
    }
  ) | sort_by(-.age_days) | .[0:5]
')

PROJECT_SUGGESTIONS=$(echo "$PROJECTS" | jq --argjson tasks "$TASKS" '
  map(. as $project |
    ($tasks | map(select(.project_id == $project.id))) as $project_tasks |
    ($project_tasks | map(select(.status == "waiting")) | length) as $waiting_count |
    ($project_tasks | map(select(.status == "active")) | length) as $active_count |
    ($project_tasks | map(select(.status == "unprocessed" or .status == "clarifying")) | length) as $unprocessed_count |
    select($waiting_count > 2 or ($active_count == 0 and $unprocessed_count == 0)) |
    {
      project_id: .id,
      project_name: .name,
      waiting_count: $waiting_count,
      suggestion: (if $waiting_count > 2 then "检查这些任务是否可以激活或需要跟进"
                   else "为项目添加下一步行动" end)
    }
  )
')

HIGH_PRIORITY_TASKS=$(echo "$TASKS" | jq '
  map(select(.status == "active" and .priority == "high")) |
  map({ id: .id, content: .content, priority: .priority }) |
  .[0:5]
')

FOLLOW_UP_TASKS=$(echo "$TASKS" | jq --argjson now "$NOW" '
  map(select(.status == "waiting") |
    ((($now - .created_at) / 86400) | floor) as $age |
    select($age >= 3) |
    { id: .id, content: .content, age_days: $age }
  ) | sort_by(-.age_days) | .[0:5]
')

echo "$TASKS" | jq --argjson stale "$STALE_TASKS" --argjson proj "$PROJECT_SUGGESTIONS" --argjson high "$HIGH_PRIORITY_TASKS" --argjson follow "$FOLLOW_UP_TASKS" '{
  stale_tasks: $stale,
  project_suggestions: $proj,
  high_priority_tasks: $high,
  follow_up_tasks: $follow,
  next_week: {
    high_priority: ($high | map(.content)),
    follow_up: ($follow | map(.content)),
    projects_to_review: ($proj | map(.project_name))
  }
}' | jq 'del(.[empty])'
