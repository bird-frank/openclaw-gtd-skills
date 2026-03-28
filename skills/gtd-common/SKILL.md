---
name: gtd-common
description: |
  **ALWAYS USE THIS SKILL when working with GTD task data structures, schemas, or validation.**
  This skill provides shared data contracts, constants, and validation utilities for the GTD task management system.
  Use it when: creating task records, validating project data, or ensuring consistency across gtd-capture, gtd-complete, and other GTD skills.
  
  **CRITICAL RULE: NEVER generate shell commands or scripts that directly modify data files.**
  You MUST only invoke the provided scripts to read, write, or modify task/project data.
  
  Key components:
  - Status constants (unprocessed, clarifying, active, waiting, someday, completed)
  - File path constants for tasks.jsonl, projects.jsonl, archive/completed.jsonl
  - Validation scripts to ensure data integrity
  
  **Source this skill's scripts** to access shared constants and validation functions.
---

# GTD Common - Shared Data Contracts

This skill provides the foundational data layer for all GTD skills. It defines the standard schemas, constants, and validation utilities that ensure consistency across the entire GTD system.

---

## Quick Start

### Operating Data via Scripts ONLY

**CRITICAL: You MUST NOT generate shell commands to directly read/write data files.**

Instead, always invoke the provided scripts:

```bash
# Validate data before storage
bash scripts/validate.sh task "$TASK_JSON"

# Query tasks with filters
bash scripts/query-tasks.sh --status active --priority high

# Query projects with filters
bash scripts/query-projects.sh --active-only

# Update task status
bash scripts/update-task.sh --id 123456 --status active

# Update project
bash scripts/update-project.sh --id proj_sales --status active

# Delete task or project
bash scripts/delete-task.sh --id 123456
bash scripts/delete-project.sh --id proj_old

# Source constants for script development
source scripts/constants.sh
```

**Note:** For task creation and completion operations, use the specific skills designed for those purposes (gtd-capture, gtd-complete, etc.).

### Sourcing Constants in Your Scripts

If you are developing new GTD scripts, source the constants at the top:

```bash
#!/bin/bash
source "$(dirname "$0")/../gtd-common/scripts/constants.sh"

# Use constants for script logic and validation
if [ "$status" = "$STATUS_COMPLETED" ]; then
    # Use constants for comparisons and logging
    echo "Task is in status: $STATUS_COMPLETED"
fi

# Query tasks using gtd-common scripts
active_tasks=$(bash "$GTD_COMMON_DIR/scripts/query-tasks.sh" --status active)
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

任务在其生命周期中会经历不同的状态，以下是状态流转的完整描述：

**主要流程（正向推进）：**
1. **unprocessed (新捕获)** → 任务刚被收集到收件箱，尚未处理
2. **clarifying (待理清)** → 需要进一步澄清或分解的任务
3. **active (执行中)** → 已经明确、可以执行的任务
4. **completed (已完成)** → 任务已完成并归档

**分支与回退路径：**
- 从 **unprocessed** 或 **active** 可以进入 **waiting (等待中)** —— 当任务被阻塞，需要等待外部因素时
- 从 **completed** 也可以回到 **waiting** —— 如果已完成的任务需要后续跟进
- 从 **waiting** 可以降级到 **someday (未来可能)** —— 当等待的事项变得不确定或优先级降低时

**状态转换速查：**
| 从状态 | 可转换到 | 触发条件 |
|--------|----------|----------|
| unprocessed | clarifying / active / waiting | 经过理清后决定处理方式 |
| clarifying | active / waiting / someday | 明确任务属性后推进 |
| active | completed / waiting | 任务完成或被阻塞 |
| waiting | active / someday | 等待条件满足或优先级降低 |
| completed | (archived) / waiting | 正常归档或需要跟进 |
| someday | active | 决定开始执行时 |

---

## Data Models

**Note: Do NOT construct JSON records manually.** Always use the provided scripts to create, read, update, or delete tasks and projects.

### Task Status Values

Use these status values when working with tasks through scripts:

| Status | Description | Typical Source |
|--------|-------------|----------------|
| `unprocessed` | Newly captured, needs processing | gtd-capture |
| `clarifying` | Needs more info before actionable | gtd-capture, gtd-clarify |
| `active` | Ready to be worked on | gtd-organize |
| `waiting` | Blocked, waiting for someone/something | gtd-organize |
| `someday` | Might do in the future, not now | gtd-organize |
| `completed` | Done and archived | gtd-complete |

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

These paths are provided for script development purposes only. **You MUST NOT use these paths to directly read or modify data files.**

```bash
# Base directory (can be overridden via environment variable)
GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"

