#!/bin/bash
# complete.sh - Mark a task as completed
# Usage: complete.sh <task_id>

set -e

GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"
INBOX_FILE="$GTD_DATA_DIR/inbox.jsonl"
TEMP_FILE="$GTD_DATA_DIR/inbox.tmp"

if [ -z "$1" ]; then
    echo "Error: Task ID required" >&2
    echo "Usage: complete.sh <task_id>" >&2
    exit 1
fi

TASK_ID="$1"

if [ ! -f "$INBOX_FILE" ]; then
    echo "Error: No inbox file found" >&2
    exit 1
fi

# Mark task as completed and add completed_at timestamp
COMPLETED_TIME=$(date +%s)

jq -c "if .id == \"$TASK_ID\" then .status = \"completed\" | .completed_at = $COMPLETED_TIME else . end" "$INBOX_FILE" > "$TEMP_FILE" && mv "$TEMP_FILE" "$INBOX_FILE"

echo "OK: Task $TASK_ID marked as completed"
