# Query and Modification Scripts Design Document

**Date:** 2026-03-27  
**Author:** GTD System  
**Status:** Implemented  
**Related:** gtd-common skill

---

## Overview

This document describes the design and implementation of centralized query and modification scripts for the GTD (Getting Things Done) task management system. These scripts provide a unified interface for reading and writing task and project data, eliminating the need for direct file access and ensuring consistent semantics across all skills.

## Problem Statement

### Before
- Multiple skills implemented their own ad-hoc query and modification logic
- Patterns were inconsistent between skills
- Skills accessed data files directly using `jq`, `grep`, `sed`, etc.
- No centralized way to filter, sort, format, or modify data
- Validation and error handling varied between implementations
- Risk of data corruption from improper file manipulation

### After
- Centralized scripts in `gtd-common` that all skills can use
- Consistent filtering, sorting, formatting, and modification options
- No direct file access required - all operations go through scripts
- Standardized error handling and output formats
- Atomic operations using temp files prevent data corruption
- Reusable building blocks for complex operations

---

## Design Goals

1. **No Direct File Access**: All data access must go through the provided scripts
2. **Atomic Operations**: All modifications use temp files to prevent corruption
3. **Flexible Operations**: Support common patterns (filter by status, priority, date, etc.)
4. **Multiple Output Formats**: JSON for programmatic use, pretty-print for human readability, count for statistics
5. **Composable**: Scripts can be chained and combined for complex operations
6. **Consistent Interface**: Similar options and behavior across all scripts
7. **Extensible**: Easy to add new features in the future
8. **Validation**: Optional validation to ensure data integrity

---

## Scripts Overview

### Query Scripts

#### query-tasks.sh

**Location:** `skills/gtd-common/scripts/query-tasks.sh`

**Purpose:** Query tasks from `tasks.jsonl` with flexible filtering

**Key Features:**
- Filter by ID, status, priority, project, context
- Date range filtering (before, after, overdue, today, this week)
- Full-text search in task content
- Sorting by created date, updated date, due date, or priority
- Output formats: JSON, pretty-print, count

**Usage Examples:**
```bash
# Get all active high-priority tasks
bash scripts/query-tasks.sh --status active --priority high

# Find overdue tasks
bash scripts/query-tasks.sh --overdue --format pretty

# Search for client-related tasks
bash scripts/query-tasks.sh --query "client" --limit 5

# Get today's tasks sorted by priority
bash scripts/query-tasks.sh --today --sort priority
```

**Options:**
- `--id <id>` - Get task by exact ID
- `--status <status>` - Filter by status (supports comma-separated: `active,waiting`)
- `--priority <priority>` - Filter by priority (high, medium, low)
- `--project <project_id>` - Filter by project ID
- `--context <context>` - Filter by context tag (e.g., @office)
- `--due-before <date>` - Filter tasks due before date (ISO 8601)
- `--due-after <date>` - Filter tasks due after date (ISO 8601)
- `--overdue` - Show overdue tasks only
- `--today` - Show tasks due today
- `--week` - Show tasks due this week
- `--limit <n>` - Limit results to n tasks
- `--sort <field>` - Sort by: created, updated, due, priority
- `--format <format>` - Output format: json, pretty, count
- `--query <keywords>` - Full-text search in content and raw_input

#### query-projects.sh

**Location:** `skills/gtd-common/scripts/query-projects.sh`

**Purpose:** Query projects from `projects.jsonl` with flexible filtering

**Key Features:**
- Filter by ID, status, name pattern
- Include associated task counts and lists
- Shortcuts for common filters (--active-only, --archived-only)
- Sorting by created date, name, or status
- Output formats: JSON, pretty-print, count, IDs only

**Usage Examples:**
```bash
# List all active projects
bash scripts/query-projects.sh --active-only

# Get project details with task statistics
bash scripts/query-projects.sh --id proj_sales --with-tasks

# Search projects by name
bash scripts/query-projects.sh --name "website" --format pretty

# Count active projects
bash scripts/query-projects.sh --active-only --format count
```

