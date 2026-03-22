# P0 Phase Data Design

**Date**: 2026-03-22  
**Topic**: GTD P0 Phase Data Storage Schema  
**Scope**: US-CAP-01 to US-ENG-02 (P0 User Stories)

---

## Overview

P0阶段使用纯`.jsonl`文件存储数据，通过shell脚本和`jq`命令进行查询和操作。不使用Python或数据库，保持最小依赖。

**Data Directory**: `~/.openclaw/workspace/.gtd` (configurable via `GTD_DATA_DIR` env var)

---

## File Structure

```
~/.openclaw/workspace/.gtd/
├── inbox.jsonl              # Raw captured items
├── next_actions.jsonl       # Actionable next steps
├── projects.jsonl           # Multi-step projects
├── waiting_for.jsonl        # Delegated/waiting items
├── someday_maybe.jsonl      # Future ideas
├── contexts.jsonl           # Context definitions
└── archive/
    ├── completed.jsonl      # Completed tasks
    └── deleted.jsonl        # Deleted items
```

---

## Design Principles

1. **One file per GTD list** - Physical separation matches GTD's list concept
2. **Unix timestamps** - Numeric, jq-friendly for queries like "within 7 days"
3. **Nanosecond IDs** - `date +%s%N` provides unique, sortable identifiers
4. **Append-only logs** - .jsonl format supports efficient append operations
5. **Minimal fields** - Only what's needed for P0, no over-engineering

---

## Schema Definitions

### 1. inbox.jsonl

Raw capture from user input. Items here are "unprocessed" in GTD terms.

```json
{
  "id": "1711077000123456789",
  "content": "给客户发提案",
  "raw_input": "明天下午3点提醒我给客户发提案，高优先级",
  "created_at": 1711077000,
  "parsed": {
    "time": "2024-03-23T15:00:00",
    "priority": "high"
  },
  "status": "unprocessed"
}
```

**Fields**:
- `id` (string, required): Nanosecond timestamp
- `content` (string, required): Cleaned task content
- `raw_input` (string, required): Original user input
- `created_at` (number, required): Unix timestamp
- `parsed` (object): NLP parsing results (time, priority, etc.)
- `status` (string, required): `unprocessed` or `clarifying`

---

### 2. next_actions.jsonl

Clarified, actionable tasks ready to execute.

```json
{
  "id": "1711077000123456789",
  "content": "给客户发提案",
  "context": "@电脑",
  "project_id": "1711078000123456790",
  "created_at": 1711077000,
  "clarified_at": 1711080000,
  "due_at": 1711182000,
  "priority": "high",
  "time_estimate": 30,
  "status": "active"
}
```

**Fields**:
- `id` (string, required): Same ID from inbox
- `content` (string, required): Clarified action
- `context` (string): Context tag (@电脑, @电话, etc.)
- `project_id` (string): Associated project ID (nullable)
- `created_at` (number, required): Original creation time
- `clarified_at` (number, required): When clarified
- `due_at` (number): Deadline (optional)
- `priority` (string): `high`, `medium`, or `low`
- `time_estimate` (number): Minutes estimate
- `status` (string, required): `active` or `completed`

---

### 3. projects.jsonl

Multi-step outcomes requiring multiple actions.

```json
{
  "id": "1711078000123456790",
  "name": "销售跟进",
  "goal": "完成Q1销售目标",
  "created_at": 1711078000,
  "status": "active",
  "completed_at": null,
  "next_action_ids": ["1711077000123456789"]
}
```

**Fields**:
- `id` (string, required): Project ID
- `name` (string, required): Project name
- `goal` (string): Project goal/description
- `created_at` (number, required): Creation timestamp
- `status` (string, required): `active`, `completed`, or `someday`
- `completed_at` (number): Completion timestamp
- `next_action_ids` (array): Associated next action IDs

---

### 4. waiting_for.jsonl

Items delegated to others.

```json
{
  "id": "1711079000123456791",
  "content": "等待李四发送合同",
  "waiting_for": "李四",
  "created_at": 1711077000,
  "clarified_at": 1711080000,
  "expected_at": 1711346400,
  "remind_after": 172800,
  "reminded_at": null,
  "project_id": "1711078000123456790",
  "status": "waiting"
}
```