# Main data files - DO NOT ACCESS DIRECTLY
TASKS_FILE="$GTD_DATA_DIR/tasks.jsonl"
PROJECTS_FILE="$GTD_DATA_DIR/projects.jsonl"
COMPLETED_FILE="$GTD_DATA_DIR/archive/completed.jsonl"

# Archive directory
ARCHIVE_DIR="$GTD_DATA_DIR/archive"
```

### For Script Developers Only

If you are developing new GTD scripts (not for AI use), you may source constants.sh:

```bash
#!/bin/bash
source "$(dirname "$0")/../gtd-common/scripts/constants.sh"

# Use these ONLY for:
# - Script configuration and setup
# - Logging and debugging paths
# - Passing to other scripts

# NEVER do this:
# echo "$task_record" >> "$TASKS_FILE"  # ❌ FORBIDDEN
# jq '...' "$TASKS_FILE"                # ❌ FORBIDDEN

# ALWAYS do this:
# bash gtd-capture/scripts/capture.sh "..."  # ✅ CORRECT
# bash gtd-review/scripts/list.sh            # ✅ CORRECT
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

## Best Practices

### For AI Agents (MANDATORY)

1. **NEVER directly modify data files** — You MUST invoke scripts, never use `echo`, `cat`, `jq`, `sed`, or any other command to read/write data files directly
2. **ALWAYS use the provided scripts** — gtd-capture, gtd-complete, gtd-organize, gtd-review, etc.
3. **If a needed operation has no script**, request the creation of a new script rather than attempting direct file manipulation
4. **When in doubt, call a script** — Direct file access is strictly prohibited

### For Script Authors

1. **Source constants.sh** at the start of your scripts
2. **Validate before storing** — run validate.sh on new records
3. **Use status constants** — don't hardcode status strings
4. **Generate IDs consistently** — use nanosecond timestamps
5. **Update `updated_at`** on every modification
6. **Use atomic operations** — write to temp file, then move
7. **Validate on read** — gracefully handle malformed records

### Data Integrity

1. **Never modify completed tasks** — they're archived for a reason
2. **Backup before migration** — keep a copy of old format

### Schema Evolution

When adding new fields:
1. Make them optional (nullable) initially
2. Update the validation scripts
3. Document in this SKILL.md

---

## Script Reference

### Available Scripts in gtd-common

**These are the scripts provided by gtd-common. Use them for validation, querying, and modification:**

| Script | Purpose | Example |
|--------|---------|---------|
| `scripts/validate.sh` | Validate JSON records | `bash scripts/validate.sh task '<json>'` |
| `scripts/query-tasks.sh` | Query tasks with filters | `bash scripts/query-tasks.sh --status active` |
| `scripts/query-projects.sh` | Query projects with filters | `bash scripts/query-projects.sh --active-only` |
| `scripts/update-task.sh` | Update task fields | `bash scripts/update-task.sh --id 123 --status active` |
| `scripts/delete-task.sh` | Delete a task | `bash scripts/delete-task.sh --id 123` |
| `scripts/update-project.sh` | Update project fields | `bash scripts/update-project.sh --id proj_x --status active` |
| `scripts/delete-project.sh` | Delete a project | `bash scripts/delete-project.sh --id proj_x` |
| `scripts/constants.sh` | Source for constants | `source scripts/constants.sh` |

**You MUST NOT:**
- Use `cat`, `echo`, `jq`, `sed` to read/write data files
- Construct JSON records manually to append to files
- Access `$TASKS_FILE`, `$PROJECTS_FILE` directly

**You MUST:**
- Invoke the provided scripts for all data operations
- Pass natural language or simple parameters to scripts
- Let scripts handle all file I/O

### constants.sh (Script Development Only)

Source this file only when developing new scripts:

