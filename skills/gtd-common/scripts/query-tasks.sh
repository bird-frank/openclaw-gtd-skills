#!/bin/bash
# query-tasks.sh - Query tasks from tasks.jsonl with flexible filtering
# Usage: query-tasks.sh [options]
# 
# Options:
#   --id <id>              Get task by exact ID
#   --status <status>      Filter by status (can be comma-separated: active,waiting)
#   --priority <priority>  Filter by priority (high,medium,low)
#   --project <project_id> Filter by project ID
#   --context <context>    Filter by context tag (e.g., @office)
#   --due-before <date>    Filter tasks due before date (ISO 8601)
#   --due-after <date>     Filter tasks due after date (ISO 8601)
#   --overdue              Show overdue tasks only
#   --today                Show tasks due today
#   --week                 Show tasks due this week
#   --limit <n>            Limit results to n tasks (default: no limit)
#   --sort <field>         Sort by field: created, updated, due, priority (default: created)
#   --format <format>      Output format: json, pretty, count (default: json)
#   --query <keywords>     Full-text search in content and raw_input
#
# Examples:
#   query-tasks.sh --status active --priority high
#   query-tasks.sh --project proj_sales --overdue
#   query-tasks.sh --today --format pretty
#   query-tasks.sh --query "client meeting" --limit 5

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/constants.sh"

# Default values
ID=""
STATUS=""
PRIORITY=""
PROJECT_ID=""
CONTEXT=""
DUE_BEFORE=""
DUE_AFTER=""
OVERDUE=false
TODAY=false
WEEK=false
LIMIT=0
SORT="created"
FORMAT="json"
QUERY=""

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --id)
      ID="$2"
      shift 2
      ;;
    --status)
      STATUS="$2"
      shift 2
      ;;
    --priority)
      PRIORITY="$2"
      shift 2
      ;;
    --project)
      PROJECT_ID="$2"
      shift 2
      ;;
    --context)
      CONTEXT="$2"
      shift 2
      ;;
    --due-before)
      DUE_BEFORE="$2"
      shift 2
      ;;
    --due-after)
      DUE_AFTER="$2"
      shift 2
      ;;
    --overdue)
      OVERDUE=true
      shift
      ;;
    --today)
      TODAY=true
      shift
      ;;
    --week)
      WEEK=true
      shift
      ;;
    --limit)
      LIMIT="$2"
      shift 2
      ;;
    --sort)
      SORT="$2"
      shift 2
      ;;
    --format)
      FORMAT="$2"
      shift 2
      ;;
    --query)
      QUERY="$2"
      shift 2
      ;;
    --help)
      echo "Usage: query-tasks.sh [options]"
      echo ""
      echo "Options:"
      echo "  --id <id>              Get task by exact ID"
      echo "  --status <status>      Filter by status (comma-separated for multiple)"
      echo "  --priority <priority>  Filter by priority (high,medium,low)"
      echo "  --project <project_id> Filter by project ID"
      echo "  --context <context>    Filter by context tag (e.g., @office)"
      echo "  --due-before <date>    Filter tasks due before date (ISO 8601)"
      echo "  --due-after <date>     Filter tasks due after date (ISO 8601)"
      echo "  --overdue              Show overdue tasks only"
      echo "  --today                Show tasks due today"
      echo "  --week                 Show tasks due this week"
      echo "  --limit <n>            Limit results to n tasks"
      echo "  --sort <field>         Sort by: created, updated, due, priority"
      echo "  --format <format>      Output: json, pretty, count"
      echo "  --query <keywords>     Full-text search in content and raw_input"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      echo "Use --help for usage information" >&2
      exit 1
      ;;
  esac
done

# Check if data file exists
if [ ! -f "$TASKS_FILE" ]; then
  if [ "$FORMAT" = "count" ]; then
    echo "0"
  else
    echo "[]"
  fi
  exit 0
fi

# Build jq filter
JQ_FILTER="[.[]]"

# Filter by ID
if [ -n "$ID" ]; then
  JQ_FILTER="$JQ_FILTER | map(select(.id == \"$ID\"))"
fi

# Filter by status (supports comma-separated values)
if [ -n "$STATUS" ]; then
  # Convert comma-separated status to jq OR condition
  STATUS_FILTER=$(echo "$STATUS" | tr ',' '\n' | sed 's/^/(.status == "/' | sed 's/$/")/' | paste -sd ' or ' -)
  JQ_FILTER="$JQ_FILTER | map(select($STATUS_FILTER))"
fi

# Filter by priority
if [ -n "$PRIORITY" ]; then
  JQ_FILTER="$JQ_FILTER | map(select(.priority == \"$PRIORITY\"))"
fi