**Fields**:
- `id` (string, required): Item ID
- `content` (string, required): What we're waiting for
- `waiting_for` (string, required): Person we're waiting on
- `created_at` (number, required): Original creation
- `clarified_at` (number, required): When moved to waiting
- `expected_at` (number): When we expect a response
- `remind_after` (number): Seconds before reminding (default: 172800 = 48h)
- `reminded_at` (number): Last reminder sent
- `project_id` (string): Associated project
- `status` (string, required): `waiting` or `completed`

---

### 5. someday_maybe.jsonl

Future ideas not currently actionable.

```json
{
  "id": "1711080000123456792",
  "content": "学习吉他",
  "created_at": 1711077000,
  "category": "兴趣爱好",
  "status": "someday"
}
```

**Fields**:
- `id` (string, required): Item ID
- `content` (string, required): The idea
- `created_at` (number, required): Creation timestamp
- `category` (string): Optional categorization
- `status` (string, required): `someday` or `activated`

---

### 6. contexts.jsonl

Context tag definitions (seeded data).

```json
{"id":"@电脑","name":"电脑","description":"需要在电脑上完成的任务","icon":"💻","created_at":1711076000}
{"id":"@电话","name":"电话","description":"需要打电话的任务","icon":"📞","created_at":1711076000}
{"id":"@办公室","name":"办公室","description":"在办公室完成的任务","icon":"🏢","created_at":1711076000}
{"id":"@外出","name":"外出","description":"外出时完成的任务","icon":"🚗","created_at":1711076000}
{"id":"@任意","name":"任意","description":"不限地点的任务","icon":"📍","created_at":1711076000}
```

**Fields**:
- `id` (string, required): Context identifier (e.g., @电脑)
- `name` (string, required): Human-readable name
- `description` (string): Description
- `icon` (string): Emoji icon
- `created_at` (number, required): Creation timestamp

---

## Data Access Layer (Shell Interface)

Common operations via shell functions:

```bash
# Configuration
GTD_DATA_DIR="${GTD_DATA_DIR:-$HOME/.openclaw/workspace/.gtd}"

# ID Generation
generate_id() { date +%s%N; }

# Timestamp
now() { date +%s; }

# File Operations
append_record() {
  local file="$1"
  local record="$2"
  mkdir -p "$(dirname "$GTD_DATA_DIR/$file")"
  echo "$record" >> "$GTD_DATA_DIR/$file"
}

# Query with jq
query_records() {
  local file="$1"
  local filter="${2:-.}"
  jq -c "$filter" "$GTD_DATA_DIR/$file" 2>/dev/null
}

# Move between lists
move_item() {
  local id="$1"
  local from="$2"
  local to="$3"
  local record=$(query_records "$from" "select(.id == \"$id\")")
  [ -n "$record" ] || return 1
  echo "$record" >> "$GTD_DATA_DIR/$to"
  # Remove from source (requires temporary file)
  jq -c "select(.id != \"$id\")" "$GTD_DATA_DIR/$from" > "$GTD_DATA_DIR/$from.tmp"
  mv "$GTD_DATA_DIR/$from.tmp" "$GTD_DATA_DIR/$from"
}
```

---

## GTD Workflow State Transitions

```
inbox.jsonl
    │
    ├─ 2-minute task? ────────→ Do it immediately
    │
    ├─ Not actionable? ───────→ someday_maybe.jsonl or delete
    │
    ├─ Multi-step? ───────────→ Create project in projects.jsonl
    │                              │
    │                              └─ Add first next action
    │                                  to next_actions.jsonl
    │
    ├─ Delegated? ────────────→ waiting_for.jsonl
    │
    └─ Single action? ────────→ next_actions.jsonl
                                     │
                                     ├─ Complete? → archive/completed.jsonl
                                     └─ Delete?   → archive/deleted.jsonl
```

---

## Query Examples with jq

