---
name: gtd-common
description: |
  **ALWAYS USE THIS SKILL when working with GTD task data structures, schemas, or validation.**
  This skill provides shared data contracts, constants, and validation utilities for the GTD task management system.
  Use it when: creating task records, validating project data, or ensuring consistency across gtd-capture, gtd-complete, and other GTD skills.
  
  Key components:
  - Task and Project JSON schemas for data validation
  - Status constants (unprocessed, clarifying, active, waiting, someday, completed)
  - File path constants for tasks.jsonl, projects.jsonl, archive/completed.jsonl
  - Validation scripts to ensure data integrity
  
  **Source this skill's scripts** to access shared constants and validation functions.
---

# GTD Common - Shared Data Contracts

This skill provides the foundational data layer for all GTD skills. It defines the standard schemas, constants, and validation utilities that ensure consistency across the entire GTD system.

---

## Quick Start

### Sourcing Constants in Your Scripts

```bash
#!/bin/bash
# At the top of any GTD script, source the constants
source "$(dirname "$0")/../gtd-common/scripts/constants.sh"

# Now you can use all constants
record="{\"id\":\"$TASK_ID\",\"status\":\"$STATUS_UNPROCESSED\"}"
```

### Validating a Task Record

```bash
# Validate a task JSON against the schema
bash scripts/validate.sh task "$TASK_JSON"

# Returns: "VALID" or error message
```

---

## Data Architecture

### Single-File Storage Model

All active tasks are stored in a single file with status-based filtering:

```
~/.openclaw/workspace/.gtd/
├── tasks.jsonl           # All active tasks (status != completed)
├── projects.jsonl        # Project definitions
└── archive/
    └── completed.jsonl   # Archived completed tasks
```

**Benefits:**
- Simple querying (one file to read)
- Atomic updates
- Easy backup and migration
- Status transitions don't require file moves

### Task Lifecycle

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ unprocessed │───►│  clarifying │───►│    active   │───►│  completed  │
│   (新捕获)   │    │   (待理清)   │    │   (执行中)   │    │   (已完成)   │
└─────────────┘    └─────────────┘    └─────────────┘    └──────┬──────┘
       │                                                         │
       │                    ┌─────────────┐                      │
       └───────────────────►│   waiting   │◄─────────────────────┘
                            │   (等待中)   │
                            └─────────────┘
                                     │
                                     ▼
                            ┌─────────────┐
                            │   someday   │
                            │   (未来可能) │
                            └─────────────┘
```

---

## Task Schema

### Complete Task Structure

```json
{
  "id": "1711077000123456789",
  "content": "给客户发提案",
  "raw_input": "明天下午3点给客户发提案，高优先级",
  "created_at": 1711077000,
  "updated_at": 1711077000,
  "status": "active",
  "project_id": "proj_xiao_shou_gen_jin",
  "context": "@office",
  "priority": "high",
  "due_date": "2024-03-23T15:00:00",
  "completed_at": null,
  "completion_note": null
}
```

### Field Definitions

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | string | ✅ | Unique identifier (nanosecond timestamp) |
| `content` | string | ✅ | Clean, actionable task description |
| `raw_input` | string | ✅ | Original user input (for reference/debugging) |
| `created_at` | number | ✅ | Unix timestamp (seconds since epoch) |
| `updated_at` | number | ✅ | Last modification timestamp |
| `status` | string | ✅ | Current lifecycle status (see Status Values) |
| `project_id` | string \| null | | Reference to project (normalized format) |
| `context` | string \| null | | GTD context tag (@office, @home, etc.) |
| `priority` | string | | "high", "medium", or "low" (default: "medium") |
| `due_date` | string \| null | | ISO 8601 datetime for deadline |
| `completed_at` | number \| null | | Unix timestamp when completed |
| `completion_note` | string \| null | | Optional note about completion |

### Status Values

| Status | Description | Typical Source |
|--------|-------------|----------------|
| `unprocessed` | Newly captured, needs processing | gtd-capture |
| `clarifying` | Needs more info before actionable | gtd-capture, gtd-clarify |
| `active` | Ready to be worked on | gtd-organize |
| `waiting` | Blocked, waiting for someone/something | gtd-organize |
| `someday` | Might do in the future, not now | gtd-organize |
| `completed` | Done and archived | gtd-complete |

---

## Project Schema

### Complete Project Structure

```json
{
  "id": "proj_xiao_shou_gen_jin",
  "name": "销售跟进",
  "normalized_name": "xiao_shou_gen_jin",
  "goal": "完成Q2销售目标",
  "created_at": 1711077000,
  "status": "active",
  "metadata": {
    "source_detection": "automatic",
    "user_confirmed": true
  }
}
```

### Field Definitions

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | string | ✅ | Project ID (prefixed normalized name) |
| `name` | string | ✅ | Display name (original user input) |
| `normalized_name` | string | ✅ | Normalized version for ID generation |
| `goal` | string \| null | | Brief description of project goal |
| `created_at` | number | ✅ | Unix timestamp when project was created |
| `status` | string | ✅ | "active", "archived", or "draft" |
| `metadata` | object | | Additional project metadata |

### Project Status Values

| Status | Description |
|--------|-------------|
| `draft` | Auto-created from task detection, not yet confirmed |
| `active` | Confirmed active project |
| `archived` | Completed or cancelled project |

---

## Project ID Generation

### Normalization Rules

```
project_id = "proj_" + normalized_name

