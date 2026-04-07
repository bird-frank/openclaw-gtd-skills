#!/bin/bash
# check-projects.sh - Check project health status
# Usage: check-projects.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

if [ ! -f "$PROJECTS_FILE" ]; then
  echo '{"projects":[],"total":0,"needs_attention":0}'
  exit 0
fi

PROJECTS=$(jq -s "[.[] | select(.status == \"$PROJECT_STATUS_ACTIVE\")]" "$PROJECTS_FILE" 2>/dev/null || echo "[]")
TASKS="[]"
if [ -f "$TASKS_FILE" ]; then
  TASKS=$(jq -s '.' "$TASKS_FILE" 2>/dev/null || echo "[]")
fi

echo "$PROJECTS" | jq --argjson tasks "$TASKS" '
  map(. as $project |
    ($tasks | map(select(.project_id == $project.id))) as $project_tasks |
    ($project_tasks | map(select(.status == "active")) | length) as $active_count |
    ($project_tasks | map(select(.status == "waiting")) | length) as $waiting_count |
    ($project_tasks | map(select(.status == "completed")) | length) as $completed_count |
    ($project_tasks | map(select(.status == "unprocessed" or .status == "clarifying")) | length) as $unprocessed_count |
    ($active_count == 0 and $unprocessed_count == 0) as $no_next_action |
    {
      id: $project.id,
      name: $project.name,
      active_count: $active_count,
      waiting_count: $waiting_count,
      completed_count: $completed_count,
      unprocessed_count: $unprocessed_count,
      total_count: ($project_tasks | length),
      health: (if $no_next_action then "warning" elif $waiting_count > 2 then "warning" else "ok" end),
      no_next_action: $no_next_action,
      suggestion: (if $no_next_action then "为 \"" + $project.name + "\" 添加下一步行动" elif $waiting_count > 2 then "检查 waiting 任务是否可以激活或跟进" else "" end)
    }
  ) |
  {
    projects: .,
    total: length,
    needs_attention: (map(select(.health == "warning")) | length)
  }
'