```bash
# Count inbox items
jq -s 'length' inbox.jsonl

# Get high priority next actions
jq 'select(.priority == "high")' next_actions.jsonl

# Find overdue items
jq "select(.due_at < $(date +%s))" next_actions.jsonl

# Get items by context
jq 'select(.context == "@电话")' next_actions.jsonl

# List active projects
jq 'select(.status == "active")' projects.jsonl

# Find waiting items past reminder time
jq "select(.reminded_at == null and $(date +%s) - .clarified_at > .remind_after)" waiting_for.jsonl
```

---

## Design Decisions

1. **Why .jsonl instead of JSON array?**
   - Append is O(1) vs O(n) for arrays
   - Streaming processing with jq
   - No need to parse entire file for single record

2. **Why physical file separation?**
   - Matches GTD's "list" concept
   - Simpler jq queries (no status filtering)
   - Clear data boundaries

3. **Why Unix timestamps?**
   - Numeric comparison in jq
   - Sortable
   - Timezone-independent

4. **Why nanosecond IDs?**
   - Unique without coordination
   - Time-sortable
   - Simple generation: `date +%s%N`

---

## Future Considerations (P1/P2)

- **Compression**: Archive files may grow large; consider gzip
- **Indexing**: For large datasets, add index files
- **Migration**: Schema versioning for future changes
- **Backup**: Simple tar.gz of directory

---

## Directory Structure

### Project Structure (Git Tracked)

```
gtd/
├── AGENTS.md                           # Global GTD assistant context
│   # GTD 5-step methodology
│   # Decision trees (2-minute rule, project identification)
│   # P0 data schema references
│
├── skills/
│   └── gtd-capture/                    # US-CAP-01: Natural language capture
│       ├── SKILL.md                    # REQUIRED: Skill metadata + usage
│       │   # - name: gtd-capture
│       │   # - description: AI parses natural language, shell handles storage
│       │   # - compatibility: bash, jq, date command
│       │   # - AI responsibilities: NLP parsing, GTD clarification
│       │   # - Script responsibilities: data I/O operations only
│       │
│       ├── scripts/
│       │   ├── append.sh               # [US-CAP-01] Append JSON record to file
│       │   │   # Usage: append.sh <file> <json>
│       │   │   # - Create directory if needed
│       │   │   # - Append JSON line to .jsonl file
│       │   │
│       │   ├── generate-id.sh          # [US-CAP-01] Generate unique ID
│       │   │   # Output: nanosecond timestamp (date +%s%N)
│       │   │
│       │   ├── query.sh                # [US-ENG-01] Query records with jq
│       │   │   # Usage: query.sh <file> <jq_filter>
│       │   │   # - Return matching records
│       │   │
│       │   └── move.sh                 # [US-CLF-01] Move item between lists
│       │       # Usage: move.sh <id> <from_file> <to_file>
│       │       # - Copy item to destination
│       │       # - Remove from source (via jq filter)
│       │
│       └── references/
│           ├── GTD_CAPTURE.md          # GTD capture workflow reference
│           │   # - GTD capture principles
│           │   # - Mind sweep trigger list
│           │   # - Input format examples
│           │
│           └── DATA_SCHEMA.md          # JSON Schema documentation
│               # - All 6 data file schemas
│               # - Field definitions and types
│               # - Example records for each file
│               # - State transition diagrams
│
└── docs/plans/
    └── 2026-03-22-p0-data-design.md    # This document
```

### Runtime Data Directory (Not Git Tracked)

```
~/.openclaw/workspace/.gtd/              # $GTD_DATA_DIR (env configurable)
├── inbox.jsonl                          # Raw captured items
├── next_actions.jsonl                   # Clarified actionable tasks
├── projects.jsonl                       # Multi-step outcomes
├── waiting_for.jsonl                    # Delegated items
├── someday_maybe.jsonl                  # Future ideas
├── contexts.jsonl                       # Context definitions (@电脑, @电话, etc.)
└── archive/
    ├── completed.jsonl                  # Completed tasks
    └── deleted.jsonl                    # Deleted items
```

---

## File Creation Checklist

### Phase 1: Foundation
- [ ] `AGENTS.md` - Global GTD assistant context
- [ ] `skills/gtd-capture/SKILL.md` - Skill definition (AI parsing logic)

