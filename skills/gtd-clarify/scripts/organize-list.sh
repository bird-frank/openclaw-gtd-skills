#!/bin/bash
# organize-list.sh - List tasks organized by different dimensions
# Usage: organize-list.sh [--by-context <context>|--by-project <project>|--by-priority <priority>|--list-contexts|--list-projects]
#
# Options:
#   --by-context <context>   List tasks by context
#   --by-project <project>   List tasks by project
#   --by-priority <priority> List tasks by priority
#   --status <status>        Filter by status (default: active)
#   --list-contexts          List all available contexts
#   --list-projects          List all available projects
#   --help                   Show this help
#
# Examples:
#   organize-list.sh --by-context "@coding" --status active
#   organize-list.sh --by-project "proj_hkms"
#   organize-list.sh --list-contexts

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

parse_arguments() {
  BY_CONTEXT=""
  BY_PROJECT=""
  BY_PRIORITY=""
  STATUS="$STATUS_ACTIVE"
  LIST_CONTEXTS=false
  LIST_PROJECTS=false

  while [[ $# -gt 0 ]]; do
    case $1 in
      --by-context)
        BY_CONTEXT="$2"
        shift 2
        ;;
      --by-project)
        BY_PROJECT="$2"
        shift 2
        ;;
      --by-priority)
        BY_PRIORITY="$2"
        shift 2
        ;;
      --status)
        STATUS="$2"
        shift 2
        ;;
      --list-contexts)
        LIST_CONTEXTS=true
        shift
        ;;
      --list-projects)
        LIST_PROJECTS=true
        shift
        ;;
      --help)
        show_help
        exit 0
        ;;
      *)
        echo "Unknown option: $1" >&2
        exit 1
        ;;
    esac
  done
}

show_help() {
  echo "Usage: organize-list.sh [--by-context <context>|--by-project <project>|--by-priority <priority>|--list-contexts|--list-projects]"
  echo ""
  echo "Options:"
  echo "  --by-context <context>   List tasks by context"
  echo "  --by-project <project>   List tasks by project"
  echo "  --by-priority <priority> List tasks by priority"
  echo "  --status <status>        Filter by status (default: active)"
  echo "  --list-contexts          List all available contexts"
  echo "  --list-projects          List all available projects"
  echo "  --help                   Show this help"
}

list_by_context() {
  local context="$1"
  local status="$2"

  if [ ! -f "$TASKS_FILE" ]; then
    echo "[]"
    exit 0
  fi

  local jq_filter="[.[] | select(.context == \"$context\" and .status == \"$status\")]"
  jq -s "$jq_filter" "$TASKS_FILE" 2>/dev/null || echo "[]"
}

list_by_project() {
  local project="$1"
  local status="$2"

  if [ ! -f "$TASKS_FILE" ]; then
    echo "[]"
    exit 0
  fi

  local jq_filter="[.[] | select(.project_id == \"$project\" and .status == \"$status\")]"
  jq -s "$jq_filter" "$TASKS_FILE" 2>/dev/null || echo "[]"
}

list_by_priority() {
  local priority="$1"
  local status="$2"

  if [ ! -f "$TASKS_FILE" ]; then
    echo "[]"
    exit 0
  fi

  local jq_filter="[.[] | select(.priority == \"$priority\" and .status == \"$status\")]"
  jq -s "$jq_filter" "$TASKS_FILE" 2>/dev/null || echo "[]"
}

list_contexts() {
  if [ ! -f "$TASKS_FILE" ]; then
    echo "[]"
    exit 0
  fi

  jq -s '[.[].context // empty] | unique | map(select(. != null))' "$TASKS_FILE" 2>/dev/null || echo "[]"
}

list_projects() {
  if [ ! -f "$PROJECTS_FILE" ]; then
    echo "[]"
    exit 0
  fi

  jq -s '.' "$PROJECTS_FILE" 2>/dev/null || echo "[]"
}

main() {
  parse_arguments "$@"

  if [ -n "$BY_CONTEXT" ]; then
    list_by_context "$BY_CONTEXT" "$STATUS"
  elif [ -n "$BY_PROJECT" ]; then
    list_by_project "$BY_PROJECT" "$STATUS"
  elif [ -n "$BY_PRIORITY" ]; then
    list_by_priority "$BY_PRIORITY" "$STATUS"
  elif [ "$LIST_CONTEXTS" = true ]; then
    list_contexts
  elif [ "$LIST_PROJECTS" = true ]; then
    list_projects
  else
    echo '{"error": "No list option specified. Use --by-context, --by-project, --by-priority, --list-contexts, or --list-projects"}' >&2
    exit 1
  fi
}

main "$@"