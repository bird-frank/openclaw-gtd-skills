#!/bin/bash
# organize-batch.sh - Batch organize multiple tasks
# Usage: organize-batch.sh --action <action> --task-ids <ids> [options]
#
# Options:
#   --action <action>     Action to perform: set-context, set-project, set-priority
#   --task-ids <ids>      Comma-separated task IDs
#   --context <context>   Context for set-context action
#   --project-id <id>     Project ID for set-project action
#   --priority <priority> Priority for set-priority action
#   --help                Show this help
#
# Examples:
#   organize-batch.sh --action set-context --context "@home" --task-ids "id1,id2,id3"
#   organize-batch.sh --action set-project --project-id "proj_hkms" --task-ids "id1,id2,id3"
#   organize-batch.sh --action set-priority --priority "high" --task-ids "id1,id2,id3"

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

parse_arguments() {
  ACTION=""
  TASK_IDS=""
  CONTEXT=""
  PROJECT_ID=""
  PRIORITY=""

  while [[ $# -gt 0 ]]; do
    case $1 in
      --action)
        ACTION="$2"
        shift 2
        ;;
      --task-ids)
        TASK_IDS="$2"
        shift 2
        ;;
      --context)
        CONTEXT="$2"
        shift 2
        ;;
      --project-id)
        PROJECT_ID="$2"
        shift 2
        ;;
      --priority)
        PRIORITY="$2"
        shift 2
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
  echo "Usage: organize-batch.sh --action <action> --task-ids <ids> [options]"
  echo ""
  echo "Options:"
  echo "  --action <action>     Action to perform: set-context, set-project, set-priority"
  echo "  --task-ids <ids>      Comma-separated task IDs"
  echo "  --context <context>   Context for set-context action"
  echo "  --project-id <id>     Project ID for set-project action"
  echo "  --priority <priority> Priority for set-priority action"
  echo "  --help                Show this help"
}

validate_inputs() {
  if [ -z "$ACTION" ]; then
    echo '{"error": "Action is required. Use --action <set-context|set-project|set-priority>"}' >&2
    exit 1
  fi

  if [ -z "$TASK_IDS" ]; then
    echo '{"error": "Task IDs are required. Use --task-ids <id1,id2,id3>"}' >&2
    exit 1
  fi

  case "$ACTION" in
    set-context)
      if [ -z "$CONTEXT" ]; then
        echo '{"error": "Context is required for set-context action"}' >&2
        exit 1
      fi
      ;;
    set-project)
      if [ -z "$PROJECT_ID" ]; then
        echo '{"error": "Project ID is required for set-project action"}' >&2
        exit 1
      fi
      ;;
    set-priority)
      if [ -z "$PRIORITY" ]; then
        echo '{"error": "Priority is required for set-priority action"}' >&2
        exit 1
      fi
      ;;
    *)
      echo "{\"error\": \"Invalid action: $ACTION. Valid actions: set-context, set-project, set-priority\"}" >&2
      exit 1
      ;;
  esac
}

execute_batch_action() {
  local task_id
  local success_count=0
  local failed_ids=""

  IFS=',' read -ra ID_ARRAY <<< "$TASK_IDS"

  for task_id in "${ID_ARRAY[@]}"; do
    task_id=$(echo "$task_id" | tr -d '[:space:]')

    case "$ACTION" in
      set-context)
        if bash "$SCRIPT_DIR/organize-context.sh" --task-id "$task_id" --context "$CONTEXT" > /dev/null 2>&1; then
          ((success_count++))
        else
          failed_ids="$failed_ids,$task_id"
        fi
        ;;
      set-project)
        if bash "$SCRIPT_DIR/organize-project.sh" --task-id "$task_id" --project-id "$PROJECT_ID" > /dev/null 2>&1; then
          ((success_count++))
        else
          failed_ids="$failed_ids,$task_id"
        fi
        ;;
      set-priority)
        if bash "$SCRIPT_DIR/organize-priority.sh" --task-id "$task_id" --priority "$PRIORITY" > /dev/null 2>&1; then
          ((success_count++))
        else
          failed_ids="$failed_ids,$task_id"
        fi
        ;;
    esac
  done

  failed_ids="${failed_ids#,}"

  echo "{
    \"success\": true,
    \"action\": \"$ACTION\",
    \"total\": ${#ID_ARRAY[@]},
    \"succeeded\": $success_count,
    \"failed_ids\": \"$failed_ids\"
  }"
}

main() {
  parse_arguments "$@"
  validate_inputs
  execute_batch_action
}

main "$@"