### Phase 2: US-CAP-01 Implementation (Minimum)
- [ ] `skills/gtd-capture/scripts/append.sh` - Append record to file (REQUIRED)
- [ ] `skills/gtd-capture/scripts/generate-id.sh` - Generate unique ID (REQUIRED)

### Phase 3: Future US Implementation
- [ ] `skills/gtd-capture/scripts/query.sh` - Query records with jq (US-ENG-01)
- [ ] `skills/gtd-capture/scripts/move.sh` - Move item between lists (US-CLF-01)
- [ ] `skills/gtd-capture/references/GTD_CAPTURE.md` - GTD workflow docs (optional)
- [ ] `skills/gtd-capture/references/DATA_SCHEMA.md` - Schema reference (optional)

### Phase 3: Initialization
- [ ] Setup script or manual init for `~/.openclaw/workspace/.gtd/`
- [ ] Seed `contexts.jsonl` with default contexts (@电脑, @电话, @办公室, @外出, @任意)

---

## SKILL.md Example (for reference)

```markdown
---
name: gtd-capture
description: |
  Capture tasks via natural language into GTD inbox.
  AI parses time expressions (e.g., "明天下午3点"), priority markers ("高优先级"),
  and task content. Shell scripts handle data storage only.
  Use when user wants to capture a task, idea, or input.
compatibility: Requires bash, jq, date. Data stored in $GTD_DATA_DIR.
---

# Task Capture Process

## Step 1: Parse Natural Language (AI Responsibility)

Extract from user input:
- **content**: Clean task description
- **time**: Deadline (ISO 8601 format)
- **priority**: high/medium/low

Supported Chinese time expressions:
- "明天下午3点" → "2024-03-23T15:00:00"
- "下周二" → Next Tuesday
- "3天后" → 3 days from now
- Priority markers: "高优先级", "urgent", "重要" → high

## Step 2: Apply 2-Minute Rule (AI Responsibility)

If task appears completable in 2 minutes:
- Suggest immediate execution
- Ask user: "This looks like a 2-minute task. Do it now?"
- If yes: Guide execution, mark complete immediately
- If no: Continue to storage

## Step 3: Check for Clarification Needs (AI Responsibility)

If input is vague (single word like "网站", "报告"):
- Ask: "What specifically needs to be done?"
- Or: "Is this a project requiring multiple steps?"

## Step 4: Store Data (Call Scripts)

Generate and store record:

```bash
# Get unique ID
id=$(scripts/generate-id.sh)

# Get current timestamp
now=$(date +%s)

# Build JSON (AI constructs this)
record='{
  "id": "'$id'",
  "content": "给客户发提案",
  "raw_input": "明天下午3点给客户发提案，高优先级",
  "created_at": '$now',
  "parsed": {
    "time": "2024-03-23T15:00:00",
    "priority": "high"
  },
  "status": "unprocessed"
}'

# Append to inbox
scripts/append.sh inbox.jsonl "$record"
```

## Step 5: Confirm to User

Show parsed result:
```
✅ 已捕获任务

📋 任务: 给客户发提案
📅 时间: 明天 15:00
⭐ 优先级: 高
📥 状态: 已放入收件箱

这是项目的一部分吗？如果是，请告诉我项目名称。
```

# Error Handling

- If append.sh fails: Inform user, keep data in context for retry
- If time parsing ambiguous: Ask user for clarification
- If data directory missing: Run init first (see references/SETUP.md)

# Examples

User: "明天下午3点提醒我给客户发提案，高优先级"
→ Parse → Store → Confirm

User: "网站"
→ Ask for clarification → Then store

User: "回复张三邮件"
→ Detect 2-minute task → Suggest immediate execution

See [references/DATA_SCHEMA.md](references/DATA_SCHEMA.md) for field details.
See [references/GTD_CAPTURE.md](references/GTD_CAPTURE.md) for GTD methodology.
```

---

**Related**: 
- User Stories: `dev_docs/user_stories.md`
- GTD Research: `reference/gtd-assistant.md`
- Agent Skills Spec: https://agentskills.io/specification
