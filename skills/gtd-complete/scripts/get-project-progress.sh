#!/bin/bash
# get-project-progress.sh - Get project progress statistics
# Usage: get-project-progress.sh --project-id <project_id>

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

PROJECT_ID=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --project-id)
      PROJECT_ID="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [ -z "$PROJECT_ID" ]; then
  echo '{"error": "Project ID required"}' >&2
  exit 1
fi

if [ ! -f "$PROJECTS_FILE" ]; then
  echo '{"error": "No projects found", "code": 2}' >&2
  exit 2
fi

PROJECT=$(jq -c "select(.id == \"$PROJECT_ID\")" "$PROJECTS_FILE" | head -1)

if [ -z "$PROJECT" ]; then
  echo '{"error": "Project not found", "code": 2}' >&2
  exit 2
fi

PROJECT_NAME=$(echo "$PROJECT" | jq -r '.name // "未知项目"')

TOTAL=0
COMPLETED=0
REMAINING_TASKS="[]"
NEXT_TASK=""

if [ -f "$TASKS_FILE" ]; then
  FILE_STATS=$(jq --arg pid "$PROJECT_ID" '
    map(select(.project_id == $pid)) |
    {
      total: length,
      completed: map(select(.status == "'"$STATUS_COMPLETED"'")) | length,
      remaining: map(select(.status != "'"$STATUS_COMPLETED"'")),
      next_task: (map(select(.status != "'"$STATUS_COMPLETED"'")) | first)
    }
  ' "$TASKS_FILE" 2>/dev/null || echo '{"total":0,"completed":0,"remaining":[],"next_task":null}')
  
  FILE_TOTAL=$(echo "$FILE_STATS" | jq '.total')
  FILE_COMPLETED=$(echo "$FILE_STATS" | jq '.completed')
  
  TOTAL=$((TOTAL + FILE_TOTAL))
  COMPLETED=$((COMPLETED + FILE_COMPLETED))
  
  if [ -z "$NEXT_TASK" ] || [ "$NEXT_TASK" = "null" ]; then
    NEXT_TASK=$(echo "$FILE_STATS" | jq -c '.next_task')
  fi
fi

REMAINING=$((TOTAL - COMPLETED))
PROGRESS=0
if [ $TOTAL -gt 0 ]; then
  PROGRESS=$((COMPLETED * 100 / TOTAL))
fi

echo "{
  \"project_id\": \"$PROJECT_ID\",
  \"project_name\": $PROJECT_NAME,
  \"total_tasks\": $TOTAL,
  \"completed_tasks\": $COMPLETED,
  \"remaining_tasks\": $REMAINING,
  \"progress_percentage\": $PROGRESS,
  \"next_recommended_task\": $(if [ -n "$NEXT_TASK" ] && [ "$NEXT_TASK" != "null" ]; then echo "$NEXT_TASK" | jq -r '.content // empty' | jq -R .; else echo 'null'; fi)
}"
