#!/bin/bash
# organize-context.sh - Set or remove context for a task
# Usage: organize-context.sh --task-id <task_id> --context <context>|--remove
#
# Options:
#   --task-id <task_id>  Task ID (required)
#   --context <context>  Context to set (e.g., @office, @home, @coding)
#   --remove             Remove context from task
#   --help               Show this help
#
# Examples:
#   organize-context.sh --task-id 123456 --context "@coding"
#   organize-context.sh --task-id 123456 --remove

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
TASK_ID=""
CONTEXT=""
REMOVE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --task-id)
      TASK_ID="$2"
      shift 2
      ;;
    --context)
      CONTEXT="$2"
      shift 2
      ;;
    --remove)
      REMOVE=true
      shift
      ;;
    --help)
      echo "Usage: organize-context.sh --task-id <task_id> --context <context>|--remove"
      echo ""
      echo "Options:"
      echo "  --task-id <task_id>  Task ID (required)"
      echo "  --context <context>  Context to set (e.g., @office, @home, @coding)"
      echo "  --remove             Remove context from task"
      echo "  --help               Show this help"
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

# Validate that either context or remove is provided
if [ "$REMOVE" = false ] && [ -z "$CONTEXT" ]; then
  echo '{"error": "Either --context or --remove must be specified"}' >&2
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

# Build update
TEMP_FILE=$(mktemp)
UPDATED_AT=$(_gtd_now)

if [ "$REMOVE" = true ]; then
  # Remove context
  jq -c --arg id "$TASK_ID" --argjson updated_at "$UPDATED_AT" '
    if .id == $id then
      .context = null | .updated_at = $updated_at
    else
      .
    end
  ' "$TASKS_FILE" > "$TEMP_FILE"
  ACTION="removed"
else
  # Set context
  jq -c --arg id "$TASK_ID" --arg context "$CONTEXT" --argjson updated_at "$UPDATED_AT" '
    if .id == $id then
      .context = $context | .updated_at = $updated_at
    else
      .
    end
  ' "$TASKS_FILE" > "$TEMP_FILE"
  ACTION="set"
fi

# Move temp file to actual file
mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task
UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

# Output result
echo "{
  \"success\": true,
  \"action\": \"$ACTION\",
  \"task\": $UPDATED_TASK
}"