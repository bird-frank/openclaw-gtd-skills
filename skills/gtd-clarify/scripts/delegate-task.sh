#!/bin/bash
# delegate-task.sh - Handle task delegation
# Usage: delegate-task.sh --id <task_id> --to <person> [options]
#
# Options:
#   --id <task_id>          Task ID (required)
#   --to <person>          Person delegated to (required)
#   --follow-up <date>     Follow-up date (ISO 8601, optional)
#   --note <note>          Delegation note (optional)
#   --help                 Show this help
#
# Examples:
#   delegate-task.sh --id 123456 --to "张三"
#   delegate-task.sh --id 123456 --to "张三" --follow-up "2024-03-25" --note "等待客户反馈"

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
TASK_ID=""
DELEGATED_TO=""
FOLLOW_UP_DATE=""
DELEGATION_NOTE=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --id)
      TASK_ID="$2"
      shift 2
      ;;
    --to)
      DELEGATED_TO="$2"
      shift 2
      ;;
    --follow-up)
      FOLLOW_UP_DATE="$2"
      shift 2
      ;;
    --note)
      DELEGATION_NOTE="$2"
      shift 2
      ;;
    --help)
      echo "Usage: delegate-task.sh --id <task_id> --to <person> [options]"
      echo ""
      echo "Options:"
      echo "  --id <task_id>          Task ID (required)"
      echo "  --to <person>          Person delegated to (required)"
      echo "  --follow-up <date>     Follow-up date (ISO 8601, optional)"
      echo "  --note <note>          Delegation note (optional)"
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

if [ -z "$DELEGATED_TO" ]; then
  echo '{"error": "Delegatee is required. Use --to <person>"}' >&2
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

# Get current timestamp
NOW=$(_gtd_now)

# Build delegation note with delegation info
FULL_NOTE="委托给: $DELEGATED_TO"
if [ -n "$FOLLOW_UP_DATE" ]; then
  FULL_NOTE="$FULL_NOTE | 跟进日期: $FOLLOW_UP_DATE"
fi
if [ -n "$DELEGATION_NOTE" ]; then
  FULL_NOTE="$FULL_NOTE | 备注: $DELEGATION_NOTE"
fi

# Build update for task
UPDATE_FILTER=".status = \"$STATUS_WAITING\" | .updated_at = $NOW"

# Add delegation info to task content or use context field
# We'll store delegation info in a way that doesn't break existing schema
# Using a delegation prefix in content for now
UPDATED_CONTENT=$(echo "$TASK" | jq -r '.content')
if [[ ! "$UPDATED_CONTENT" == "[委托]"* ]]; then
  UPDATED_CONTENT="[委托→$DELEGATED_TO] $UPDATED_CONTENT"
fi

UPDATE_FILTER="$UPDATE_FILTER | .content = \"$UPDATED_CONTENT\""

# Update the task
TEMP_FILE=$(mktemp)
jq -c --arg id "$TASK_ID" "
  if .id == \$id then
    $UPDATE_FILTER
  else
    .
  end
" "$TASKS_FILE" > "$TEMP_FILE"
mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task
UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

# Create delegation record (if we had a delegations file)
# For now, we just update the task status and add delegation info to content

echo "{
  \"success\": true,
  \"action\": \"delegated\",
  \"task\": $UPDATED_TASK,
  \"delegated_to\": \"$DELEGATED_TO\",
  \"follow_up_date\": $(if [ -n "$FOLLOW_UP_DATE" ]; then echo "\"$FOLLOW_UP_DATE\""; else echo "null"; fi),
  \"note\": $(if [ -n "$DELEGATION_NOTE" ]; then echo "\"$DELEGATION_NOTE\""; else echo "null"; fi)
}"
