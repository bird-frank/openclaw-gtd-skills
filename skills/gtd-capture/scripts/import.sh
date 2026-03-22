#!/bin/bash
# import.sh - Bulk import tasks from a file
# Usage: import.sh <file_with_tasks>
# File format: One task per line

set -e

GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -z "$1" ] || [ ! -f "$1" ]; then
    echo "Error: Task file required" >&2
    echo "Usage: import.sh <file_with_tasks>" >&2
    exit 1
fi

INPUT_FILE="$1"
COUNT=0

while IFS= read -r line || [ -n "$line" ]; do
    # Skip empty lines and comments
    [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
    
    # Generate ID and timestamp
    id=$($SCRIPT_DIR/generate-id.sh)
    now=$(date +%s)
    
    # Build record (AI would normally parse this, but for bulk import we store raw)
    record='{
  "id": "'$id'",
  "content": "'"$line"'",
  "raw_input": "'"$line"'",
  "created_at": '$now',
  "parsed": {
    "time": null,
    "priority": "medium"
  },
  "status": "unprocessed"
}'
    
    $SCRIPT_DIR/append.sh inbox.jsonl "$record"
    ((COUNT++)) || true
done < "$INPUT_FILE"

echo "OK: Imported $COUNT tasks"
