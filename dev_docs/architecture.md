# GTD System Architecture

## Overview

This document describes the architecture of the GTD (Getting Things Done) task management system. The system is built using OpenClaw skills that work together to provide a complete GTD workflow.

---

## Data Storage Architecture

### Single-File Storage Model

All active tasks are stored in a single file (`tasks.jsonl`) with status fields distinguishing their lifecycle stage. This simplifies querying and ensures data consistency.

```
~/.openclaw/workspace/.gtd/
├── tasks.jsonl          # All active tasks (all statuses except completed)
├── projects.jsonl       # Project definitions
└── archive/
    └── completed.jsonl  # Archived completed tasks
```

### Why Single-File Storage?

1. **Simpler Queries**: One file to query for all task operations
2. **Atomic Operations**: Easier to maintain consistency
3. **Status-Based Filtering**: Uses `status` field to distinguish stages
4. **Clear Separation**: Completed tasks are archived to separate file

### Data Files

#### tasks.jsonl

Contains all non-completed tasks with fields:
- `id`: Unique identifier (nanosecond timestamp)
- `content`: Task description
- `raw_input`: Original user input
- `status`: unprocessed | clarifying | active | waiting | someday | completed
- `project_id`: Reference to project (proj_*)
- `context`: GTD context tag (@office, @home, etc.)
- `priority`: high | medium | low
- `due_date`: ISO 8601 datetime
- `created_at`, `updated_at`, `completed_at`: Unix timestamps
- `completion_note`: Optional completion notes

#### projects.jsonl

Contains project definitions:
- `id`: Project ID (proj_* format)
- `name`: Display name
- `normalized_name`: Normalized version for ID generation
- `goal`: Project goal description
- `status`: draft | active | archived
- `created_at`: Unix timestamp
- `metadata`: Additional project info

#### archive/completed.jsonl

Archived completed tasks (same schema as tasks.jsonl with added `archived_at` field).

---

## Skill Architecture

### Skill Responsibilities

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  gtd-capture    │    │   gtd-common    │    │  gtd-complete   │
│                 │    │                 │    │                 │
│ - Capture tasks │◄──►│ - Data schemas  │◄──►│ - Find tasks    │
│ - Create projects│   │ - Constants     │    │ - Complete tasks│
│ - Parse input   │    │ - Validation    │    │ - Archive       │
│                 │    │ - Utilities     │    │ - Stats         │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 ▼
                    ┌─────────────────────┐
                    │   Data Files        │
                    │   (tasks.jsonl,    │
                    │    projects.jsonl)  │
                    └─────────────────────┘
```

### gtd-common (Shared Infrastructure)

**Purpose**: Provide shared data contracts and utilities

**Files**:
- `schemas/task.json`: JSON Schema for task validation
- `schemas/project.json`: JSON Schema for project validation
- `scripts/constants.sh`: Shared constants and utility functions
- `scripts/validate.sh`: JSON Schema validation

**Key Constants**:
```bash
STATUS_UNPROCESSED="unprocessed"
STATUS_CLARIFYING="clarifying"
STATUS_ACTIVE="active"
STATUS_WAITING="waiting"
STATUS_SOMEDAY="someday"
STATUS_COMPLETED="completed"

PROJECT_STATUS_DRAFT="draft"
PROJECT_STATUS_ACTIVE="active"
PROJECT_STATUS_ARCHIVED="archived"
```

### gtd-capture (Task Capture)

**Purpose**: Implement the GTD "Capture" phase

**Responsibilities**:
- Parse natural language input
- Extract time expressions, priorities, contexts
- Create projects with normalized IDs
- Store tasks in tasks.jsonl

**Scripts**:
- `generate-id.sh`: Generate unique task IDs
- `append.sh`: Append JSON records to .jsonl files
- `create-project.sh`: Create projects with normalized IDs
- `query.sh`: Query tasks from inbox
- `import.sh`: Bulk import tasks

**Project ID Normalization**:
```
Input: "销售跟进"
Output: "proj_xiao_shou_gen_jin" (or user-defined: "proj_sales")

