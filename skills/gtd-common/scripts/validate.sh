#!/bin/bash
# validate.sh - Validate JSON records against GTD schemas
# Usage: validate.sh <type> <json>
#   type: "task" or "project"
#   json: JSON string to validate
#
# Returns:
#   "VALID" on success
#   Error message on failure
#
# Examples:
#   validate.sh task '{"id":"123","content":"test","status":"active"}'
#   validate.sh project '{"id":"proj_test","name":"Test"}'
#   cat task.json | validate.sh task

set -e

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMON_DIR="$(dirname "$SCRIPT_DIR")"

# Source constants
source "$SCRIPT_DIR/constants.sh"

# Check dependencies
if ! command -v jq &> /dev/null; then
    echo "ERROR: jq is required but not installed" >&2
    exit 1
fi

# ============================================================================
# Validation Functions
# ============================================================================

validate_task() {
    local json="$1"
    local errors=()

    # Check if JSON is valid
    if ! echo "$json" | jq -e . > /dev/null 2>&1; then
        echo "INVALID: Malformed JSON"
        return 1
    fi

    # Required fields
    local required_fields=("id" "content" "raw_input" "created_at" "updated_at" "status")
    for field in "${required_fields[@]}"; do
        if ! echo "$json" | jq -e "has(\"$field\")" > /dev/null 2>&1; then
            errors+=("Missing required field: $field")
        fi
    done

    # If missing required fields, return early
    if [ ${#errors[@]} -gt 0 ]; then
        printf '%s\n' "${errors[@]}" | head -1
        return 1
    fi

    # Validate id (must be non-empty string of digits)
    local id
    id=$(echo "$json" | jq -r '.id // empty')
    if [[ ! "$id" =~ ^[0-9]+$ ]]; then
        errors+=("Invalid id: must be numeric timestamp")
    fi

    # Validate content (must be non-empty)
    local content
    content=$(echo "$json" | jq -r '.content // empty')
    if [[ -z "$content" ]]; then
        errors+=("Invalid content: must be non-empty string")
    fi

    # Validate status
    local status
    status=$(echo "$json" | jq -r '.status // empty')
    if ! _gtd_is_valid_status "$status"; then
        errors+=("Invalid status: '$status' (must be one of: ${VALID_STATUSES[*]})")
    fi

    # Validate priority (if present)
    local priority
    priority=$(echo "$json" | jq -r '.priority // "medium"')
    if ! _gtd_is_valid_priority "$priority"; then
        errors+=("Invalid priority: '$priority' (must be one of: ${VALID_PRIORITIES[*]})")
    fi

    # Validate project_id format (if present and not null)
    local project_id
    project_id=$(echo "$json" | jq -r '.project_id // empty')
    if [[ -n "$project_id" && ! "$project_id" =~ ^proj_[a-z0-9_]+$ ]]; then
        errors+=("Invalid project_id: '$project_id' (must match proj_* pattern)")
    fi

    # Validate timestamps (if present)
    local created_at updated_at completed_at
    created_at=$(echo "$json" | jq -r '.created_at // empty')
    updated_at=$(echo "$json" | jq -r '.updated_at // empty')
    completed_at=$(echo "$json" | jq -r '.completed_at // empty')

    if [[ -n "$created_at" && ! "$created_at" =~ ^[0-9]+$ ]]; then
        errors+=("Invalid created_at: must be numeric timestamp")
    fi

    if [[ -n "$updated_at" && ! "$updated_at" =~ ^[0-9]+$ ]]; then
        errors+=("Invalid updated_at: must be numeric timestamp")
    fi

    if [[ -n "$completed_at" && ! "$completed_at" =~ ^[0-9]+$ ]]; then
        errors+=("Invalid completed_at: must be numeric timestamp")
    fi

    # Return result
    if [ ${#errors[@]} -eq 0 ]; then
        echo "VALID"
        return 0
    else
        printf 'INVALID: %s\n' "${errors[0]}"
        return 1
    fi
}

validate_project() {
    local json="$1"
    local errors=()

    # Check if JSON is valid
    if ! echo "$json" | jq -e . > /dev/null 2>&1; then
        echo "INVALID: Malformed JSON"
        return 1
    fi

    # Required fields
    local required_fields=("id" "name" "normalized_name" "created_at" "status")
    for field in "${required_fields[@]}"; do
        if ! echo "$json" | jq -e "has(\"$field\")" > /dev/null 2>&1; then
            errors+=("Missing required field: $field")
        fi
    done

    # If missing required fields, return early
    if [ ${#errors[@]} -gt 0 ]; then
        printf '%s\n' "${errors[@]}" | head -1
        return 1
    fi

    # Validate id format (must start with proj_)
    local id
    id=$(echo "$json" | jq -r '.id // empty')
    if [[ ! "$id" =~ ^proj_[a-z0-9_]+$ ]]; then
        errors+=("Invalid id: '$id' (must match proj_* pattern)")
    fi

    # Validate name (must be non-empty)
    local name
    name=$(echo "$json" | jq -r '.name // empty')
    if [[ -z "$name" ]]; then
        errors+=("Invalid name: must be non-empty string")
    fi

    # Validate normalized_name (must be non-empty and lowercase with underscores)
    local normalized_name
    normalized_name=$(echo "$json" | jq -r '.normalized_name // empty')
    if [[ ! "$normalized_name" =~ ^[a-z0-9_]+$ ]]; then
        errors+=("Invalid normalized_name: '$normalized_name' (must be lowercase letters, numbers, underscores)")
    fi

    # Validate status
    local status
    status=$(echo "$json" | jq -r '.status // empty')
    if ! _gtd_is_valid_project_status "$status"; then
        errors+=("Invalid status: '$status' (must be one of: ${VALID_PROJECT_STATUSES[*]})")
    fi

    # Return result
    if [ ${#errors[@]} -eq 0 ]; then
        echo "VALID"
        return 0
    else
        printf 'INVALID: %s\n' "${errors[0]}"
        return 1
    fi
}

# ============================================================================
# Main
# ============================================================================

main() {
    local type="$1"
    local json="$2"

    # If no JSON provided as argument, read from stdin
    if [[ -z "$json" && ! -t 0 ]]; then
        json=$(cat)
    fi

    # Validate arguments
    if [[ -z "$type" ]]; then
        echo "ERROR: Usage: validate.sh <type> [json]" >&2
        echo "  type: 'task' or 'project'" >&2
        echo "  json: JSON string (optional, reads from stdin if not provided)" >&2
        exit 1
    fi

    if [[ -z "$json" ]]; then
        echo "ERROR: No JSON provided. Either provide as argument or pipe via stdin." >&2
        exit 1
    fi

    # Route to appropriate validator
    case "$type" in
        task)
            validate_task "$json"
            ;;
        project)
            validate_project "$json"
            ;;
        *)
            echo "ERROR: Unknown type '$type'. Must be 'task' or 'project'." >&2
            exit 1
            ;;
    esac
}

# Run main if script is executed directly (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
