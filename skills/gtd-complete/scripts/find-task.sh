#!/bin/bash
# find-task.sh - Fuzzy search for tasks in tasks.jsonl
# Usage: find-task.sh --query "keywords" [--status active|completed|all] [--limit N]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

QUERY=""
STATUS="active"
LIMIT=10

while [[ $# -gt 0 ]]; do
  case $1 in
    --query)
      QUERY="$2"
      shift 2
      ;;
    --status)
      STATUS="$2"
      shift 2
      ;;
    --limit)
      LIMIT="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [ -z "$QUERY" ]; then
  echo '{"error": "Query parameter required"}' >&2
  exit 1
fi

_gtd_ensure_data_dir

if [ ! -f "$TASKS_FILE" ]; then
  echo '[]'
  exit 0
fi

KEYWORDS=$(echo "$QUERY" | tr ' ' '|')

jq -s --arg keywords "$KEYWORDS" --arg status "$STATUS" --argjson limit "$LIMIT" '
  def score_task(task; keywords):
    (task.content | test(keywords; "i")) as $content_match |
    (if task.raw_input then (task.raw_input | test(keywords; "i")) else false end) as $raw_match |
    (if $content_match then 0.5 else 0 end) +
    (if $raw_match then 0.3 else 0 end) +
    (if task.project_id then 0.1 else 0 end)
  ;
  
  [.[]] |
  if $status == "active" then
    map(select(.status != "'"$STATUS_COMPLETED"'"))
  elif $status == "completed" then
    map(select(.status == "'"$STATUS_COMPLETED"'"))
  else
    .
  end |
  map(. + {score: score_task(.; $keywords)}) |
  map(select(.score > 0)) |
  sort_by(-.score) |
  .[0:$limit] |
  map({
    id,
    content,
    status,
    project_id,
    priority,
    due_date,
    score
  })
' "$TASKS_FILE" 2>/dev/null || echo '[]'
