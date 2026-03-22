#!/bin/bash
# append.sh - Append a JSON record to a .jsonl file
# Usage: append.sh <file> [json]
# If [json] is not provided, reads from stdin

set -e

GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"

if [ -z "$1" ]; then
    echo "Error: Usage: append.sh <file> [json]" >&2
    echo "If [json] is omitted, reads JSON from stdin" >&2
    exit 1
fi

FILE="$1"

if [ -n "$2" ]; then
    RECORD="$2"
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

FULL_PATH="$GTD_DATA_DIR/$FILE"

mkdir -p "$(dirname "$FULL_PATH")"
# Use jq -c to ensure JSON is compact (single line) for JSONL format
echo "$RECORD" | jq -c . >> "$FULL_PATH"

echo "OK"
