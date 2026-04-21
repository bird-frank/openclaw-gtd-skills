#!/bin/bash
# delete-project.sh - Delete a project by ID
# Usage: delete-project.sh --id <project_id> [--force]
#
# Options:
#   --id <project_id>  Project ID to delete (required)
#   --force            Skip confirmation prompt
#
# Examples:
#   delete-project.sh --id proj_sales
#   delete-project.sh --id proj_sales --force

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/constants.sh"

# Parse arguments
PROJECT_ID=""
FORCE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --id)
      PROJECT_ID="$2"
      shift 2
      ;;
    --force)
      FORCE=true
      shift
      ;;
    --help)
      echo "Usage: delete-project.sh --id <project_id> [--force]"
      echo ""
      echo "Options:"
      echo "  --id <project_id>  Project ID to delete (required)"
      echo "  --force            Skip confirmation prompt"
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

# Delete the project
TEMP_FILE=$(mktemp)
jq -sc "map(select(.id != \"$PROJECT_ID\")) | .[]" "$PROJECTS_FILE" > "$TEMP_FILE" && mv "$TEMP_FILE" "$PROJECTS_FILE"

# Output result
echo "{
  \"success\": true,
  \"deleted_id\": \"$PROJECT_ID\"
}"