**Options:**
- `--id <project_id>` - Get project by exact ID
- `--status <status>` - Filter by status (comma-separated: `draft,active`)
- `--name <pattern>` - Search by name (fuzzy match)
- `--with-tasks` - Include task count and task list for each project
- `--limit <n>` - Limit results to n projects
- `--sort <field>` - Sort by: created, name, status
- `--format <format>` - Output format: json, pretty, count, ids
- `--active-only` - Shortcut for --status active
- `--archived-only` - Shortcut for --status archived

---

### Modification Scripts

#### update-task.sh

**Location:** `skills/gtd-common/scripts/update-task.sh`

**Purpose:** Update any field of an existing task atomically

**Key Features:**
- Update any task field (status, priority, content, project, context, due_date)
- Atomic updates using temp files
- Automatic `updated_at` timestamp refresh
- Optional validation after update
- Support for setting fields to null (removing them)

**Usage Examples:**
```bash
# Change task status
bash scripts/update-task.sh --id 1711077000123456789 --status active

# Update priority and project
bash scripts/update-task.sh --id 1711077000123456789 --priority high --project proj_sales

# Set context and due date
bash scripts/update-task.sh --id 1711077000123456789 --context "@office" --due-date "2024-03-30T15:00:00"

# Update content
bash scripts/update-task.sh --id 1711077000123456789 --content "Updated task description"

# Remove due date (set to null)
bash scripts/update-task.sh --id 1711077000123456789 --due-date null

# Validate after update
bash scripts/update-task.sh --id 1711077000123456789 --status active --validate
```

**Options:**
- `--id <task_id>` - Task ID (required)
- `--status <status>` - New status
- `--priority <priority>` - New priority
- `--content <content>` - New task content
- `--project <project_id>` - New project ID (use "null" to remove)
- `--context <context>` - New context tag (use "null" to remove)
- `--due-date <date>` - New due date in ISO 8601 format (use "null" to remove)
- `--validate` - Validate the updated record

**Implementation Details:**
- Uses `mktemp` to create temporary files for atomic updates
- Builds jq filter dynamically based on provided options
- Always updates `updated_at` timestamp
- Validates status and priority against constants
- Returns JSON with updated task on success

#### delete-task.sh

**Location:** `skills/gtd-common/scripts/delete-task.sh`

**Purpose:** Delete a task permanently

**Key Features:**
- Permanent deletion by ID
- Atomic operation using temp files
- Confirmation prompt (can be skipped with --force)
- Returns success confirmation with deleted ID

**Usage Examples:**
```bash
# Delete a task
bash scripts/delete-task.sh --id 1711077000123456789

# Force delete without confirmation
bash scripts/delete-task.sh --id 1711077000123456789 --force
```

**Options:**
- `--id <task_id>` - Task ID to delete (required)
- `--force` - Skip confirmation prompt

**Warning:** This operation is permanent and cannot be undone. The task is not archived before deletion.

#### update-project.sh

**Location:** `skills/gtd-common/scripts/update-project.sh`

**Purpose:** Update any field of an existing project atomically

**Key Features:**
- Update project name, goal, or status
- Atomic updates using temp files
- Optional validation after update
- Support for removing goal (setting to null)

**Usage Examples:**
```bash
# Activate a project
bash scripts/update-project.sh --id proj_sales --status active

# Update project goal
bash scripts/update-project.sh --id proj_sales --goal "Increase Q2 revenue by 20%"

# Rename a project
bash scripts/update-project.sh --id proj_sales --name "Sales Pipeline 2024"

# Archive a project
bash scripts/update-project.sh --id proj_sales --status archived
```

**Options:**
- `--id <project_id>` - Project ID (required)
- `--name <name>` - New project name
- `--goal <goal>` - New project goal (use "null" to remove)
- `--status <status>` - New status (draft, active, archived)
- `--validate` - Validate the updated record

#### delete-project.sh

**Location:** `skills/gtd-common/scripts/delete-project.sh`

**Purpose:** Delete a project permanently

**Key Features:**
- Permanent deletion by ID
- Atomic operation using temp files
- Confirmation prompt (can be skipped with --force)

**Usage Examples:**
```bash
# Delete a project
bash scripts/delete-project.sh --id proj_old_project

# Force delete without confirmation
bash scripts/delete-project.sh --id proj_old_project --force
```

**Options:**
- `--id <project_id>` - Project ID to delete (required)
- `--force` - Skip confirmation prompt

