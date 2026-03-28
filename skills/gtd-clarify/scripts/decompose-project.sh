#!/bin/bash
# decompose-project.sh - Break down a project into sub-tasks
# Usage: decompose-project.sh --task-id <id> --project-name <name> --steps <steps>
#
# Options:
#   --task-id <id>         Original task ID (required)
#   --project-name <name>  Project name (required)
#   --steps <steps>        Comma-separated list of steps (required)
#   --next-action <step>   Which step is the next action (optional, defaults to first)
#   --help                 Show this help
#
# Examples:
#   decompose-project.sh --task-id 123456 --project-name "季度报告" --steps "收集数据,整理大纲,撰写初稿"

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

# Parse arguments
TASK_ID=""
PROJECT_NAME=""
STEPS=""
NEXT_ACTION=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --task-id)
      TASK_ID="$2"
      shift 2
      ;;
    --project-name)
      PROJECT_NAME="$2"
      shift 2
      ;;
    --steps)
      STEPS="$2"
      shift 2
      ;;
    --next-action)
      NEXT_ACTION="$2"
      shift 2
      ;;
    --help)
      echo "Usage: decompose-project.sh --task-id <id> --project-name <name> --steps <steps>"
      echo ""
      echo "Options:"
      echo "  --task-id <id>         Original task ID (required)"
      echo "  --project-name <name>  Project name (required)"
      echo "  --steps <steps>        Comma-separated list of steps (required)"
      echo "  --next-action <step>   Which step is the next action (optional, defaults to first)"
      echo "  --help                 Show this help"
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

if [ -z "$PROJECT_NAME" ]; then
  echo '{"error": "Project name is required. Use --project-name <name>"}' >&2
  exit 1
fi

if [ -z "$STEPS" ]; then
  echo '{"error": "Steps are required. Use --steps <step1,step2,...>"}' >&2
  exit 1
fi

# Check if tasks file exists
if [ ! -f "$TASKS_FILE" ]; then
  echo '{"error": "No tasks found"}' >&2
  exit 2
fi

# Find the original task (convert JSONL to array, select, then get first)
ORIGINAL_TASK=$(jq -s "map(select(.id == \"$TASK_ID\")) | .[0]" "$TASKS_FILE" 2>/dev/null)

if [ -z "$ORIGINAL_TASK" ] || [ "$ORIGINAL_TASK" = "null" ]; then
  echo '{"error": "Task not found"}' >&2
  exit 2
fi

# Generate project ID from name
normalize_name() {
  local name="$1"
  # Convert to lowercase, replace spaces with underscores, remove special chars
  echo "$name" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | sed 's/[^a-z0-9_]//g' | cut -c1-50
}

NORMALIZED_NAME=$(normalize_name "$PROJECT_NAME")

# Handle case where normalized name is empty (e.g., all Chinese characters)
if [ -z "$NORMALIZED_NAME" ]; then
  NORMALIZED_NAME="project_$(date +%s)"
fi

PROJECT_ID="proj_$NORMALIZED_NAME"

# Check if project ID already exists and append number if needed
COUNTER=2
ORIGINAL_PROJECT_ID="$PROJECT_ID"
while [ -f "$PROJECTS_FILE" ] && jq -se "map(select(.id == \"$PROJECT_ID\")) | length > 0" "$PROJECTS_FILE" > /dev/null 2>&1; do
  PROJECT_ID="${ORIGINAL_PROJECT_ID}_${COUNTER}"
  COUNTER=$((COUNTER + 1))
done

# Get current timestamp
NOW=$(_gtd_now)

# Create project record
PROJECT_RECORD=$(jq -n \
  --arg id "$PROJECT_ID" \
  --arg name "$PROJECT_NAME" \
  --arg normalized_name "$NORMALIZED_NAME" \
  --argjson created_at "$NOW" \
  --argjson updated_at "$NOW" \
  '{
    id: $id,
    name: $name,
    normalized_name: $normalized_name,
    status: "active",
    goal: null,
    created_at: $created_at,
    updated_at: $updated_at
  }')

# Ensure data directory exists
_gtd_ensure_data_dir

# Append project to projects file
echo "$PROJECT_RECORD" >> "$PROJECTS_FILE"

# Parse steps and create sub-tasks
IFS=',' read -ra STEP_ARRAY <<< "$STEPS"

SUB_TASK_IDS=()
for i in "${!STEP_ARRAY[@]}"; do
  STEP_CONTENT=$(echo "${STEP_ARRAY[$i]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  
  # Generate unique ID for sub-task
  SUB_TASK_ID=$(_gtd_generate_id)
  
  # Determine status - first step or specified next-action is active, others are clarifying
  if [ -n "$NEXT_ACTION" ] && [ "$STEP_CONTENT" = "$NEXT_ACTION" ]; then
    STEP_STATUS="$STATUS_ACTIVE"
  elif [ -z "$NEXT_ACTION" ] && [ $i -eq 0 ]; then
    STEP_STATUS="$STATUS_ACTIVE"
  else
    STEP_STATUS="$STATUS_CLARIFYING"
  fi
  
  # Create sub-task record
  SUB_TASK_RECORD=$(jq -n \
    --arg id "$SUB_TASK_ID" \
    --arg content "$STEP_CONTENT" \
    --arg raw_input "$STEP_CONTENT" \
    --argjson created_at "$NOW" \
    --argjson updated_at "$NOW" \
    --arg status "$STEP_STATUS" \
    --arg project_id "$PROJECT_ID" \
    '{
      id: $id,
      content: $content,
      raw_input: $raw_input,
      created_at: $created_at,
      updated_at: $updated_at,
      status: $status,
      project_id: $project_id,
      context: null,
      priority: "medium",
      due_date: null,
      completed_at: null,
      completion_note: null
    }')
  
  # Append sub-task to tasks file
  echo "$SUB_TASK_RECORD" >> "$TASKS_FILE"
  
  SUB_TASK_IDS+=("$SUB_TASK_ID")
done

# Mark original task as completed with note
COMPLETION_NOTE="Decomposed into project '$PROJECT_NAME' with ${#STEP_ARRAY[@]} sub-tasks"

# Update original task to completed (convert JSONL to array, update, then flatten back)
TEMP_FILE=$(mktemp)
jq -s --arg id "$TASK_ID" --arg note "$COMPLETION_NOTE" --argjson now "$NOW" '
  map(if .id == $id then
    .status = "completed" | 
    .completed_at = $now | 
    .completion_note = $note |
    .updated_at = $now
  else
    .
  end) | .[]
' "$TASKS_FILE" > "$TEMP_FILE"
mv "$TEMP_FILE" "$TASKS_FILE"

# Build output
SUB_TASKS_JSON=$(printf '%s\n' "${SUB_TASK_IDS[@]}" | jq -R . | jq -s .)

echo "{
  \"success\": true,
  \"action\": \"project_decomposed\",
  \"original_task_id\": \"$TASK_ID\",
  \"project\": $PROJECT_RECORD,
  \"sub_task_ids\": $SUB_TASKS_JSON,
  \"sub_task_count\": ${#STEP_ARRAY[@]}
}"
