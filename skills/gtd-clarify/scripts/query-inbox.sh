#!/bin/bash
# query-inbox.sh - Query unprocessed tasks from the inbox
# Usage: query-inbox.sh [options]
#
# Options:
#   --count          Return count only
#   --id <task_id>   Get specific task by ID
#   --format <fmt>   Output format: json (default), pretty
#   --limit <n>      Limit results to n tasks
#   --help           Show this help
#
# Examples:
#   query-inbox.sh --count
#   query-inbox.sh --format pretty
#   query-inbox.sh --id 1711077000123456789

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
COUNT_ONLY=false
TASK_ID=""
FORMAT="json"
LIMIT=0

while [[ $# -gt 0 ]]; do
  case $1 in
    --count)
      COUNT_ONLY=true
      shift
      ;;
    --id)
      TASK_ID="$2"
      shift 2
      ;;
    --format)
      FORMAT="$2"
      shift 2
      ;;
    --limit)
      LIMIT="$2"
      shift 2
      ;;
    --help)
      echo "Usage: query-inbox.sh [options]"
      echo ""
      echo "Options:"
      echo "  --count          Return count only"
      echo "  --id <task_id>   Get specific task by ID"
      echo "  --format <fmt>   Output format: json (default), pretty"
      echo "  --limit <n>      Limit results to n tasks"
      echo "  --help           Show this help"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" &>2
      exit 1
      ;;
  esac
done

# Check if tasks file exists
if [ ! -f "$TASKS_FILE" ]; then
  if [ "$COUNT_ONLY" = true ]; then
    echo "0"
  else
    echo "[]"
  fi
  exit 0
fi

# If specific task ID requested
if [ -n "$TASK_ID" ]; then
  TASK=$(jq -c "select(.id == \"$TASK_ID\" and .status == \"$STATUS_UNPROCESSED\")" "$TASKS_FILE" 2>/dev/null | head -1)
  if [ -z "$TASK" ]; then
    echo '{"error": "Task not found or not in unprocessed status"}' &>2
    exit 1
  fi
  echo "$TASK"
  exit 0
fi

# Build jq filter for unprocessed tasks
JQ_FILTER="[.[] | select(.status == \"$STATUS_UNPROCESSED\")]"

# Sort by created_at (oldest first - process in order)
JQ_FILTER="$JQ_FILTER | sort_by(.created_at)"

# Apply limit if specified
if [ "$LIMIT" -gt 0 ]; then
  JQ_FILTER="$JQ_FILTER | .[0:$LIMIT]"
fi

# Execute query (use -s to slurp JSONL into array)
RESULT=$(jq -s "$JQ_FILTER" "$TASKS_FILE" 2>/dev/null || echo "[]")

# Format output
if [ "$COUNT_ONLY" = true ]; then
  echo "$RESULT" | jq 'length'
elif [ "$FORMAT" = "pretty" ]; then
  echo "📥 收件箱任务:"
  echo ""
  echo "$RESULT" | jq -r '.[] | "\(.id)\t\(.content)"' | nl -w2 -s". " | while read -r line; do
    echo "  $line"
  done
else
  # JSON output (default)
  echo "$RESULT"
fi
