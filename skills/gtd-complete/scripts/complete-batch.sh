#!/bin/bash
# complete-batch.sh - Mark multiple tasks as completed
# Usage: complete-batch.sh --ids "id1,id2,id3" [--archive]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

TASK_IDS=""
ARCHIVE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --ids)
      TASK_IDS="$2"
      shift 2
      ;;
    --archive)
      ARCHIVE=true
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [ -z "$TASK_IDS" ]; then
  echo '{"error": "Task IDs required"}' >&2
  exit 1
fi

_gtd_ensure_data_dir

if [ ! -f "$TASKS_FILE" ]; then
  echo '{"error": "No tasks found", "code": 2}' >&2
  exit 2
fi

COMPLETED_AT=$(_gtd_now)
COMPLETED_COUNT=0
FAILED_IDS=""

IFS=',' read -ra ID_ARRAY <<< "$TASK_IDS"

for TASK_ID in "${ID_ARRAY[@]}"; do
  TASK_ID=$(echo "$TASK_ID" | tr -d ' ')
  
  TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)
  
  if [ -z "$TASK" ]; then
    FAILED_IDS="$FAILED_IDS,$TASK_ID"
    continue
  fi
  
  if echo "$TASK" | jq -e 'select(.status == "'"$STATUS_COMPLETED"'")' > /dev/null 2>&1; then
    continue
  fi
  
  TEMP_FILE=$(mktemp)
  jq -c --arg id "$TASK_ID" \
     --argjson completed_at "$COMPLETED_AT" \
     '
    if .id == $id then
      .status = "'"$STATUS_COMPLETED"'" |
      .completed_at = $completed_at |
      .updated_at = $completed_at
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
  
  COMPLETED_COUNT=$((COMPLETED_COUNT + 1))
done

echo "{
  \"success\": true,
  \"completed_count\": $COMPLETED_COUNT,
  \"archived\": $ARCHIVE,
  \"failed_ids\": [$(echo "$FAILED_IDS" | sed 's/^,//' | tr ',' '\n' | grep -v '^$' | sed 's/^/"/' | sed 's/$/"/' | tr '\n' ',' | sed 's/,$//')]
}"
