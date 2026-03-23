#!/bin/bash
# create-project.sh - Create a new project with normalized ID
# Usage: create-project.sh --name "Project Name" [--goal "Project goal"] [--id "custom_id"]
#
# Examples:
#   create-project.sh --name "销售跟进"
#   create-project.sh --name "Website Redesign" --goal "Redesign company website"
#   create-project.sh --name "Alpha Project" --id "proj_alpha"

set -e

# Source common constants
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../gtd-common/scripts/constants.sh"

PROJECT_NAME=""
PROJECT_GOAL=""
CUSTOM_ID=""

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --name)
      PROJECT_NAME="$2"
      shift 2
      ;;
    --goal)
      PROJECT_GOAL="$2"
      shift 2
      ;;
    --id)
      CUSTOM_ID="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      echo "Usage: create-project.sh --name \"Project Name\" [--goal \"Project goal\"] [--id \"custom_id\"]" >&2
      exit 1
      ;;
  esac
done

if [ -z "$PROJECT_NAME" ]; then
  echo '{"error": "Project name required"}' >&2
  exit 1
fi

# Ensure data directory exists
_gtd_ensure_data_dir

# Generate normalized name
# 1. Convert to lowercase
# 2. Replace spaces with underscores
# 3. Remove special characters except alphanumeric and underscore
# 4. Truncate to 50 characters
normalize_name() {
  local name="$1"
  # For Chinese/Unicode: keep as-is for now, replace spaces with underscores
  # Convert to lowercase, replace spaces with underscores, remove special chars
  echo "$name" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr -cd 'a-z0-9_\u4e00-\u9fff' | cut -c1-50
}

# Generate project ID
generate_project_id() {
  local normalized="$1"
  
  # If custom ID provided, validate and use it
  if [ -n "$CUSTOM_ID" ]; then
    if [[ "$CUSTOM_ID" =~ ^proj_[a-z0-9_]+$ ]]; then
      echo "$CUSTOM_ID"
      return
    else
      echo '{"error": "Invalid custom ID format. Must match: proj_[a-z0-9_]+"}' >&2
      exit 1
    fi
  fi
  
  # Generate base ID
  local base_id="proj_$normalized"
  
  # Check for conflicts and add suffix if needed
  local counter=2
  local final_id="$base_id"
  
  while [ -f "$PROJECTS_FILE" ] && jq -e "select(.id == \"$final_id\")" "$PROJECTS_FILE" > /dev/null 2>&1; do
    # Extract base without any existing suffix
    if [[ "$base_id" =~ _(2|[3-9]|[0-9]+)$ ]]; then
      base_id="${base_id%_*}"
    fi
    final_id="${base_id}_$counter"
    counter=$((counter + 1))
  done
  
  echo "$final_id"
}

# Main logic
NORMALIZED_NAME=$(normalize_name "$PROJECT_NAME")
PROJECT_ID=$(generate_project_id "$NORMALIZED_NAME")

# Check if project with same name already exists (case-insensitive)
if [ -f "$PROJECTS_FILE" ]; then
  EXISTING=$(jq -r "select(.name | ascii_downcase == \"$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]')\") | .id" "$PROJECTS_FILE" 2>/dev/null | head -1)
  if [ -n "$EXISTING" ] && [ "$EXISTING" != "null" ]; then
    echo "{
  \"error\": \"Project already exists\",
  \"code\": 3,
  \"existing_id\": \"$EXISTING\"
}" >&2
    exit 3
  fi
fi

# Create project record
CREATED_AT=$(_gtd_now)

PROJECT_RECORD="{
  \"id\": \"$PROJECT_ID\",
  \"name\": \"$PROJECT_NAME\",
  \"normalized_name\": \"$NORMALIZED_NAME\",
  \"goal\": $(if [ -n "$PROJECT_GOAL" ]; then echo "\"$PROJECT_GOAL\""; else echo "null"; fi),
  \"created_at\": $CREATED_AT,
  \"status\": \"$PROJECT_STATUS_DRAFT\",
  \"metadata\": {
    \"source_detection\": \"manual\",
    \"user_confirmed\": true
  }
}"

# Validate using gtd-common
if ! bash "$SCRIPT_DIR/../../gtd-common/scripts/validate.sh" project "$PROJECT_RECORD" > /dev/null 2>&1; then
  echo '{"error": "Invalid project record"}' >&2
  exit 1
fi

# Append to projects file
echo "$PROJECT_RECORD" | jq -c . >> "$PROJECTS_FILE"

# Output result
echo "{
  \"success\": true,
  \"project\": $PROJECT_RECORD
}"
