#!/bin/bash
# organize-priority.sh - Set priority for a task
# Usage: organize-priority.sh --task-id <task_id> --priority <high|medium|low>
#
# Options:
#   --task-id <task_id>    Task ID (required)
#   --priority <priority>  Priority level: high, medium, low
#   --help                 Show this help
#
# Examples:
#   organize-priority.sh --task-id 123456 --priority high
#   organize-priority.sh --task-id 123456 --priority medium

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
TASK_ID=""
PRIORITY=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --task-id)
      TASK_ID="$2"
      shift 2
      ;;
    --priority)
      PRIORITY="$2"
      shift 2
      ;;
    --help)
      echo "Usage: organize-priority.sh --task-id <task_id> --priority <high|medium|low>"
      echo ""
      echo "Options:"
      echo "  --task-id <task_id>    Task ID (required)"
      echo "  --priority <priority>  Priority level: high, medium, low"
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

if [ -z "$PRIORITY" ]; then
  echo '{"error": "Priority is required. Use --priority <high|medium|low>"}' >&2
  exit 1
fi

# Validate priority value
if ! _gtd_is_valid_priority "$PRIORITY"; then
  echo "{\"error\": \"Invalid priority: $PRIORITY. Valid values: high, medium, low\"}" >&2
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

# Update task with priority
TEMP_FILE=$(mktemp)
UPDATED_AT=$(_gtd_now)

jq -c --arg id "$TASK_ID" --arg priority "$PRIORITY" --argjson updated_at "$UPDATED_AT" '
  if .id == $id then
    .priority = $priority | .updated_at = $updated_at
  else
    .
  end
' "$TASKS_FILE" > "$TEMP_FILE"

mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task
UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

# Output result
echo "{
  \"success\": true,
  \"action\": \"set_priority\",
  \"task\": $UPDATED_TASK
}"