Rules:
1. Lowercase
2. Spaces → underscores
3. Remove special characters
4. Max 50 characters
5. Conflict resolution: _2, _3, ...
```

### gtd-complete (Task Completion)

**Purpose**: Implement task completion and archival

**Responsibilities**:
- Find tasks by fuzzy search
- Mark tasks as completed
- Archive completed tasks
- Track project progress
- Generate completion statistics

**Scripts**:
- `find-task.sh`: Fuzzy search in tasks.jsonl
- `complete-task.sh`: Mark task complete (optionally archive)
- `complete-batch.sh`: Batch complete multiple tasks
- `get-project-progress.sh`: Get project statistics
- `get-completion-stats.sh`: Get completion statistics

---

## Data Flow

### Task Capture Flow

```
User Input
    │
    ▼
┌─────────────────┐
│ Natural Language│
│   Parsing       │
└─────────────────┘
    │
    ├──► Extract: content, time, priority
    ├──► Detect: project context
    └──► Apply: 2-minute rule
    │
    ▼
┌─────────────────┐     ┌─────────────────┐
│ Create Project  │────►│ projects.jsonl  │
│   (if needed)   │     │   (draft)       │
└─────────────────┘     └─────────────────┘
    │
    ▼
┌─────────────────┐     ┌─────────────────┐
│   Store Task    │────►│  tasks.jsonl    │
│                 │     │ (unprocessed)   │
└─────────────────┘     └─────────────────┘
```

### Task Completion Flow

```
User: "完成了给客户发提案"
    │
    ▼
┌─────────────────┐
│  Extract Query  │──► Keywords: "客户", "提案"
└─────────────────┘
    │
    ▼
┌─────────────────┐     ┌─────────────────┐
│  Find Task      │────►│  tasks.jsonl    │
│  (fuzzy match)  │     │  (search)       │
└─────────────────┘     └─────────────────┘
    │
    ▼
┌─────────────────┐
│ User Confirm    │──► (if multiple matches)
└─────────────────┘
    │
    ▼
┌─────────────────┐     ┌─────────────────┐
│ Mark Complete   │────►│  tasks.jsonl    │
│                 │     │ status=completed│
└─────────────────┘     └─────────────────┘
    │
    ▼
┌─────────────────┐     ┌─────────────────┐
│ Archive (opt)   │────►│ archive/        │
│                 │     │ completed.jsonl │
└─────────────────┘     └─────────────────┘
    │
    ▼
┌─────────────────┐
│ Project Update  │──► Show progress
└─────────────────┘
```

---

## Status Lifecycle

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ unprocessed │───►│  clarifying │───►│   active    │
│   (new)     │    │  (unclear)  │    │  (ready)    │
└─────────────┘    └─────────────┘    └──────┬──────┘
       │                                     │
       │    ┌─────────────┐                  │
       └───►│   waiting   │◄─────────────────┤
            │  (blocked)  │                  │
            └──────┬──────┘                  │
                   │                         │
       ┌───────────┼─────────────────────────┘
       ▼           ▼
┌─────────────┐    ┌─────────────┐
│   someday   │    │  completed  │───► archive
│  (maybe)    │    │   (done)    │
└─────────────┘    └─────────────┘
```

---

## Testing Strategy

### Unit Tests

Located in `tests/unit/` - test individual scripts in isolation.

### Integration Tests

Located in `tests/integration/test_gtd_flow.sh` - test the complete flow:
1. Create project
2. Capture task
3. Find task
4. Complete task
5. Archive task
6. Batch complete
7. Project progress
8. Completion stats

### Running Tests

```bash
# Run integration tests
bash tests/integration/test_gtd_flow.sh

# Run capture skill tests
bash tests/gtd-capture/test-gtd-capture.sh
```

---

## Extension Points

### Adding New Skills

1. Create skill directory under `skills/`
2. Source `gtd-common/scripts/constants.sh`
3. Use shared schemas for validation
4. Add tests in `tests/`

### Future Skills

- `gtd-clarify`: Process unprocessed items
- `gtd-organize`: Organize into projects/contexts
- `gtd-review`: Weekly review workflow

---

## Configuration

### Environment Variables

- `GTD_DATA_DIR`: Base directory for data files
  - Default: `$HOME/.openclaw/workspace/.gtd`

### File Permissions

Scripts should be executable:
```bash
chmod +x skills/*/scripts/*.sh
```

---

## Migration Notes

### From Multi-File to Single-File Storage

**Before**:
- `inbox.jsonl` - New captures
- `next_actions.jsonl` - Active tasks
- `waiting.jsonl` - Blocked tasks
- `someday.jsonl` - Future tasks

**After**:
- `tasks.jsonl` - All tasks (use `status` field)
- `archive/completed.jsonl` - Completed tasks

**Migration**: Use jq to merge and add status field based on source file.
