#!/bin/bash
# query-projects.sh - Query projects from projects.jsonl with flexible filtering
# Usage: query-projects.sh [options]
# 
# Options:
#   --id <project_id>       Get project by exact ID
#   --status <status>       Filter by status (draft,active,archived or comma-separated)
#   --name <pattern>        Search by name (fuzzy match)
#   --with-tasks           Include task count and task list for each project
#   --limit <n>             Limit results to n projects (default: no limit)
#   --sort <field>          Sort by field: created, name, status (default: created)
#   --format <format>       Output format: json, pretty, count, ids (default: json)
#   --active-only          Shortcut for --status active
#   --archived-only        Shortcut for --status archived
#
# Examples:
#   query-projects.sh --status active
#   query-projects.sh --id proj_sales --with-tasks
#   query-projects.sh --name "website" --format pretty
#   query-projects.sh --active-only --with-tasks --format pretty

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/constants.sh"

# Default values
ID=""
STATUS=""
NAME_PATTERN=""
WITH_TASKS=false
LIMIT=0
SORT="created"
FORMAT="json"
ACTIVE_ONLY=false
ARCHIVED_ONLY=false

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
    --name)
      NAME_PATTERN="$2"
      shift 2
      ;;
    --with-tasks)
      WITH_TASKS=true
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
    --active-only)
      ACTIVE_ONLY=true
      shift
      ;;
    --archived-only)
      ARCHIVED_ONLY=true
      shift
      ;;
    --help)
      echo "Usage: query-projects.sh [options]"
      echo ""
      echo "Options:"
      echo "  --id <project_id>       Get project by exact ID"
      echo "  --status <status>       Filter by status (comma-separated for multiple)"
      echo "  --name <pattern>        Search by name (fuzzy match)"
      echo "  --with-tasks           Include task counts"
      echo "  --limit <n>             Limit results to n projects"
      echo "  --sort <field>          Sort by: created, name, status"
      echo "  --format <format>       Output: json, pretty, count, ids"
      echo "  --active-only          Shortcut for active status"
      echo "  --archived-only        Shortcut for archived status"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      echo "Use --help for usage information" >&2
      exit 1
      ;;
  esac
done

# Apply shortcuts
if [ "$ACTIVE_ONLY" = true ]; then
  STATUS="$PROJECT_STATUS_ACTIVE"
elif [ "$ARCHIVED_ONLY" = true ]; then
  STATUS="$PROJECT_STATUS_ARCHIVED"
fi

# Check if data file exists
if [ ! -f "$PROJECTS_FILE" ]; then
  if [ "$FORMAT" = "count" ]; then
    echo "0"
  elif [ "$FORMAT" = "ids" ]; then
    echo ""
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

# Filter by status
if [ -n "$STATUS" ]; then
  STATUS_FILTER=$(echo "$STATUS" | tr ',' '\n' | sed 's/^/(.status == "/' | sed 's/$/")/' | paste -sd ' or ' -)
  JQ_FILTER="$JQ_FILTER | map(select($STATUS_FILTER))"
fi

# Filter by name pattern
if [ -n "$NAME_PATTERN" ]; then
  JQ_FILTER="$JQ_FILTER | map(select((.name | test(\"$NAME_PATTERN\"; \"i\")) or (.normalized_name | test(\"$NAME_PATTERN\"; \"i\"))))"
fi

# Sorting
if [ "$SORT" = "created" ]; then
  JQ_FILTER="$JQ_FILTER | sort_by(.created_at)"
elif [ "$SORT" = "name" ]; then
  JQ_FILTER="$JQ_FILTER | sort_by(.name)"
elif [ "$SORT" = "status" ]; then
  # Active first, then draft, then archived
  JQ_FILTER="$JQ_FILTER | sort_by(if .status == \"$PROJECT_STATUS_ACTIVE\" then 1 elif .status == \"$PROJECT_STATUS_DRAFT\" then 2 else 3 end)"
fi

# Limit results
if [ "$LIMIT" -gt 0 ]; then
  JQ_FILTER="$JQ_FILTER | .[0:$LIMIT]"
fi

# Execute query (convert JSONL to JSON array with -s)
RESULT=$(jq -s "$JQ_FILTER" "$PROJECTS_FILE" 2>/dev/null || echo "[]")

# If with-tasks flag is set, enrich with task information
if [ "$WITH_TASKS" = true ] && [ -f "$TASKS_FILE" ]; then
  RESULT=$(echo "$RESULT" | jq --arg tasks_file "$TASKS_FILE" '
    map(. as $project |
      ($tasks_file | split("\n") | .[0] | split(" ") | .[0]) as $tf |
      $project + {
        task_count: 0,
        completed_count: 0,
        active_count: 0,
        tasks: []
      }
    )
  ')
  
  # Re-query with task enrichment using temp file
  TEMP_TASKS=$(jq -s '.' "$TASKS_FILE" 2>/dev/null || echo "[]")
  RESULT=$(echo "$RESULT" | jq --argjson tasks "$TEMP_TASKS" '
    map(. as $project |
      ($tasks | map(select(.project_id == $project.id))) as $project_tasks |
      $project + {
        task_count: ($project_tasks | length),
        completed_count: ($project_tasks | map(select(.status == "completed")) | length),
        active_count: ($project_tasks | map(select(.status != "completed")) | length),
        tasks: $project_tasks
      }
    )
  ')
fi

# Format output
if [ "$FORMAT" = "count" ]; then
  echo "$RESULT" | jq 'length'
elif [ "$FORMAT" = "ids" ]; then
  echo "$RESULT" | jq -r '.[] | .id'
elif [ "$FORMAT" = "pretty" ]; then
  # Pretty print format
  if [ "$WITH_TASKS" = true ]; then
    echo "$RESULT" | jq -r '.[] | 
      "📁 \(.id)\n" +
      "   Name: \(.name)\n" +
      "   Status: \(.status)\n" +
      "   Tasks: \(.active_count) active, \(.completed_count) completed\n" +
      (if .goal then "   Goal: \(.goal)\n" else "" end) +
      ""
    '
  else
    echo "$RESULT" | jq -r '.[] | 
      "📁 \(.id) | \(.status) | \(.name)"
    '
  fi
else
  # JSON output (default)
  echo "$RESULT"
fi
