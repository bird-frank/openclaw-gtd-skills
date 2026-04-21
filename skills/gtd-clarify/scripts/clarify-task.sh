#!/bin/bash
# clarify-task.sh - Clarify and update task status and content
# Usage: clarify-task.sh --id <task_id> [options]
#
# Options:
#   --id <task_id>         Task ID (required)
#   --status <status>      New status (active, waiting, someday)
#   --content <content>    Updated task content
#   --project <project_id> Associate with project (or "null" to remove)
#   --context <context>    Set context tag (e.g., @office, or "null" to remove)
#   --due-date <date>      Set due date (ISO 8601, or "null" to remove)
#   --priority <priority>  Set priority (high, medium, low)
#   --to-reference         Move to reference storage
#   --delete               Delete the task
#   --help                 Show this help
#
# Examples:
#   clarify-task.sh --id 123456 --status active
#   clarify-task.sh --id 123456 --content "新描述" --status active
#   clarify-task.sh --id 123456 --status someday
#   clarify-task.sh --id 123456 --delete

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
TASK_ID=""
NEW_STATUS=""
NEW_CONTENT=""
NEW_PROJECT=""
NEW_CONTEXT=""
NEW_DUE_DATE=""
NEW_PRIORITY=""
TO_REFERENCE=false
DELETE_TASK=false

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
    --priority)
      NEW_PRIORITY="$2"
      shift 2
      ;;
    --to-reference)
      TO_REFERENCE=true
      shift
      ;;
    --delete)
      DELETE_TASK=true
      shift
      ;;
    --help)
      echo "Usage: clarify-task.sh --id <task_id> [options]"
      echo ""
      echo "Options:"
      echo "  --id <task_id>         Task ID (required)"
      echo "  --status <status>      New status (active, waiting, someday)"
      echo "  --content <content>    Updated task content"
      echo "  --project <project_id> Associate with project (or 'null' to remove)"
      echo "  --context <context>    Set context tag (or 'null' to remove)"
      echo "  --due-date <date>      Set due date (ISO 8601, or 'null' to remove)"
      echo "  --priority <priority>  Set priority (high, medium, low)"
      echo "  --to-reference         Move to reference storage"
      echo "  --delete               Delete the task"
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
  echo '{"error": "Task ID is required. Use --id <task_id>"}' >&2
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

# Handle delete
if [ "$DELETE_TASK" = true ]; then
  TEMP_FILE=$(mktemp)
  jq -c "select(.id != \"$TASK_ID\")" "$TASKS_FILE" > "$TEMP_FILE"
  mv "$TEMP_FILE" "$TASKS_FILE"
  echo "{\"success\": true, \"action\": \"deleted\", \"task_id\": \"$TASK_ID\"}"
  exit 0
fi

# Handle move to reference
if [ "$TO_REFERENCE" = true ]; then
  # Create reference directory if needed
  REFERENCE_DIR="$GTD_DATA_DIR/reference"
  mkdir -p "$REFERENCE_DIR"
  REFERENCE_FILE="$REFERENCE_DIR/materials.jsonl"
  
  # Get current timestamp
  NOW=$(_gtd_now)
  
  # Create reference record
  REF_RECORD=$(echo "$TASK" | jq -c "{
    id: .id,
    content: .content,
    raw_input: .raw_input,
    created_at: .created_at,
    moved_at: $NOW,
    type: \"reference\"
  }")
  
  # Append to reference file
  echo "$REF_RECORD" >> "$REFERENCE_FILE"
  
  # Remove from tasks
  TEMP_FILE=$(mktemp)
  jq -c "select(.id != \"$TASK_ID\")" "$TASKS_FILE" > "$TEMP_FILE"
  mv "$TEMP_FILE" "$TASKS_FILE"
  
  echo "{\"success\": true, \"action\": \"moved_to_reference\", \"task_id\": \"$TASK_ID\"}"
  exit 0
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

# Apply update
TEMP_FILE=$(mktemp)
jq -c --arg id "$TASK_ID" "
  if .id == \$id then
    $UPDATE_FILTER
  else
    .
  end
" "$TASKS_FILE" > "$TEMP_FILE"

# Move temp file to actual file
mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task
UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

# Output result
echo "{
  \"success\": true,
  \"action\": \"updated\",
  \"task\": $UPDATED_TASK
}"
