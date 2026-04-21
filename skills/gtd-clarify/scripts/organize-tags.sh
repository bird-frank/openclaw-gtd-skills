#!/bin/bash
# organize-tags.sh - Add or remove tags for a task
# Usage: organize-tags.sh --task-id <task_id> --add <tags>|--remove <tags>
#
# Options:
#   --task-id <task_id>  Task ID (required)
#   --add <tags>         Comma-separated tags to add
#   --remove <tags>      Comma-separated tags to remove
#   --help               Show this help
#
# Examples:
#   organize-tags.sh --task-id 123456 --add "重要客户,紧急"
#   organize-tags.sh --task-id 123456 --remove "紧急"
#   organize-tags.sh --task-id 123456 --add "新标签" --remove "旧标签"

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
TASK_ID=""
TAGS_TO_ADD=""
TAGS_TO_REMOVE=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --task-id)
      TASK_ID="$2"
      shift 2
      ;;
    --add)
      TAGS_TO_ADD="$2"
      shift 2
      ;;
    --remove)
      TAGS_TO_REMOVE="$2"
      shift 2
      ;;
    --help)
      echo "Usage: organize-tags.sh --task-id <task_id> --add <tags>|--remove <tags>"
      echo ""
      echo "Options:"
      echo "  --task-id <task_id>  Task ID (required)"
      echo "  --add <tags>         Comma-separated tags to add"
      echo "  --remove <tags>      Comma-separated tags to remove"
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

# Validate that at least one of add or remove is provided
if [ -z "$TAGS_TO_ADD" ] && [ -z "$TAGS_TO_REMOVE" ]; then
  echo '{"error": "Either --add or --remove must be specified"}' >&2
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

# Update task with tags
TEMP_FILE=$(mktemp)
UPDATED_AT=$(_gtd_now)

# Build the jq filter for updating tags
JQ_FILTER="."

if [ -n "$TAGS_TO_ADD" ]; then
  # Convert comma-separated string to array
  TAGS_ARRAY=$(echo "$TAGS_TO_ADD" | tr ',' '\n' | jq -R . | jq -s .)
  JQ_FILTER="$JQ_FILTER | .tags = ((.tags // []) + $TAGS_ARRAY | unique)"
fi

if [ -n "$TAGS_TO_REMOVE" ]; then
  # Convert comma-separated string to array
  TAGS_ARRAY=$(echo "$TAGS_TO_REMOVE" | tr ',' '\n' | jq -R . | jq -s .)
  JQ_FILTER="$JQ_FILTER | .tags = ((.tags // []) - $TAGS_ARRAY)"
fi

JQ_FILTER="$JQ_FILTER | .updated_at = $UPDATED_AT"

jq -c --arg id "$TASK_ID" "
  if .id == \$id then
    $JQ_FILTER
  else
    .
  end
" "$TASKS_FILE" > "$TEMP_FILE"

mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task
UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

# Build action description
ACTION=""
if [ -n "$TAGS_TO_ADD" ] && [ -n "$TAGS_TO_REMOVE" ]; then
  ACTION="modified"
elif [ -n "$TAGS_TO_ADD" ]; then
  ACTION="added"
else
  ACTION="removed"
fi

# Output result
echo "{
  \"success\": true,
  \"action\": \"$ACTION\",
  \"task\": $UPDATED_TASK
}"