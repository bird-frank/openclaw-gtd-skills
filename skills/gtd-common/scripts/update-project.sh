#!/bin/bash
# update-project.sh - Update a project's fields
# Usage: update-project.sh --id <project_id> [options]
#
# Options:
#   --id <project_id>       Project ID (required)
#   --name <name>          New project name
#   --goal <goal>          New project goal (or "null" to remove)
#   --status <status>       New status (draft, active, archived)
#   --validate              Validate the updated record
#
# Examples:
#   update-project.sh --id proj_sales --status active
#   update-project.sh --id proj_sales --goal "Increase Q2 revenue by 20%"
#   update-project.sh --id proj_sales --name "Sales Pipeline 2024"

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/constants.sh"

# Parse arguments
PROJECT_ID=""
NEW_NAME=""
NEW_GOAL=""
NEW_STATUS=""
VALIDATE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --id)
      PROJECT_ID="$2"
      shift 2
      ;;
    --name)
      NEW_NAME="$2"
      shift 2
      ;;
    --goal)
      NEW_GOAL="$2"
      shift 2
      ;;
    --status)
      NEW_STATUS="$2"
      shift 2
      ;;
    --validate)
      VALIDATE=true
      shift
      ;;
    --help)
      echo "Usage: update-project.sh --id <project_id> [options]"
      echo ""
      echo "Options:"
      echo "  --id <project_id>  Project ID (required)"
      echo "  --name <name>      New project name"
      echo "  --goal <goal>      New project goal"
      echo "  --status <status>  New status"
      echo "  --validate         Validate the updated record"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

# Validate required arguments
if [ -z "$PROJECT_ID" ]; then
  echo '{"error": "Project ID is required"}' >&2
  exit 1
fi

# Check if projects file exists
if [ ! -f "$PROJECTS_FILE" ]; then
  echo '{"error": "No projects found"}' >&2
  exit 2
fi

# Find the project (convert JSONL to array, select, then get first)
PROJECT=$(jq -s "map(select(.id == \"$PROJECT_ID\")) | .[0]" "$PROJECTS_FILE" 2>/dev/null)

if [ -z "$PROJECT" ] || [ "$PROJECT" = "null" ]; then
  echo '{"error": "Project not found"}' >&2
  exit 2
fi

# Validate status if provided
if [ -n "$NEW_STATUS" ] && ! _gtd_is_valid_project_status "$NEW_STATUS"; then
  echo "{\"error\": \"Invalid status: $NEW_STATUS\"}" >&2
  exit 1
fi

# Build update filter
UPDATE_FILTER="."

if [ -n "$NEW_NAME" ]; then
  UPDATE_FILTER="$UPDATE_FILTER | .name = \"$NEW_NAME\""
fi

if [ -n "$NEW_GOAL" ]; then
  if [ "$NEW_GOAL" = "null" ]; then
    UPDATE_FILTER="$UPDATE_FILTER | .goal = null"
  else
    UPDATE_FILTER="$UPDATE_FILTER | .goal = \"$NEW_GOAL\""
  fi
fi

if [ -n "$NEW_STATUS" ]; then
  UPDATE_FILTER="$UPDATE_FILTER | .status = \"$NEW_STATUS\""
fi

# Apply update (convert JSONL to array, update, then flatten back)
TEMP_FILE=$(mktemp)
jq -sc --arg id "$PROJECT_ID" "
  map(if .id == \$id then
    $UPDATE_FILTER
  else
    .
  end) | .[]
" "$PROJECTS_FILE" > "$TEMP_FILE"

# Validate if requested
if [ "$VALIDATE" = true ]; then
  UPDATED_PROJECT=$(jq -s "map(select(.id == \"$PROJECT_ID\")) | .[0]" "$TEMP_FILE" 2>/dev/null)
  if ! bash "$SCRIPT_DIR/validate.sh" project "$UPDATED_PROJECT" > /dev/null 2>&1; then
    rm "$TEMP_FILE"
    echo '{"error": "Validation failed"}' >&2
    exit 1
  fi
fi

# Move temp file to actual file
mv "$TEMP_FILE" "$PROJECTS_FILE"

# Get updated project (convert JSONL to array, select, then get first)
UPDATED_PROJECT=$(jq -s "map(select(.id == \"$PROJECT_ID\")) | .[0]" "$PROJECTS_FILE" 2>/dev/null)

# Output result
echo "{
  \"success\": true,
  \"project\": $UPDATED_PROJECT
}"
