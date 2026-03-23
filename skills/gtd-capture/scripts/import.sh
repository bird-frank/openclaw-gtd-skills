#!/bin/bash
# import.sh - Bulk import tasks from a file
# Usage: import.sh <file_with_tasks>
# File format: One task per line

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

if [ -z "$1" ] || [ ! -f "$1" ]; then
    echo "Error: Task file required" >&2
    echo "Usage: import.sh <file_with_tasks>" >&2
    exit 1
fi

INPUT_FILE="$1"
COUNT=0

_gtd_ensure_data_dir

while IFS= read -r line || [ -n "$line" ]; do
    [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
    
    id=$(_gtd_generate_id)
    now=$(_gtd_now)
    
    record='{
  "id": "'$id'",
  "content": "'"$line"'",
  "raw_input": "'"$line"'",
  "created_at": '$now',
  "updated_at": '$now',
  "status": "'"$STATUS_UNPROCESSED"'",
  "project_id": null,
  "context": null,
  "priority": "'"$PRIORITY_MEDIUM"'",
  "due_date": null,
  "completed_at": null,
  "completion_note": null
}'
    
    $SCRIPT_DIR/append.sh tasks.jsonl "$record"
    ((COUNT++)) || true
done < "$INPUT_FILE"

echo "OK: Imported $COUNT tasks"