**Note:** Deleting a project does not delete associated tasks. Tasks will retain their `project_id` reference but will point to a non-existent project. Update tasks first if needed.

---

## Architecture

### Query Building Pattern

Query scripts follow this pattern:

1. **Parse Arguments:** Command-line options are parsed into variables
2. **Validate Inputs:** Basic validation of filter values (e.g., valid status values)
3. **Build jq Filter:** Construct a jq filter pipeline by appending conditions
4. **Apply Sorting:** Add sort operation based on selected field
5. **Apply Limit:** Slice results if limit is specified
6. **Execute:** Run jq with the constructed filter
7. **Format Output:** Transform results based on selected format

### Modification Pattern

Modification scripts follow this atomic pattern:

1. **Parse Arguments:** Extract ID and field values
2. **Validate Required Fields:** Ensure ID is provided
3. **Locate Record:** Find the record in the data file
4. **Validate Values:** Check status/priority against known constants
5. **Build Update Filter:** Construct jq filter for modifications
6. **Apply Update:** Write to temp file first
7. **Optional Validation:** Run validate.sh on result
8. **Atomic Move:** Move temp file to actual file
9. **Return Result:** Output JSON with updated record

### Filter Composition

Filters are composed as a jq pipeline:
```bash
# Start with all records
JQ_FILTER="[.[]]"

# Append each filter condition
if [ -n "$STATUS" ]; then
  JQ_FILTER="$JQ_FILTER | map(select(.status == \"$STATUS\"))"
fi

# Apply sorting
JQ_FILTER="$JQ_FILTER | sort_by(.created_at)"

# Apply limit
JQ_FILTER="$JQ_FILTER | .[0:$LIMIT]"

# Execute
jq "$JQ_FILTER" "$TASKS_FILE"
```

### Atomic Updates

All modification scripts use atomic file operations:

```bash
# Create temp file
TEMP_FILE=$(mktemp)

# Write to temp file
jq "$UPDATE_FILTER" "$TASKS_FILE" > "$TEMP_FILE"

# Validate (optional)
if [ "$VALIDATE" = true ]; then
  # ... validation logic
fi

# Atomic move
mv "$TEMP_FILE" "$TASKS_FILE"
```

This ensures that:
- The original file is never in a partially written state
- If the operation fails, the original data remains intact
- No data corruption can occur from interrupted writes

### Status Constants

All scripts source `constants.sh` to use shared status constants:
- Task statuses: `unprocessed`, `clarifying`, `active`, `waiting`, `someday`, `completed`
- Project statuses: `draft`, `active`, `archived`
- Priorities: `high`, `medium`, `low`

### Date Handling

- **ISO 8601 Format:** All dates are handled in ISO 8601 format (e.g., `2024-03-27T15:00:00`)
- **Relative Dates:** Scripts support relative date filters:
  - `--today` uses current date
  - `--week` calculates current week boundaries
  - `--overdue` compares against current timestamp
- **Cross-Platform:** Uses portable date commands for macOS and Linux

---

## Output Formats

### JSON (Default)

Returns a JSON array of matching records (for queries) or object with success status (for modifications).

**Query Output:**
```json
[
  {
    "id": "1711077000123456789",
    "content": "Review project proposal",
    "status": "active",
    "priority": "high",
    "due_date": "2024-03-27T15:00:00"
  }
]
```

**Modification Output:**
```json
{
  "success": true,
  "task": {
    "id": "1711077000123456789",
    "content": "Updated task",
    "status": "active"
  }
}
```

### Pretty Print

Human-readable format with icons and condensed information.

```
⚡ 🔴 1711077000123456789 | Review project proposal | Due: 2024-03-27T15:00:00
⏳ 🟡 1711077000123456790 | Waiting for feedback | Due: 2024-03-28T10:00:00
```

Icons:
- Status: 📋 (default), ✅ (completed), ⚡ (active), ⏳ (waiting), 📥 (unprocessed), 🤔 (clarifying), 📅 (someday)
- Priority: 🔴 (high), 🟡 (medium), 🟢 (low)

### Count

Returns a single number representing the count of matching records.

```
5
```

### IDs (Projects Only)

Returns a newline-separated list of project IDs.

```
proj_sales
proj_website
proj_api_v2
```

---

## Integration with Other Skills

