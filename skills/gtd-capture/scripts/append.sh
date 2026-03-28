#!/bin/bash
# append.sh - Append a task record to tasks.jsonl
# Usage: append.sh '<json_record>'
# If argument is not provided, reads JSON from stdin
#
# Examples:
#   append.sh '{"id":"123","content":"task"}'
#   echo '{"id":"123","content":"task"}' | append.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Get JSON record from argument or stdin
if [ -n "$1" ]; then
    RECORD="$1"
elif [ ! -t 0 ]; then
    RECORD=$(cat)
    if [ -z "$RECORD" ]; then
        echo "Error: No JSON provided. Either provide as argument or pipe via stdin." >&2
        exit 1
    fi
else
    echo "Error: No JSON provided. Either provide as argument or pipe via stdin." >&2
    exit 1
fi

# Ensure data directory exists
_gtd_ensure_data_dir

# Use jq -c to ensure JSON is compact (single line) for JSONL format
echo "$RECORD" | jq -c . >> "$TASKS_FILE"

echo "OK"