Rules:
1. Chinese → Pinyin (保留中文或使用拼音，可选)
2. Spaces → underscores
3. Uppercase → lowercase
4. Keep: letters, numbers, underscores
5. Remove: special characters (!@#$%^&* etc.)
6. Truncate: max 50 characters
7. Duplicate handling: add numeric suffix _2, _3, ...
```

### Examples

| User Input | Normalized | Project ID |
|------------|------------|------------|
| "销售跟进" | `xiao_shou_gen_jin` | `proj_xiao_shou_gen_jin` |
| "网站重设计" | `wang_zhan_zhong_she_ji` | `proj_wang_zhan_zhong_she_ji` |
| "Sales Pipeline" | `sales_pipeline` | `proj_sales_pipeline` |
| "API v2 Development" | `api_v2_development` | `proj_api_v2_development` |

### Conflict Resolution

When a normalized name already exists:

```bash
# If "proj_sales_pipeline" exists, try:
# 1. proj_sales_pipeline_2
# 2. proj_sales_pipeline_3
# etc.
```

---

## File Path Constants

### Data Directory Structure

```bash
# Base directory (can be overridden via environment variable)
GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"

# Main data files
TASKS_FILE="$GTD_DATA_DIR/tasks.jsonl"
PROJECTS_FILE="$GTD_DATA_DIR/projects.jsonl"
COMPLETED_FILE="$GTD_DATA_DIR/archive/completed.jsonl"

# Archive directory
ARCHIVE_DIR="$GTD_DATA_DIR/archive"
```

### Using Constants in Scripts

```bash
#!/bin/bash
source "$(dirname "$0")/../gtd-common/scripts/constants.sh"

# Create directory if needed
mkdir -p "$ARCHIVE_DIR"

# Append to tasks file
echo "$task_record" >> "$TASKS_FILE"

# Query active tasks
jq 'select(.status != "completed")' "$TASKS_FILE"
```

---

## Validation

### Task Validation

The `validate.sh` script checks task records against the schema:

```bash
# Validate a task JSON
bash scripts/validate.sh task '{"id":"123","content":"test"}'

# Expected output on success:
# VALID

# Expected output on failure:
# INVALID: Missing required field: created_at
```

### Project Validation

```bash
# Validate a project JSON
bash scripts/validate.sh project '{"id":"proj_test","name":"Test"}'
```

### Validation Rules

**Task Validation:**
- `id` must be non-empty string
- `content` must be non-empty string
- `status` must be one of: unprocessed, clarifying, active, waiting, someday, completed
- `priority` must be one of: high, medium, low (default: medium)
- `created_at` and `updated_at` must be positive numbers

**Project Validation:**
- `id` must start with "proj_"
- `name` must be non-empty string
- `status` must be one of: draft, active, archived

---

## Migration from Legacy Format

### Old Format (gtd-capture v1)

```json
{
  "id": "1711077000123456789",
  "content": "给客户发提案",
  "raw_input": "明天下午3点给客户发提案，高优先级",
  "created_at": 1711077000,
  "parsed": {
    "time": "2024-03-23T15:00:00",
    "priority": "high"
  },
  "status": "unprocessed"
}
```

### New Format (flattened)

```json
{
  "id": "1711077000123456789",
  "content": "给客户发提案",
  "raw_input": "明天下午3点给客户发提案，高优先级",
  "created_at": 1711077000,
  "updated_at": 1711077000,
  "status": "unprocessed",
  "project_id": null,
  "context": null,
  "priority": "high",
  "due_date": "2024-03-23T15:00:00",
  "completed_at": null,
  "completion_note": null
}
```

### Migration Mapping

| Old Path | New Path | Notes |
|----------|----------|-------|
| `parsed.time` | `due_date` | Renamed for clarity |
| `parsed.priority` | `priority` | Moved to top level |
| (none) | `updated_at` | New field for tracking |
| (none) | `project_id` | New field for project association |
| (none) | `context` | New field for GTD context |
| (none) | `completion_note` | New field for completion details |

---

## Best Practices

### For Skill Authors

1. **Always source constants.sh** at the start of your scripts
2. **Validate before storing** — run validate.sh on new records
3. **Use status constants** — don't hardcode status strings
4. **Generate IDs consistently** — use nanosecond timestamps
5. **Update `updated_at`** on every modification

### Data Integrity

1. **Never modify completed tasks** — they're archived for a reason
2. **Use atomic operations** — write to temp file, then move
3. **Validate on read** — gracefully handle malformed records
4. **Backup before migration** — keep a copy of old format

### Schema Evolution

When adding new fields:
1. Make them optional (nullable) initially
2. Update the JSON schema
3. Update validation scripts
4. Document in this SKILL.md

---

## Script Reference

### constants.sh

Source this file to access all shared constants:

```bash
source "$(dirname "$0")/../gtd-common/scripts/constants.sh"
```

Provides:
- `$GTD_DATA_DIR` — Base data directory
- `$TASKS_FILE` — Path to tasks.jsonl
- `$PROJECTS_FILE` — Path to projects.jsonl
- `$COMPLETED_FILE` — Path to archive/completed.jsonl
- `$ARCHIVE_DIR` — Archive directory path
- `$STATUS_UNPROCESSED`, `$STATUS_CLARIFYING`, etc. — Status constants
- `$PRIORITY_HIGH`, `$PRIORITY_MEDIUM`, `$PRIORITY_LOW` — Priority constants

### validate.sh

Validate JSON records against schemas:

```bash
bash scripts/validate.sh <type> <json>

# Types: task, project
# Returns: "VALID" or error message
```

---

## Related Skills

- **gtd-capture** → Creates tasks using these schemas
- **gtd-complete** → Updates task status and archives
- **gtd-clarify** → Transitions tasks through clarification
- **gtd-organize** → Sets project_id, context, and status
- **gtd-review** → Queries and reports on tasks

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2026-03-23 | Initial release with unified storage model |

---

*Part of the GTD Task Management System*  
*Schema Version: 1.0*