### For Skill Developers

When building new skills:

```bash
# Source constants for status values
source "$(dirname "$0")/../gtd-common/scripts/constants.sh"

# Query tasks
active_tasks=$(bash ../gtd-common/scripts/query-tasks.sh --status active --format json)

# Query projects with task counts
projects=$(bash ../gtd-common/scripts/query-projects.sh --active-only --with-tasks)

# Update a task
bash ../gtd-common/scripts/update-task.sh --id 123 --status active

# Delete a task
bash ../gtd-common/scripts/delete-task.sh --id 123
```

### For AI Agents

AI agents should invoke these scripts rather than constructing their own operations:

```bash
# CORRECT: Use provided scripts
bash scripts/query-tasks.sh --status active --priority high
bash scripts/update-task.sh --id 123 --status completed

# INCORRECT: Direct file access
jq 'select(.status == "active")' $GTD_DATA_DIR/tasks.jsonl
jq '.status = "completed"' $GTD_DATA_DIR/tasks.jsonl > temp && mv temp $GTD_DATA_DIR/tasks.jsonl
```

---

## Security Considerations

1. **No Direct File Access:** Scripts abstract file paths - callers don't know actual data locations
2. **Input Validation:** Status, priority, and other values are validated against known constants
3. **Safe jq Usage:** All user input is properly escaped before being passed to jq
4. **Atomic Operations:** All modifications use temp files to prevent data corruption
5. **Read vs Write:** Clear separation between read-only queries and modification scripts

---

## Migration Guide

### For Existing Skills

Skills using direct file access should migrate to these scripts:

**Before:**
```bash
# Query (old)
jq -s '[.[] | select(.status == "active")]' "$TASKS_FILE"

# Update (old)
jq '.status = "completed"' "$TASKS_FILE" > temp && mv temp "$TASKS_FILE"
```

**After:**
```bash
# Query (new)
bash ../gtd-common/scripts/query-tasks.sh --status active

# Update (new)
bash ../gtd-common/scripts/update-task.sh --id 123 --status completed
```

### Backward Compatibility

- Existing skills can continue to work during migration
- New skills should use the gtd-common scripts exclusively
- Gradual deprecation of direct file access patterns

---

## Testing

### Unit Tests

Each script option should be tested independently:

```bash
# Query tests
bash scripts/query-tasks.sh --status active | jq '. | length'
bash scripts/query-tasks.sh --priority high | jq '. | length'

# Modification tests
bash scripts/update-task.sh --id 123 --status active
bash scripts/delete-task.sh --id 123 --force
```

### Integration Tests

Test with real data scenarios:

```bash
# Create test data
echo '{"id":"1","content":"Test","status":"active","priority":"high","created_at":1711077000,"updated_at":1711077000}' | bash scripts/append.sh

# Query and verify
result=$(bash scripts/query-tasks.sh --status active --format count)
[ "$result" -eq 1 ] && echo "PASS" || echo "FAIL"

# Update and verify
bash scripts/update-task.sh --id 1 --priority medium
result=$(bash scripts/query-tasks.sh --id 1 | jq -r '.[0].priority')
[ "$result" = "medium" ] && echo "PASS" || echo "FAIL"

# Delete and verify
bash scripts/delete-task.sh --id 1 --force
result=$(bash scripts/query-tasks.sh --id 1 | jq '. | length')
[ "$result" -eq 0 ] && echo "PASS" || echo "FAIL"
```

---

## Conclusion

The query and modification scripts provide a robust, consistent, and extensible interface for accessing and modifying GTD data. By centralizing this logic in `gtd-common`, we ensure:

1. **Consistency:** All skills use the same semantics
2. **Maintainability:** Changes are made in one place
3. **Security:** No direct file access required
4. **Safety:** Atomic operations prevent data corruption
5. **Flexibility:** Rich filtering, formatting, and modification options
6. **Extensibility:** Easy to add new features

These scripts form the foundation for all data operations in the GTD system and should be used by all skills going forward.

---

## References

- [gtd-common SKILL.md](../skills/gtd-common/SKILL.md)
- [Task Schema](../skills/gtd-common/schemas/task.json)
- [Project Schema](../skills/gtd-common/schemas/project.json)
- [GTD Methodology](./gtd.md)
