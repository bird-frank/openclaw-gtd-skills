#!/bin/bash
# delete-task.sh - Delete a task by ID
# Usage: delete-task.sh --id <task_id> [--force]
#
# Options:
#   --id <task_id>    Task ID to delete (required)
#   --force          Skip confirmation prompt
#
# Examples:
#   delete-task.sh --id 123456
#   delete-task.sh --id 123456 --force

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/constants.sh"

# Parse arguments
TASK_ID=""
FORCE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --id)
      TASK_ID="$2"
      shift 2
      ;;
    --force)
      FORCE=true
      shift
      ;;
    --help)
      echo "Usage: delete-task.sh --id <task_id> [--force]"
      echo ""
      echo "Options:"
      echo "  --id <task_id>  Task ID to delete (required)"
      echo "  --force        Skip confirmation prompt"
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

# Delete the task (convert JSONL to array, filter, then flatten back)
TEMP_FILE=$(mktemp)
jq -sc "map(select(.id != \"$TASK_ID\")) | .[]" "$TASKS_FILE" > "$TEMP_FILE" && mv "$TEMP_FILE" "$TASKS_FILE"

# Output result
echo "{
  \"success\": true,
  \"deleted_id\": \"$TASK_ID\"
}"
