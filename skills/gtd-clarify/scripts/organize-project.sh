#!/bin/bash
# organize-project.sh - Associate task with project or create new project
# Usage: organize-project.sh --task-id <task_id> [--project-id <id>|--create-project <name>|--remove]
#
# Options:
#   --task-id <task_id>        Task ID (required)
#   --project-id <id>          Associate with existing project
#   --create-project <name>    Create new project with this name
#   --remove                   Remove project association
#   --help                     Show this help
#
# Examples:
#   organize-project.sh --task-id 123456 --project-id proj_hkms
#   organize-project.sh --task-id 123456 --create-project "新项目名称"
#   organize-project.sh --task-id 123456 --remove

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
TASK_ID=""
PROJECT_ID=""
CREATE_PROJECT=""
REMOVE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --task-id)
      TASK_ID="$2"
      shift 2
      ;;
    --project-id)
      PROJECT_ID="$2"
      shift 2
      ;;
    --create-project)
      CREATE_PROJECT="$2"
      shift 2
      ;;
    --remove)
      REMOVE=true
      shift
      ;;
    --help)
      echo "Usage: organize-project.sh --task-id <task_id> [--project-id <id>|--create-project <name>|--remove]"
      echo ""
      echo "Options:"
      echo "  --task-id <task_id>        Task ID (required)"
      echo "  --project-id <id>          Associate with existing project"
      echo "  --create-project <name>    Create new project with this name"
      echo "  --remove                   Remove project association"
      echo "  --help                     Show this help"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

# Validate required arguments
if [ -z "$TASK_ID" ]; then
  echo '{"error": "Task ID is required. Use --task-id <task_id>"}' >&2
  exit 1
fi

# Validate that exactly one of project-id, create-project, or remove is provided
ACTION_COUNT=0
[ -n "$PROJECT_ID" ] && ((ACTION_COUNT++))
[ -n "$CREATE_PROJECT" ] && ((ACTION_COUNT++))
[ "$REMOVE" = true ] && ((ACTION_COUNT++))

if [ $ACTION_COUNT -ne 1 ]; then
  echo '{"error": "Exactly one of --project-id, --create-project, or --remove must be specified"}' >&2
  exit 1
fi

# Check if tasks file exists
if [ ! -f "$TASKS_FILE" ]; then
  echo '{"error": "No tasks found"}' >&2
  exit 2
fi

# Find the task
TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

if [ -z "$TASK" ]; then
  echo '{"error": "Task not found"}' >&2
  exit 2
fi

# Handle create project
if [ -n "$CREATE_PROJECT" ]; then
  # Generate project ID from name
  NEW_PROJECT_ID="proj_$(echo "$CREATE_PROJECT" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr -cd '[:alnum:]_')"
  
  # Create projects file if it doesn't exist
  if [ ! -f "$PROJECTS_FILE" ]; then
    mkdir -p "$(dirname "$PROJECTS_FILE")"
    touch "$PROJECTS_FILE"
  fi
  
  # Check if project already exists
  EXISTING_PROJECT=$(jq -c "select(.id == \"$NEW_PROJECT_ID\")" "$PROJECTS_FILE" 2>/dev/null | head -1)
  
  if [ -z "$EXISTING_PROJECT" ]; then
    # Create new project
    NOW=$(_gtd_now)
    PROJECT_RECORD=$(jq -n \
      --arg id "$NEW_PROJECT_ID" \
      --arg name "$CREATE_PROJECT" \
      --argjson created_at "$NOW" \
      --argjson updated_at "$NOW" \
      '{
        id: $id,
        name: $name,
        status: "active",
        created_at: $created_at,
        updated_at: $updated_at
      }')
    echo "$PROJECT_RECORD" >> "$PROJECTS_FILE"
  fi
  
  PROJECT_ID="$NEW_PROJECT_ID"
fi

# Handle remove
if [ "$REMOVE" = true ]; then
  TEMP_FILE=$(mktemp)
  UPDATED_AT=$(_gtd_now)
  
  jq -c --arg id "$TASK_ID" --argjson updated_at "$UPDATED_AT" '
    if .id == $id then
      .project_id = null | .updated_at = $updated_at
    else
      .
    end
  ' "$TASKS_FILE" > "$TEMP_FILE"
  
  mv "$TEMP_FILE" "$TASKS_FILE"
  
  UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)
  
  echo "{
    \"success\": true,
    \"action\": \"removed\",
    \"task\": $UPDATED_TASK
  }"
  exit 0
fi

# Validate project exists if associating
if [ -n "$PROJECT_ID" ] && [ "$REMOVE" = false ]; then
  if [ ! -f "$PROJECTS_FILE" ]; then
    echo '{"error": "No projects found"}' >&2
    exit 2
  fi
  
  PROJECT_EXISTS=$(jq -c "select(.id == \"$PROJECT_ID\")" "$PROJECTS_FILE" 2>/dev/null | head -1)
  
  if [ -z "$PROJECT_EXISTS" ]; then
    echo "{\"error\": \"Project not found: $PROJECT_ID\"}" >&2
    exit 2
  fi
fi

# Update task with project
TEMP_FILE=$(mktemp)
UPDATED_AT=$(_gtd_now)

jq -c --arg id "$TASK_ID" --arg project_id "$PROJECT_ID" --argjson updated_at "$UPDATED_AT" '
  if .id == $id then
    .project_id = $project_id | .updated_at = $updated_at
  else
    .
  end
' "$TASKS_FILE" > "$TEMP_FILE"

mv "$TEMP_FILE" "$TASKS_FILE"

# Get updated task
UPDATED_TASK=$(jq -c "select(.id == \"$TASK_ID\")" "$TASKS_FILE" | head -1)

# Output result
echo "{
  \"success\": true,
  \"action\": \"associated\",
  \"task\": $UPDATED_TASK
}"