# Filter by project
if [ -n "$PROJECT_ID" ]; then
  JQ_FILTER="$JQ_FILTER | map(select(.project_id == \"$PROJECT_ID\"))"
fi

# Filter by context
if [ -n "$CONTEXT" ]; then
  JQ_FILTER="$JQ_FILTER | map(select(.context == \"$CONTEXT\"))"
fi

# Filter by due date
if [ -n "$DUE_BEFORE" ]; then
  JQ_FILTER="$JQ_FILTER | map(select(.due_date != null and .due_date <= \"$DUE_BEFORE\"))"
fi

if [ -n "$DUE_AFTER" ]; then
  JQ_FILTER="$JQ_FILTER | map(select(.due_date != null and .due_date >= \"$DUE_AFTER\"))"
fi

# Overdue tasks (due before now and not completed)
if [ "$OVERDUE" = true ]; then
  NOW=$(date -u +"%Y-%m-%dT%H:%M:%S")
  JQ_FILTER="$JQ_FILTER | map(select(.due_date != null and .due_date < \"$NOW\" and .status != \"$STATUS_COMPLETED\"))"
fi

# Tasks due today
if [ "$TODAY" = true ]; then
  TODAY_STR=$(date +"%Y-%m-%d")
  JQ_FILTER="$JQ_FILTER | map(select(.due_date != null and (.due_date | startswith(\"$TODAY_STR\"))))"
fi

# Tasks due this week
if [ "$WEEK" = true ]; then
  START_OF_WEEK=$(date -v-monday +"%Y-%m-%d" 2>/dev/null || date -d "last monday" +"%Y-%m-%d")
  END_OF_WEEK=$(date -v-sunday +"%Y-%m-%d" 2>/dev/null || date -d "next sunday" +"%Y-%m-%d")
  JQ_FILTER="$JQ_FILTER | map(select(.due_date != null and .due_date >= \"$START_OF_WEEK\" and .due_date <= \"$END_OF_WEEK\"))"
fi

# Full-text search
if [ -n "$QUERY" ]; then
  KEYWORDS=$(echo "$QUERY" | tr ' ' '|')
  JQ_FILTER="$JQ_FILTER | map(select((.content | test(\"$KEYWORDS\"; \"i\")) or (.raw_input | test(\"$KEYWORDS\"; \"i\"))))"
fi

# Sorting
if [ "$SORT" = "created" ]; then
  JQ_FILTER="$JQ_FILTER | sort_by(.created_at)"
elif [ "$SORT" = "updated" ]; then
  JQ_FILTER="$JQ_FILTER | sort_by(.updated_at)"
elif [ "$SORT" = "due" ]; then
  JQ_FILTER="$JQ_FILTER | sort_by(.due_date // \"9999-12-31\")"
elif [ "$SORT" = "priority" ]; then
  # High=1, Medium=2, Low=3 for sorting
  JQ_FILTER="$JQ_FILTER | sort_by(if .priority == \"$PRIORITY_HIGH\" then 1 elif .priority == \"$PRIORITY_MEDIUM\" then 2 else 3 end)"
fi

# Limit results
if [ "$LIMIT" -gt 0 ]; then
  JQ_FILTER="$JQ_FILTER | .[0:$LIMIT]"
fi

# Execute query (convert JSONL to JSON array with -s)
RESULT=$(jq -s "$JQ_FILTER" "$TASKS_FILE" 2>/dev/null || echo "[]")

# Format output
if [ "$FORMAT" = "count" ]; then
  echo "$RESULT" | jq 'length'
elif [ "$FORMAT" = "pretty" ]; then
  # Pretty print format
  echo "$RESULT" | jq -r '.[] | "\(.id)\t\(.status)\t\(.priority)\t\(.content[0:60])\t\(.due_date // "N/A")"' | \
  while IFS=$'\t' read -r id status priority content due_date; do
    status_icon="📋"
    case "$status" in
      "$STATUS_COMPLETED") status_icon="✅" ;;
      "$STATUS_ACTIVE") status_icon="⚡" ;;
      "$STATUS_WAITING") status_icon="⏳" ;;
      "$STATUS_UNPROCESSED") status_icon="📥" ;;
      "$STATUS_CLARIFYING") status_icon="🤔" ;;
      "$STATUS_SOMEDAY") status_icon="📅" ;;
    esac
    
    priority_icon=""
    if [ "$priority" = "$PRIORITY_HIGH" ]; then
      priority_icon="🔴"
    elif [ "$priority" = "$PRIORITY_MEDIUM" ]; then
      priority_icon="🟡"
    else
      priority_icon="🟢"
    fi
    
    printf "%s %s %s | %s | Due: %s\n" "$status_icon" "$priority_icon" "$id" "$content" "$due_date"
  done
else
  # JSON output (default)
  echo "$RESULT"
fi
