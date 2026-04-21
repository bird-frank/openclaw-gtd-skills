#!/bin/bash
# update-task.sh - Update a task's fields
# Usage: update-task.sh --id <task_id> [options]
#
# Options:
#   --id <task_id>         Task ID (required)
#   --status <status>     New status (unprocessed, clarifying, active, waiting, someday, completed)
#   --priority <priority> New priority (high, medium, low)
#   --content <content>   New task content
#   --project <project_id> New project ID (or "null" to remove)
#   --context <context>   New context tag (e.g., @office, or "null" to remove)
#   --due-date <date>     New due date (ISO 8601, or "null" to remove)
#   --validate             Validate the updated record
#
# Examples:
#   update-task.sh --id 123456 --status active
#   update-task.sh --id 123456 --priority high --project proj_sales
#   update-task.sh --id 123456 --context "@office" --due-date "2024-03-30T15:00:00"

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/constants.sh"

# Parse arguments
TASK_ID=""
NEW_STATUS=""
NEW_PRIORITY=""
NEW_CONTENT=""
NEW_PROJECT=""
NEW_CONTEXT=""
NEW_DUE_DATE=""
VALIDATE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --id)
      TASK_ID="$2"
      shift 2
      ;;
    --status)
      NEW_STATUS="$2"
      shift 2
      ;;
    --priority)
      NEW_PRIORITY="$2"
      shift 2
      ;;
    --content)
      NEW_CONTENT="$2"
      shift 2
      ;;
    --project)
      NEW_PROJECT="$2"
      shift 2
      ;;
    --context)
      NEW_CONTEXT="$2"
      shift 2
      ;;
    --due-date)
      NEW_DUE_DATE="$2"
      shift 2
      ;;
    --validate)
      VALIDATE=true
      shift
      ;;
    --help)
      echo "Usage: update-task.sh --id <task_id> [options]"
      echo ""
      echo "Options:"
      echo "  --id <task_id>         Task ID (required)"
      echo "  --status <status>     New status"
      echo "  --priority <priority> New priority"
      echo "  --content <content>   New task content"
      echo "  --project <project_id> New project ID"
      echo "  --context <context>   New context tag"
      echo "  --due-date <date>     New due date (ISO 8601)"
      echo "  --validate             Validate the updated record"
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
  echo '{"error": "Task ID is required"}' >&2
  exit 1
fi

# Check if tasks file exists
if [ ! -f "$TASKS_FILE" ]; then
  echo '{"error": "No tasks found"}' >&2
  exit 2
fi

# Find the task (convert JSONL to array, select, then get first)
TASK=$(jq -s "map(select(.id == \"$TASK_ID\")) | .[0]" "$TASKS_FILE" 2>/dev/null)

if [ -z "$TASK" ] || [ "$TASK" = "null" ]; then
  echo '{"error": "Task not found"}' >&2
  exit 2
fi

# Validate status if provided
if [ -n "$NEW_STATUS" ] && ! _gtd_is_valid_status "$NEW_STATUS"; then
  echo "{\"error\": \"Invalid status: $NEW_STATUS\"}" >&2
  exit 1
fi

# Validate priority if provided
if [ -n "$NEW_PRIORITY" ] && ! _gtd_is_valid_priority "$NEW_PRIORITY"; then
  echo "{\"error\": \"Invalid priority: $NEW_PRIORITY\"}" >&2
  exit 1
fi

# Build update filter
UPDATE_FILTER="."
UPDATED_AT=$(_gtd_now)

if [ -n "$NEW_STATUS" ]; then
  UPDATE_FILTER="$UPDATE_FILTER | .status = \"$NEW_STATUS\""
fi

if [ -n "$NEW_PRIORITY" ]; then
  UPDATE_FILTER="$UPDATE_FILTER | .priority = \"$NEW_PRIORITY\""
fi

if [ -n "$NEW_CONTENT" ]; then
  UPDATE_FILTER="$UPDATE_FILTER | .content = \"$NEW_CONTENT\""
fi

if [ -n "$NEW_PROJECT" ]; then
  if [ "$NEW_PROJECT" = "null" ]; then
    UPDATE_FILTER="$UPDATE_FILTER | .project_id = null"
  else
    UPDATE_FILTER="$UPDATE_FILTER | .project_id = \"$NEW_PROJECT\""
  fi
fi

if [ -n "$NEW_CONTEXT" ]; then
  if [ "$NEW_CONTEXT" = "null" ]; then
    UPDATE_FILTER="$UPDATE_FILTER | .context = null"
  else
    UPDATE_FILTER="$UPDATE_FILTER | .context = \"$NEW_CONTEXT\""
  fi
fi

if [ -n "$NEW_DUE_DATE" ]; then
  if [ "$NEW_DUE_DATE" = "null" ]; then
    UPDATE_FILTER="$UPDATE_FILTER | .due_date = null"
  else
    UPDATE_FILTER="$UPDATE_FILTER | .due_date = \"$NEW_DUE_DATE\""
  fi
fi

# Always update the updated_at timestamp
UPDATE_FILTER="$UPDATE_FILTER | .updated_at = $UPDATED_AT"

# Apply update (convert JSONL to array, update, then flatten back)
TEMP_FILE=$(mktemp)
jq -sc --arg id "$TASK_ID" "
  map(if .id == \$id then
    $UPDATE_FILTER
  else
    .
  end) | .[]
" "$TASKS_FILE" > "$TEMP_FILE"

# Validate if requested
if [ "$VALIDATE" = true ]; then
  UPDATED_TASK=$(jq -s "map(select(.id == \"$TASK_ID\")) | .[0]" "$TEMP_FILE" 2>/dev/null)
  if ! bash "$SCRIPT_DIR/validate.sh" task "$UPDATED_TASK" > /dev/null 2>&1; then
    rm "$TEMP_FILE"
    echo '{"error": "Validation failed"}' >&2
    exit 1
  fi
fi

# Move temp file to actual file
mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task (convert JSONL to array, select, then get first)
UPDATED_TASK=$(jq -s "map(select(.id == \"$TASK_ID\")) | .[0]" "$TASKS_FILE" 2>/dev/null)

# Output result
echo "{
  \"success\": true,
  \"task\": $UPDATED_TASK
}"