```bash
source "$(dirname "$0")/../gtd-common/scripts/constants.sh"
```

Provides:
- `$GTD_DATA_DIR` — Base data directory (for logging only)
- `$STATUS_UNPROCESSED`, `$STATUS_CLARIFYING`, etc. — Status constants
- `$PRIORITY_HIGH`, `$PRIORITY_MEDIUM`, `$PRIORITY_LOW` — Priority constants

**DO NOT use file path constants to access data directly.**

### Query Scripts (gtd-common)

These scripts provide centralized, reusable query capabilities for tasks and projects. They can be invoked by any skill or script.

#### query-tasks.sh

Query tasks with flexible filtering and output options.

```bash
# Get active high-priority tasks
bash scripts/query-tasks.sh --status active --priority high

# Get overdue tasks in pretty format
bash scripts/query-tasks.sh --overdue --format pretty

# Search tasks by keywords
bash scripts/query-tasks.sh --query "client meeting" --limit 10

# Get tasks for a specific project
bash scripts/query-tasks.sh --project proj_sales --status active,waiting

# Get tasks due today, sorted by priority
bash scripts/query-tasks.sh --today --sort priority --format pretty

# Count tasks by status
bash scripts/query-tasks.sh --status unprocessed --format count

# Get single task by ID
bash scripts/query-tasks.sh --id 1711077000123456789
```

**Options:**
- `--id <id>` - Get task by exact ID
- `--status <status>` - Filter by status (comma-separated for multiple)
- `--priority <priority>` - Filter by priority (high, medium, low)
- `--project <project_id>` - Filter by project ID
- `--context <context>` - Filter by context tag (e.g., @office)
- `--due-before <date>` - Tasks due before date (ISO 8601)
- `--due-after <date>` - Tasks due after date (ISO 8601)
- `--overdue` - Show overdue tasks only
- `--today` - Tasks due today
- `--week` - Tasks due this week
- `--query <keywords>` - Full-text search
- `--limit <n>` - Limit results
- `--sort <field>` - Sort by: created, updated, due, priority
- `--format <format>` - Output: json, pretty, count

#### query-projects.sh

Query projects with flexible filtering and optional task aggregation.

```bash
# List all active projects
bash scripts/query-projects.sh --active-only

# Get project with task counts
bash scripts/query-projects.sh --id proj_sales --with-tasks

# Search projects by name
bash scripts/query-projects.sh --name "website" --format pretty

# Count active projects
bash scripts/query-projects.sh --active-only --format count

# List project IDs only
bash scripts/query-projects.sh --status active --format ids
```

**Options:**
- `--id <project_id>` - Get project by exact ID
- `--status <status>` - Filter by status (comma-separated)
- `--name <pattern>` - Search by name (fuzzy match)
- `--with-tasks` - Include task counts and task list
- `--limit <n>` - Limit results
- `--sort <field>` - Sort by: created, name, status
- `--format <format>` - Output: json, pretty, count, ids
- `--active-only` - Shortcut for --status active
- `--archived-only` - Shortcut for --status archived

### Modification Scripts (gtd-common)

These scripts provide safe, atomic modifications to tasks and projects. All modifications use temp files for atomic updates and validate data integrity.

#### update-task.sh

Update any field of an existing task.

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

#### delete-task.sh

Delete a task permanently.

```bash
# Delete a task
bash scripts/delete-task.sh --id 1711077000123456789

# Force delete without confirmation
bash scripts/delete-task.sh --id 1711077000123456789 --force
```

**Options:**
- `--id <task_id>` - Task ID to delete (required)
- `--force` - Skip confirmation prompt

#### update-project.sh

Update any field of an existing project.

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

Delete a project permanently.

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
| 1.3 | 2026-03-27 | Added modification scripts: update-task.sh, delete-task.sh, update-project.sh, delete-project.sh |
| 1.2 | 2026-03-27 | Added query scripts: query-tasks.sh and query-projects.sh |
| 1.1 | 2026-03-27 | **CRITICAL UPDATE**: Removed JSON schemas; AI agents MUST use scripts only, never direct file access |
| 1.0 | 2026-03-23 | Initial release with unified storage model |

---

*Part of the GTD Task Management System*  
*Schema Version: 1.1*
