#!/bin/bash
# organize-due-date.sh - Set or remove due date for a task
# Usage: organize-due-date.sh --task-id <task_id> [--date <date>|--relative <when>|--remove]
#
# Options:
#   --task-id <task_id>    Task ID (required)
#   --date <date>          Specific date (ISO 8601 format: 2024-03-30)
#   --relative <when>      Relative date: today, tomorrow, friday, next-week
#   --remove               Remove due date
#   --help                 Show this help
#
# Examples:
#   organize-due-date.sh --task-id 123456 --date "2024-03-30"
#   organize-due-date.sh --task-id 123456 --relative tomorrow
#   organize-due-date.sh --task-id 123456 --remove

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Function to get date for relative keywords
get_relative_date() {
  local keyword="$1"
  local format="+%Y-%m-%dT00:00:00"
  
  case "$keyword" in
    today)
      date "$format"
      ;;
    tomorrow)
      date -v+1d "$format" 2>/dev/null || date -d "tomorrow" "$format"
      ;;
    friday)
      # Get next Friday
      local day_of_week=$(date +%u)
      if [ "$day_of_week" -lt 5 ]; then
        local days_until_friday=$((5 - day_of_week))
        date -v+${days_until_friday}d "$format" 2>/dev/null || date -d "friday" "$format"
      else
        # If Friday or weekend, get next Friday
        local days_until_next_friday=$((12 - day_of_week))
        date -v+${days_until_next_friday}d "$format" 2>/dev/null || date -d "next friday" "$format"
      fi
      ;;
    next-week)
      date -v+7d "$format" 2>/dev/null || date -d "next week" "$format"
      ;;
    *)
      echo ""
      ;;
  esac
}

# Parse arguments
TASK_ID=""
DATE=""
RELATIVE=""
REMOVE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --task-id)
      TASK_ID="$2"
      shift 2
      ;;
    --date)
      DATE="$2"
      shift 2
      ;;
    --relative)
      RELATIVE="$2"
      shift 2
      ;;
    --remove)
      REMOVE=true
      shift
      ;;
    --help)
      echo "Usage: organize-due-date.sh --task-id <task_id> [--date <date>|--relative <when>|--remove]"
      echo ""
      echo "Options:"
      echo "  --task-id <task_id>    Task ID (required)"
      echo "  --date <date>          Specific date (ISO 8601 format: 2024-03-30)"
      echo "  --relative <when>      Relative date: today, tomorrow, friday, next-week"
      echo "  --remove               Remove due date"
      echo "  --help                 Show this help"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

# Validate required arguments
if [ -z "$TASK_ID" ]; then
  echo '{"error": "Task ID is required. Use --task-id <task_id>"}' >&2
  exit 1
fi

# Validate that exactly one of date, relative, or remove is provided
ACTION_COUNT=0
[ -n "$DATE" ] && ((ACTION_COUNT++))
[ -n "$RELATIVE" ] && ((ACTION_COUNT++))
[ "$REMOVE" = true ] && ((ACTION_COUNT++))

if [ $ACTION_COUNT -ne 1 ]; then
  echo '{"error": "Exactly one of --date, --relative, or --remove must be specified"}' >&2
  exit 1
fi

# Check if tasks file exists
if [ ! -f "$TASKS_FILE" ]; then
  echo '{"error": "No tasks found"}' >&2
  exit 2
fi

# Find the task
TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

if [ -z "$TASK" ]; then
  echo '{"error": "Task not found"}' >&2
  exit 2
fi

# Determine the due date to set
DUE_DATE=""

if [ "$REMOVE" = true ]; then
  ACTION="removed"
  DUE_DATE="null"
elif [ -n "$DATE" ]; then
  # Validate date format (basic check)
  if ! echo "$DATE" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}'; then
    echo '{"error": "Invalid date format. Use ISO 8601 format: 2024-03-30"}' >&2
    exit 1
  fi
  
  # Add time if not provided
  if ! echo "$DATE" | grep -qE 'T[0-9]{2}:[0-9]{2}'; then
    DUE_DATE="${DATE}T00:00:00"
  else
    DUE_DATE="$DATE"
  fi
  ACTION="set_due_date"
elif [ -n "$RELATIVE" ]; then
  DUE_DATE=$(get_relative_date "$RELATIVE")
  if [ -z "$DUE_DATE" ]; then
    echo "{\"error\": \"Invalid relative date: $RELATIVE. Valid values: today, tomorrow, friday, next-week\"}" >&2
    exit 1
  fi
  ACTION="set_due_date"
fi

# Update task with due date
TEMP_FILE=$(mktemp)
UPDATED_AT=$(_gtd_now)

if [ "$DUE_DATE" = "null" ]; then
  jq -c --arg id "$TASK_ID" --argjson updated_at "$UPDATED_AT" '
    if .id == $id then
      .due_date = null | .updated_at = $updated_at
    else
      .
    end
  ' "$TASKS_FILE" > "$TEMP_FILE"
else
  jq -c --arg id "$TASK_ID" --arg due_date "$DUE_DATE" --argjson updated_at "$UPDATED_AT" '
    if .id == $id then
      .due_date = $due_date | .updated_at = $updated_at
    else
      .
    end
  ' "$TASKS_FILE" > "$TEMP_FILE"
fi

mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task
UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

# Output result
echo "{
  \"success\": true,
  \"action\": \"$ACTION\",
  \"task\": $UPDATED_TASK
}"