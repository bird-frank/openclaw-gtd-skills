#!/bin/bash
# constants.sh - Shared constants for GTD skills
# Usage: source this file at the top of your scripts
#
# Example:
#   #!/bin/bash
#   source "$(dirname "$0")/../gtd-common/scripts/constants.sh"
#

# ============================================================================
# Data Directory Paths
# ============================================================================

# Base directory (can be overridden via GTD_DATA_DIR environment variable)
export GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"

# Main data files
export TASKS_FILE="$GTD_DATA_DIR/tasks.jsonl"
export PROJECTS_FILE="$GTD_DATA_DIR/projects.jsonl"
export COMPLETED_FILE="$GTD_DATA_DIR/archive/completed.jsonl"

# Archive directory
export ARCHIVE_DIR="$GTD_DATA_DIR/archive"

# ============================================================================
# Task Status Constants
# ============================================================================

export STATUS_UNPROCESSED="unprocessed"
export STATUS_CLARIFYING="clarifying"
export STATUS_ACTIVE="active"
export STATUS_WAITING="waiting"
export STATUS_SOMEDAY="someday"
export STATUS_COMPLETED="completed"

# Valid status values (for validation)
export VALID_STATUSES=("$STATUS_UNPROCESSED" "$STATUS_CLARIFYING" "$STATUS_ACTIVE" "$STATUS_WAITING" "$STATUS_SOMEDAY" "$STATUS_COMPLETED")

# ============================================================================
# Project Status Constants
# ============================================================================

export PROJECT_STATUS_DRAFT="draft"
export PROJECT_STATUS_ACTIVE="active"
export PROJECT_STATUS_ARCHIVED="archived"

# Valid project status values
export VALID_PROJECT_STATUSES=("$PROJECT_STATUS_DRAFT" "$PROJECT_STATUS_ACTIVE" "$PROJECT_STATUS_ARCHIVED")

# ============================================================================
# Priority Constants
# ============================================================================

export PRIORITY_HIGH="high"
export PRIORITY_MEDIUM="medium"
export PRIORITY_LOW="low"

# Valid priority values
export VALID_PRIORITIES=("$PRIORITY_HIGH" "$PRIORITY_MEDIUM" "$PRIORITY_LOW")

# ============================================================================
# Utility Functions
# ============================================================================

# Check if a value is in an array
# Usage: if _gtd_contains "$value" "${array[@]}"; then ...
_gtd_contains() {
    local value="$1"
    shift
    for item in "$@"; do
        if [[ "$item" == "$value" ]]; then
            return 0
        fi
    done
    return 1
}

# Validate status value
# Usage: if _gtd_is_valid_status "$status"; then ...
_gtd_is_valid_status() {
    _gtd_contains "$1" "${VALID_STATUSES[@]}"
}

# Validate project status value
# Usage: if _gtd_is_valid_project_status "$status"; then ...
_gtd_is_valid_project_status() {
    _gtd_contains "$1" "${VALID_PROJECT_STATUSES[@]}"
}

# Validate priority value
# Usage: if _gtd_is_valid_priority "$priority"; then ...
_gtd_is_valid_priority() {
    _gtd_contains "$1" "${VALID_PRIORITIES[@]}"
}

# Generate a unique ID (nanosecond timestamp)
# Usage: id=$(_gtd_generate_id)
_gtd_generate_id() {
    date +%s%N
}

# Get current Unix timestamp
# Usage: now=$(_gtd_now)
_gtd_now() {
    date +%s
}

# Ensure data directory exists
# Usage: _gtd_ensure_data_dir
_gtd_ensure_data_dir() {
    mkdir -p "$GTD_DATA_DIR" "$ARCHIVE_DIR"
}

# ============================================================================
# Schema Paths (relative to this script's location)
# ============================================================================

# Get the directory where this script is located
_GTD_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_GTD_COMMON_DIR="$(dirname "$_GTD_SCRIPT_DIR")"

# Schema file paths
export TASK_SCHEMA="$_GTD_COMMON_DIR/schemas/task.json"
export PROJECT_SCHEMA="$_GTD_COMMON_DIR/schemas/project.json"

# ============================================================================
# Export indicator
# ============================================================================

export GTD_COMMON_LOADED=1
