#!/bin/bash
# complete-task.sh - Mark a task as completed and optionally archive it
# Usage: complete-task.sh --id <task_id> [--archive] [--note "completion note"]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

TASK_ID=""
ARCHIVE=false
NOTE=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --id)
      TASK_ID="$2"
      shift 2
      ;;
    --archive)
      ARCHIVE=true
      shift
      ;;
    --note)
      NOTE="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [ -z "$TASK_ID" ]; then
  echo '{"error": "Task ID required"}' >&2
  exit 1
fi

_gtd_ensure_data_dir

if [ ! -f "$TASKS_FILE" ]; then
  echo '{"error": "No tasks found", "code": 2}' >&2
  exit 2
fi

TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

if [ -z "$TASK" ]; then
  echo '{"error": "Task not found", "code": 2}' >&2
  exit 2
fi

if echo "$TASK" | jq -e 'select(.status == "'"$STATUS_COMPLETED"'")' > /dev/null 2>&1; then
  echo '{"error": "Task already completed", "code": 4}' >&2
  exit 4
fi

COMPLETED_AT=$(_gtd_now)

TEMP_FILE=$(mktemp)
jq -c --arg id "$TASK_ID" \
   --argjson completed_at "$COMPLETED_AT" \
   --arg note "$NOTE" \
   '
  if .id == $id then
    .status = "'"$STATUS_COMPLETED"'" |
    .completed_at = $completed_at |
    .updated_at = $completed_at |
    if $note != "" then .completion_note = $note else . end
  else
    .
  end
' "$TASKS_FILE" > "$TEMP_FILE" && mv "$TEMP_FILE" "$TASKS_FILE"

if [ "$ARCHIVE" = true ]; then
  jq -c --arg id "$TASK_ID" \
        --argjson archived_at "$COMPLETED_AT" \
        '
    select(.id == $id) |
    .archived_at = $archived_at
  ' "$TASKS_FILE" >> "$COMPLETED_FILE"
  
  TEMP_FILE=$(mktemp)
  jq -c "select(.id != \"$TASK_ID\")" "$TASKS_FILE" > "$TEMP_FILE" && mv "$TEMP_FILE" "$TASKS_FILE"
fi

UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" 2>/dev/null || echo "null")

if [ "$ARCHIVE" = true ] || [ "$UPDATED_TASK" = "null" ]; then
  UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$COMPLETED_FILE" | tail -1)
fi

echo "{
  \"success\": true,
  \"task\": $UPDATED_TASK,
  \"archived\": $ARCHIVE
}"
