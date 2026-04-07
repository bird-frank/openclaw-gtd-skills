#!/bin/bash
# get-weekly-stats.sh - Get weekly task statistics
# Usage: get-weekly-stats.sh [--week current|last]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

WEEK="current"
while [[ $# -gt 0 ]]; do
  case $1 in
    --week)
      WEEK="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

NOW=$(date +%s)

CURRENT_MONDAY=$(date -v-monday -v0H -v0M -v0S +%s 2>/dev/null || date -d 'monday this week 00:00:00' +%s)
CURRENT_SUNDAY=$(date -v-sunday -v23H -v59M -v59S +%s 2>/dev/null || date -d 'sunday this week 23:59:59' +%s)

LAST_MONDAY=$((CURRENT_MONDAY - 604800))
LAST_SUNDAY=$((CURRENT_MONDAY - 1))

if [ "$WEEK" = "last" ]; then
  START=$LAST_MONDAY
  END=$LAST_SUNDAY
else
  START=$CURRENT_MONDAY
  END=$CURRENT_SUNDAY
fi

COMPLETED_COUNT=0
if [ -f "$COMPLETED_FILE" ]; then
  COMPLETED_COUNT=$(jq --argjson start "$START" --argjson end "$END" '[.[] | select(.completed_at >= $start and .completed_at <= $end)] | length' "$COMPLETED_FILE" 2>/dev/null || echo 0)
fi

NEW_COUNT=0
if [ -f "$TASKS_FILE" ]; then
  NEW_COUNT=$(jq --argjson start "$START" --argjson end "$END" '[.[] | select(.created_at >= $start and .created_at <= $end)] | length' "$TASKS_FILE" 2>/dev/null || echo 0)
fi

if [ -f "$COMPLETED_FILE" ]; then
  NEW_COMPLETED_COUNT=$(jq --argjson start "$START" --argjson end "$END" '[.[] | select(.created_at >= $start and .created_at <= $end)] | length' "$COMPLETED_FILE" 2>/dev/null || echo 0)
  NEW_COUNT=$((NEW_COUNT + NEW_COMPLETED_COUNT))
fi

TOTAL_ACTIVE=0
if [ -f "$TASKS_FILE" ]; then
  TOTAL_ACTIVE=$(jq '[.[] | select(.status != "completed")] | length' "$TASKS_FILE" 2>/dev/null || echo 0)
fi
TOTAL_COMPLETED_ARCHIVED=0
if [ -f "$COMPLETED_FILE" ]; then
  TOTAL_COMPLETED_ARCHIVED=$(jq 'length' "$COMPLETED_FILE" 2>/dev/null || echo 0)
fi
TOTAL_TASKS=$((TOTAL_ACTIVE + TOTAL_COMPLETED_ARCHIVED))

AVG_TIME=0
if [ "$COMPLETED_COUNT" -gt 0 ] && [ -f "$COMPLETED_FILE" ]; then
  AVG_TIME=$(jq --argjson start "$START" --argjson end "$END" '
    [ .[] | select(.completed_at >= $start and .completed_at <= $end and .created_at != null) |
      (.completed_at - .created_at) / 86400 ] |
    if length > 0 then add / length else 0 end
  ' "$COMPLETED_FILE" 2>/dev/null || echo 0)
fi

AVG_TIME=$(printf "%.1f" "$AVG_TIME" 2>/dev/null || echo "$AVG_TIME")

LAST_WEEK_COMPLETED=0
if [ -f "$COMPLETED_FILE" ]; then
  LAST_WEEK_COMPLETED=$(jq --argjson start "$LAST_MONDAY" --argjson end "$LAST_SUNDAY" '[.[] | select(.completed_at >= $start and .completed_at <= $end)] | length' "$COMPLETED_FILE" 2>/dev/null || echo 0)
fi

DIFF=$((COMPLETED_COUNT - LAST_WEEK_COMPLETED))
PERCENT_CHANGE=0
if [ "$LAST_WEEK_COMPLETED" -gt 0 ]; then
  PERCENT_CHANGE=$((DIFF * 100 / LAST_WEEK_COMPLETED))
fi

BY_PROJECT="[]"
if [ "$WEEK" = "current" ] && [ -f "$COMPLETED_FILE" ]; then
  BY_PROJECT=$(jq --argjson start "$START" --argjson end "$END" '
    [ .[] | select(.completed_at >= $start and .completed_at <= $end) ] |
    group_by(.project_id // "无项目") |
    map({
      project_id: (.[0].project_id // "无项目"),
      completed_count: length,
      tasks: [.[].content]
    })
  ' "$COMPLETED_FILE" 2>/dev/null || echo "[]")
fi

PROJECT_PROGRESS="[]"
if [ "$WEEK" = "current" ] && [ -f "$TASKS_FILE" ] && [ -f "$PROJECTS_FILE" ]; then
  TASKS_ARR=$(jq -s '.' "$TASKS_FILE" 2>/dev/null || echo "[]")
  PROJECT_PROGRESS=$(jq --argjson tasks "$TASKS_ARR" '
    map(. as $project |
      ($tasks | map(select(.project_id == $project.id))) as $project_tasks |
      {
        project_id: $project.id,
        project_name: $project.name,
        active_count: ($project_tasks | map(select(.status == "active")) | length),
        waiting_count: ($project_tasks | map(select(.status == "waiting")) | length),
        completed_this_week: 0
      }
    ) | map(select(.active_count > 0 or .waiting_count > 0))
  ' "$PROJECTS_FILE" 2>/dev/null || echo "[]")
  PROJECT_PROGRESS=$(echo "$PROJECT_PROGRESS" | jq --argjson by_project "$BY_PROJECT" '
    map(. as $p |
      ($by_project | map(select(.project_id == $p.project_id)) | first) as $bp |
      if $bp then . + { completed_this_week: $bp.completed_count, completed_tasks: $bp.tasks } else . end
    )
  ')
fi

cat << EOF
{
  "week": "$WEEK",
  "period_start": $START,
  "period_end": $END,
  "completed_count": $COMPLETED_COUNT,
  "new_count": $NEW_COUNT,
  "avg_time_days": $AVG_TIME,
  "last_week_completed": $LAST_WEEK_COMPLETED,
  "diff": $DIFF,
  "percent_change": $PERCENT_CHANGE,
  "by_project": $BY_PROJECT,
  "project_progress": $PROJECT_PROGRESS
}
EOF
