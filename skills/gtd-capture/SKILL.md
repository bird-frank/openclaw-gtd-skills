---
name: gtd-capture
description: |
  **ALWAYS USE THIS SKILL when the user wants to capture ANYTHING into their GTD inbox.**
  
  **Capture scope includes (but is not limited to):**
  - Tasks and to-dos ("Buy milk", "Call John")
  - Ideas and thoughts ("Idea for a blog post about Python")
  - Commitments and promises ("I promised Sarah I'd review her proposal")
  - Concerns and worries ("Worried about the upcoming deadline")
  - Reference material ("Read this interesting article")
  - Projects (multi-step outcomes) ("Planning the team offsite")
  - Any "stuff" that has your attention
  
  **In GTD, "capture" means getting everything out of your head and into a trusted system.**
  Don't filter during capture — dump everything in the inbox first, clarify later.

  **⚠️ CRITICAL RULE: NEVER directly write to data files.**
  You MUST ONLY use `scripts/append.sh` to append task records to `tasks.jsonl`.
  Direct file access (e.g., `echo`, `cat`, `jq`, `>>`, shell redirection) is STRICTLY FORBIDDEN.
  This ensures data integrity, proper validation, and maintains the single-writer principle.
compatibility: |
  Requires: bash, jq, date command.
  Data stored in: $GTD_DATA_DIR (default: ~/.openclaw/workspace/.gtd)
---

# Task Capture Process

## Overview

This skill implements the **Capture** phase of GTD (Getting Things Done). The goal is to get everything out of your head and into a trusted system as quickly as possible.

**Key Principles:**

- Capture everything that has your attention
- Don't process during capture — just dump it in the inbox
- Use natural language — the AI will parse it
- Apply the 2-minute rule for quick wins

### GTD Principle: Capture Without Judgment

In the Capture phase, **do not actively judge priority or assign context**. Only record information explicitly expressed by the user:

| User Input | Action | Example |
|------------|--------|---------|
| ✅ Explicit deadline mentioned | Record `due_date` | "明天下午3点前完成" → `due_date: "2024-03-23T15:00:00"` |
| ✅ Explicit priority mentioned | Record `priority` | "这是一个高优先级的任务" → `priority: "high"` |
| ✅ Explicit project mentioned | Record `project_id` | "项目Alpha的需求文档" → `project_id: "proj_alpha"` |
| ❌ Actively judge priority | Leave for Organize phase | Don't guess if not explicitly stated |
| ❌ Assign context | Leave for Organize phase | `@office`, `@phone` etc. → set to `null` |

> **Remember:** Context and priority assignment are tasks for the **Organize** phase. In Capture, your job is simply to get everything into the inbox as quickly as possible.

---

## Step 1: Parse Natural Language (AI Responsibility)

Extract structured data from user input:

| Field      | Description            | Example Input → Output                |
| ---------- | ---------------------- | ------------------------------------- |
| `content`  | Clean task description | "给客户发提案" → "给客户发提案"       |
| `time`     | Deadline (ISO 8601)    | "明天下午3点" → "2024-03-23T15:00:00" |
| `priority` | Priority level         | "高优先级" → "high"                   |

### Time Expression Parsing

**Time-of-Day Defaults:**

- "上午" → 09:00
- "中午" → 12:00
- "下午" → 14:00 (if no specific time)
- "晚上" → 18:00 (if no specific time)
- "深夜" → 22:00

**Chinese Time Expressions:**

- "明天下午3点" → Tomorrow at 15:00
- "下周二" → Next Tuesday at 09:00 (default morning)
- "3天后" → 3 days from now at 09:00
- "本周五晚上8点" → This Friday at 20:00
- "大后天上午" → 3 days from now, morning (09:00)
- "这周末" → This Saturday at 10:00
- "下周一早上9点" → Next Monday at 09:00
- "后天中午" → Day after tomorrow at 12:00
- "今天下午4点半" → Today at 16:30
- "月底之前" → Last day of current month
- "下月初" → 1st of next month
- "本周内" → Friday of this week

**English Time Expressions:**

- "tomorrow at 3pm" → Tomorrow at 15:00
- "next Tuesday" → Next Tuesday at 09:00
- "in 3 days" → 3 days from now at 09:00
- "this Friday evening" → This Friday at 18:00
- "tonight" → Today at 20:00
- "end of week" → Friday at 17:00
- "EOD" → Today at 17:00 (End of Day)
- "COB" → Today at 17:00 (Close of Business)

### Priority Markers

Map these to `high`/`medium`/`low`:

**High Priority:**

- "高优先级", "urgent", "重要", "critical", "紧急", " ASAP"
- "!!", "【重要】", "【紧急】"

**Low Priority:**

- "低优先级", "low priority", "不急", "有空再做"
- "【低优先级】"

**Default:** Medium priority (when no marker found)

### Context Recognition (Project vs Action)

Try to detect if task belongs to a known project:

**Project Keywords:**

- Explicit: "项目X的...", "for Project Y", "about the website redesign"
- Implicit: "网站的...", "报告相关", "会议准备"

**Action:**

1. Extract potential project name from context
2. Ask user: "Is this part of the '[project]' project?"
3. If yes, include in confirmation and suggest organizing later

**Example:**

- Input: "项目Alpha的需求文档需要更新"
- Detection: Project = "Alpha"
- Response: "✅ 已捕获任务... 这是 Project Alpha 的一部分。需要我帮你组织到该项目下吗？"

---

## Step 2: Apply 2-Minute Rule (AI Responsibility)

> "If an action will take less than two minutes, it should be done at the moment it is defined." — David Allen

**Detection heuristics:**

- Very short task description (1-3 words)
- Clear, single action ("回复邮件", "打印文件")
- No dependencies or sub-tasks mentioned

**Process:**

1. If task appears completable in 2 minutes:
   - Suggest immediate execution: "This looks like a 2-minute task. Do it now?"
2. If user agrees:
   - Guide them through execution
   - Mark complete immediately by setting `status = "completed"` and `completed_at = current_timestamp` directly in the task record
3. If user declines:
   - Continue to normal storage
   - Suggest: "No problem, I'll capture it for later."

## Step 3: Check for Duplicates (AI Responsibility)

> **⚠️ IMPORTANT: Before storing any task, you MUST check for potential duplicates.**

GTD works best when the inbox contains unique items. Duplicate tasks lead to:
- Wasted time on redundant actions
- Confusion about what was already captured
- Broken "Trusted System" principle

### When to Check

**ALWAYS check for duplicates before Step 4 (Store Data).** This is a mandatory step for every capture.

### How to Check

Use the `query-tasks.sh` script to search existing tasks:

```bash
# Search for similar tasks (fuzzy matching)
bash ../gtd-common/scripts/query-tasks.sh --query "关键词" --format json

# Search for exact match
bash ../gtd-common/scripts/query-tasks.sh --query "完整任务描述" --format json
```

### Duplicate Detection Heuristics

**High Similarity (likely duplicate):**
- Exact match in `content` field
- Same key words with same action (e.g., "买牛奶" vs "买牛奶")
- Same project + same action

**Medium Similarity (possible duplicate):**
- Same key action with different object (e.g., "发邮件给客户" vs "发邮件给供应商")
- Semantic overlap (e.g., "准备会议" vs "安排会议")

### Duplicate Response Options

If potential duplicate found:

```
⚠️ 检测到可能重复的任务：

现有任务: "买牛奶"
创建时间: 2024-03-20 10:30

请选择：

1. 仍然添加（这是一个新任务）
2. 查看现有任务详情
3. 取消此次捕获

直接输入数字 (1-3) 即可 👆
```

**User selects "1":** Proceed with normal capture (user knows it's a new task)
**User selects "2":** Show existing task details, ask "要更新这个任务还是继续添加新的？"
**User selects "3":** Cancel capture, confirm "好的，已取消"

### Exact Match Detection

For exact content match (case-insensitive):

```
⚠️ 似乎已存在完全相同的任务：

现有任务: "买牛奶"
状态: active
创建时间: 2024-03-20

这可能是重复的。你想：

1. 查看现有任务
2. 仍然添加为新任务
3. 取消

直接输入数字 (1-3) 即可 👆
```

### Partial Match Detection

For partial content overlap:

```
📋 找到类似的任务：

现有任务: "买牛奶和面包"
创建时间: 2024-03-20

你提到的是 "买牛奶"，这与现有任务部分重叠。

请选择：

1. 这是一个独立的新任务，继续添加
2. 要更新现有任务（添加牛奶到清单）
3. 取消此次捕获

直接输入数字 (1-3) 即可 👆
```

### Don't Over-Detect

**Be careful NOT to over-detect duplicates:**

- Different people: "联系张三" vs "联系李四" → NOT duplicate
- Different projects: "项目A的需求文档" vs "项目B的需求文档" → NOT duplicate
- Different times: "今天买牛奶" vs "明天买牛奶" → NOT duplicate
- Subset is different: "完成报告" vs "完成报告并发送" → NOT duplicate (different scope)

### Implementation

```bash
# Get the parsed content
CONTENT="给客户发提案"

# Query for similar tasks
EXISTING=$(bash ../gtd-common/scripts/query-tasks.sh --query "$CONTENT" --status "active,unprocessed,clarifying" --format json)

# Check if exact match exists (case-insensitive)
EXACT_MATCH=$(echo "$EXISTING" | jq -r ".[] | select(.content | ascii_downcase == \"$CONTENT\" | ascii_downcase) | .id")

if [ -n "$EXACT_MATCH" ]; then
  # Present duplicate options to user
  echo "Found potential duplicate..."
fi
```

## Step 4: Check for Clarification Needs (AI Responsibility)

**Vague inputs that need clarification:**

- Single words: "网站", "报告", "会议", "项目"
- Ambiguous actions: "处理", "搞定", "弄一下"
- Missing context: "联系他", "准备那个"

### Providing Numbered Options

**ALWAYS present clarification options as numbered choices (1, 2, 3...) so users can simply type a number instead of typing full responses.**

**Format:**

```
🤔 这个输入比较模糊。请选择最符合的选项：

1. [Specific option 1]
2. [Specific option 2]
3. [Specific option 3]
4. [Something else - please describe]

直接输入数字 (1-4) 即可 👆
```

**Rules for creating options:**

1. **3-4 specific options** based on common interpretations
2. **1 catch-all option** ("其他") for edge cases
3. **Be specific** - "更新网站首页" not just "更新网站"
4. **Include likely priorities** if detectable

### Examples by Input Type

**Single Word "网站":**

```
🤔 "网站"比较模糊。请选项最符合的选项：

1. 更新网站首页内容
2. 修复网站bug或技术问题
3. 重新设计网站页面
4. 其他（请描述具体内容）

直接输入数字 (1-4) 即可 👆
```

**Ambiguous Action "处理":**

```
🤔 "处理"这个词比较笼统。请选择：

1. 回复/跟进某个邮件或消息
2. 完成某个文档或报告
3. 联系某个人
4. 其他（请具体说明）

直接输入数字 (1-4) 即可 👆
```

**Missing Context "联系他":**

```
🤔 需要更多上下文。请选择联系目的：

1. 跟进项目进度
2. 确认会议时间
3. 询问某个具体问题
4. 其他（请说明）

直接输入数字 (1-4) 即可 👆

另外，"他"是指谁？请补充姓名或关系。
```

### Processing User Selection

**If user enters a number (1, 2, 3...):**

1. Map number to the corresponding option
2. **Confirm understanding**: "明白了，你是想 [option text]，对吗？"
3. **Ask for any missing details** (time, priority)
4. Store with the clarified content

**If user enters "4" (something else):**

1. Ask: "请描述一下具体需要做什么："
2. Wait for text input
3. May need another round of clarification if still vague

**If user types text instead of number:**

1. Treat as direct clarification
2. Process normally
3. No need to force numbers

### Multi-Step Project Detection

If clarification reveals multiple steps:

```
💡 这听起来可能需要多个步骤（[list steps]）。请选择：

1. 这是一个项目，我需要分解为多个下一步行动
2. 这是单个行动，我已知道要做什么
3. 不确定，先捕获再说

直接输入数字 (1-3) 即可 👆
```

- Option 1: Capture as "clarifying" status, suggest `gtd-clarify` skill
- Option 2: Store as normal "unprocessed" task
- Option 3: Store as "unprocessed", note potential project

## Step 5: Store Data (Call Scripts)

### Storage Process

> **⚠️ MANDATORY: You MUST ONLY use `scripts/append.sh` to write new task records.**
>
> **FORBIDDEN actions (NEVER do these):**
> - Direct file writes: `echo '...' >> tasks.jsonl`
> - Shell redirection: `cat data.json > tasks.jsonl`
> - Direct jq writes: `jq '...' tasks.jsonl`
> - Any other direct file manipulation
>
> **ONLY allowed method:**
> - Call `bash scripts/append.sh "$record"` (CLI argument)
> - Call `echo "$record" | bash scripts/append.sh` (stdin)
>
> Violating this rule will corrupt data and break the GTD system.

Generate and store the record:

```bash
# Get unique ID
id=$(bash scripts/generate-id.sh)

# Get current timestamp
now=$(date +%s)

# Build JSON record (AI constructs this) - FLAT STRUCTURE
record='{
  "id": "'$id'",
  "content": "给客户发提案",
  "raw_input": "明天下午3点给客户发提案，高优先级",
  "created_at": '$now',
  "updated_at": '$now',
  "status": "unprocessed",
  "project_id": null,
  "context": null,
  "priority": "high",
  "due_date": "2024-03-23T15:00:00",
  "completed_at": null,
  "completion_note": null
}'

# Validate before storing (using gtd-common)
if ! bash ../gtd-common/scripts/validate.sh task "$record"; then
  echo "Invalid task record"
  exit 1
fi

# Append to tasks.jsonl (CLI argument)
bash scripts/append.sh "$record"

# Or via stdin (echo pipe)
echo "$record" | bash scripts/append.sh

# Or via stdin (here-document)
bash scripts/append.sh << 'EOF'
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
EOF
```

### Script Reference

**`scripts/generate-id.sh`**

- Generates nanosecond timestamp as unique ID
- Usage: `id=$(bash scripts/generate-id.sh)`
- Output: Unix timestamp with nanoseconds (e.g., `1711077000123456789`)

**`scripts/append.sh [json]`**

- Appends task record to `tasks.jsonl` in $GTD_DATA_DIR
- Creates directory structure if needed
- Usage: `bash scripts/append.sh "$record"` or `echo "$record" | bash scripts/append.sh`
- Returns: "OK" on success
- If `[json]` is omitted, reads JSON from stdin

**`scripts/import.sh <file>`**

- Bulk imports tasks from a text file (one per line)
- Usage: `bash scripts/import.sh tasks.txt`
- Returns: "OK: Imported N tasks"

### Using Scripts Together

**For Capturing Only:**

```bash
# Store a new task (CLI argument)
record='{...}'
bash scripts/append.sh "$record"

# Store a new task (via stdin)
echo '{"id":"123","content":"task","status":"unprocessed"}' | bash scripts/append.sh

# Bulk import from file
cat > tasks.txt << 'EOF'
Buy groceries
Call dentist
Finish report
EOF
bash scripts/import.sh tasks.txt
```

> **Note:** For querying and modifying tasks after capture, refer to other GTD skills (`gtd-common`, `gtd-complete`).

## Step 6: Confirm to User

Always show the parsed result in a clear, friendly format:

```
✅ 已捕获任务

📋 任务: 给客户发提案
📅 时间: 明天 15:00 (2024-03-23)
⭐ 优先级: 高
📥 状态: 已放入收件箱

这是项目的一部分吗？如果是，请告诉我项目名称，我可以帮你组织。
```

**English version:**

```
✅ Task Captured

📋 Task: Send proposal to client
📅 Due: Tomorrow at 15:00 (2024-03-23)
⭐ Priority: High
📥 Status: Added to inbox

Is this part of a project? If so, let me know the project name and I can help organize it.
```

# Error Handling

## Common Error Scenarios

### Storage Errors

| Error Scenario    | Detection                   | Response                                                                                                         |
| ----------------- | --------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `append.sh` fails | Exit code != 0              | "I couldn't save this right now, but here's what I captured: [show data]. Please try again or check disk space." |
| Permission denied | Error contains "Permission" | "I don't have permission to write to $GTD_DATA_DIR. Please check permissions or change GTD_DATA_DIR."            |
| Disk full         | Error contains "No space"   | "The disk appears to be full. Please free up space and I'll retry. Here's your task: [show data]"                |
| Invalid JSON      | `jq` validation fails       | "There was an issue formatting the data. Let me fix that and try again."                                         |

### Time Parsing Errors

| Ambiguous Input          | Clarification Question                              |
| ------------------------ | --------------------------------------------------- |
| "3点" (no AM/PM)         | "上午3点还是下午3点？" / "3 AM or 3 PM?"            |
| "下周" (no specific day) | "下周几呢？周一、周三还是其他？"                    |
| "月底"                   | "本月最后一天吗？" / "Last day of this month?"      |
| "过两天"                 | "是指后天吗？" / "You mean the day after tomorrow?" |

### Script Errors

| Missing Component            | Fallback Action                                                          |
| ---------------------------- | ------------------------------------------------------------------------ |
| `scripts/` directory missing | Inform user and ask them to reinstall skill                              |
| `jq` not installed           | Store raw text temporarily: "jq not found, storing simplified format"    |
| `date` command incompatible  | Use Python fallback: `python3 -c "import time; print(int(time.time()))"` |

### Recovery Strategies

**Retry Logic:**

```bash
# If append.sh fails, retry up to 3 times
for i in 1 2 3; do
    if bash scripts/append.sh "$record"; then
        echo "✅ Task captured successfully"
        break
    else
        echo "⚠️ Attempt $i failed, retrying..."
        sleep 1
    fi
done
```

**Data Preservation on Failure:**
If all retries fail, preserve data in conversation context:

````
I couldn't save to your tasks file right now, but here's your task data:

```json
{"content":"给客户发提案","due_date":"2024-03-23T15:00:00","priority":"high"}
````

Please try again later, or I can remind you to manually add this.

````

### Validation Before Storage

Always validate JSON before calling append.sh:
```bash
# Validate JSON structure using gtd-common
if bash ../gtd-common/scripts/validate.sh task "$record"; then
    bash scripts/append.sh "$record"
else
    echo "Error: Invalid task structure"
    exit 1
fi
````

# Examples

### Example 1: Standard Task Capture

**User:** "明天下午3点提醒我给客户发提案，高优先级"

**AI Action:**

1. Parse → content: "给客户发提案", due_date: "2024-03-23T15:00:00", priority: "high"
2. Check 2-minute rule → No (needs preparation)
3. No clarification needed
4. Store via scripts
5. Confirm to user

### Example 2: Vague Input → Clarification with Numbered Options

**User:** "网站"

**AI Action:**

1. Detect vague input (single word)
2. Present numbered options:

```
🤔 "网站"这个词比较模糊。请选择最符合的选项：

1. 更新网站首页内容
2. 修复网站bug或技术问题
3. 重新设计某个页面
4. 其他（请描述具体内容）

直接输入数字 (1-4) 即可 👆
```

**User:** "1"

**AI Action:** 3. Map selection: "明白了，你是想更新网站首页内容，对吗？" 4. Confirm: "还有截止时间或其他备注吗？" 5. Store with clarified content: "更新网站首页内容"

### Example 3: 2-Minute Task

**User:** "回复张三邮件"

**AI Action:**

1. Parse → content: "回复张三邮件"
2. Check 2-minute rule → Yes (single action, likely quick)
3. Ask: "This looks like a quick 2-minute task. Want to do it now and mark it complete?"
4. If yes → Guide user, mark complete
5. If no → Store as normal task

### Example 4: Multi-step Project Detection with Options

**User:** "准备季度报告"

**AI Action:**

1. Parse → content: "准备季度报告"
2. Detect multi-step nature ("准备" + "报告" implies multiple actions)
3. Present numbered options:

```
💡 "准备季度报告"听起来可能需要多个步骤（收集数据、撰写、审阅）。请选择：

1. 这是一个项目，我需要分解为多个下一步行动
2. 这是单个行动，我已经知道具体要做什么
3. 不确定，先作为单个任务捕获

直接输入数字 (1-3) 即可 👆
```

**User:** "1"

**AI Action:** 4. Store with "clarifying" status 5. Suggest: "好的，我标记为需要澄清的项目。稍后我们可以用 `gtd-clarify` 来分解它。"

**Alternative - User:** "2"

**AI Action:** 4. Ask: "明白了。具体下一步是什么？比如："

- "1. 收集Q3销售数据"
- "2. 整理报告大纲"
- "3. 其他（请描述）"

5. User enters number or text
6. Store as normal "unprocessed" task with clarified next action

### Example 5: No Time/Priority

**User:** "买牛奶"

**AI Action:**

1. Parse → content: "买牛奶"
2. No time detected → null
3. No priority detected → default "medium"
4. Store and confirm (no time shown in confirmation)

### Example 6: Ambiguous Action with Options

**User:** "处理一下那个报告"

**AI Action:**

1. Detect ambiguous action ("处理") and vague reference ("那个")
2. Present numbered options:

```
🤔 "处理"比较笼统。请选择：

1. 审阅/批注报告内容
2. 修改/更新报告内容
3. 提交/发送报告
4. 其他（请具体说明）

直接输入数字 (1-4) 即可 👆

另外，"那个报告"是指哪个？请补充报告名称或类型。
```

**User:** "2"

**AI Action:** 3. Map selection: "明白了，你需要修改报告" 4. Ask: "请补充报告名称："

**User:** "Q4销售报告"

**AI Action:** 5. Store with clarified content: "修改Q4销售报告" 6. Confirm with full context

### Example 7: Project Context Detection with Confirmation

**User:** "项目Alpha的需求文档需要更新"

**AI Action:**

1. Parse → content: "更新需求文档"
2. Detect project context → "Alpha" (from "项目Alpha")
3. Present confirmation options:

```
📁 检测到项目上下文：Alpha

这是 Project Alpha 的一部分吗？

1. 是的，属于 Project Alpha
2. 不是，是其他项目（请说明）
3. 不确定，先不关联项目

直接输入数字 (1-3) 即可 👆
```

**User:** "1"

**AI Action:** 4. Store with project metadata (if schema supports) or note in confirmation 5. Show confirmation:

✅ 已捕获任务

📋 任务: 更新需求文档
📁 项目: Alpha
📅 时间: 无特定时间
⭐ 优先级: 中
📥 状态: 已放入收件箱

需要我帮你组织到 Project Alpha 下吗？

### Example 8: Bulk Import Flow

**User:** "我有几个任务要添加：买牛奶、打电话给牙医、完成报告"

**AI Action:**

1. Detect list pattern (comma-separated or list format)
2. Present options for handling:

```
检测到 3 个任务。请确认导入方式：

1. 全部导入（买牛奶、打电话给牙医、完成报告）
2. 选择性导入（我会逐个询问）
3. 先编辑任务描述再导入

直接输入数字 (1-3) 即可 👆
```

**User:** "1"

**AI Action:** 3. Parse individual tasks:

- "买牛奶" → medium priority
- "打电话给牙医" → high priority (medical)
- "完成报告" → high priority (deadline implied)

4. Store all three tasks
5. Confirm: "✅ 已捕获 3 个任务：[list them]"

# Data Schema

This skill creates task records with the following structure. For the complete schema definition, see `gtd-common` skill.

## Task Record Format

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

### Capture-Relevant Fields

| Field            | Required | Capture Rule                                                              |
| ---------------- | -------- | ------------------------------------------------------------------------- |
| `id`             | Yes      | Generated by script (nanosecond timestamp)                                |
| `content`        | Yes      | Clean task description extracted from user input                          |
| `raw_input`      | Yes      | Original user input (verbatim)                                            |
| `created_at`     | Yes      | Unix timestamp (seconds)                                                  |
| `updated_at`     | Yes      | Same as `created_at`                                                      |
| `status`         | Yes      | Always `"unprocessed"` for new captures                                   |
| `due_date`       | No       | Set ONLY if user explicitly mentions a deadline; otherwise `null`         |
| `priority`       | No       | Set ONLY if user explicitly mentions priority; otherwise default `"medium"` |
| `project_id`     | No       | Set ONLY if user explicitly mentions a project; otherwise `null`          |
| `context`        | No       | Always `null` in Capture phase (assigned during Organize)                 |
| `completed_at`   | No       | Set only for 2-minute tasks completed immediately; otherwise `null`       |
| `completion_note`| No       | Set only for 2-minute tasks; otherwise `null`                             |

> **Note:** Following GTD principles, do not guess priority or assign context during capture. Only set fields when the user explicitly provides the information.

### Data Location

- **Directory:** `$GTD_DATA_DIR` (environment variable, default: `~/.openclaw/workspace/.gtd/`)
- **File:** `tasks.jsonl` — All active tasks

---

# Best Practices

## For AI (When Using This Skill)

1. **🚨 NEVER write to data files directly — ONLY use `scripts/append.sh`**
   - Forbidden: `echo`, `cat`, `jq`, `>>`, shell redirection, any direct file write
   - Required: Always invoke `bash scripts/append.sh "$record"`
   - This is a HARD constraint — no exceptions, ever
2. **Capture first, process later** — Don't get bogged down in organizing during capture
3. **Preserve raw_input** — Always store what the user originally said
4. **Use numbered options for clarification** — ALWAYS present 3-4 specific choices plus "other" option
   - Reduces user typing effort (just "1", "2", "3")
   - Guides user to think specifically
   - Faster resolution than open-ended questions
5. **Suggest 2-minute tasks** — Help users maintain momentum
6. **Be friendly in confirmations** — Use emoji, clear formatting
7. **Handle errors gracefully** — Never lose the user's data

### Clarification Option Guidelines

**DO:**

- ✅ Provide 3-4 specific, actionable options
- ✅ Include a catch-all "other" option (always last)
- ✅ Use clear, descriptive language for each option
- ✅ Add "直接输入数字即可 👆" hint
- ✅ Accept both numbers AND text (be flexible)

**DON'T:**

- ❌ Ask open-ended "What do you mean?"
- ❌ Provide only 1-2 options (not enough coverage)
- ❌ Use vague options like "something else" without "please describe"
- ❌ Require users to type full sentences

## For Users

1. **Dump everything in** — Don't pre-filter during capture
2. **Use natural language** — Don't worry about perfect formatting
3. **Include context** — "Call John" is better as "Call John about project proposal"
4. **Set priorities for urgent items** — Use "高优先级" or "urgent"
5. **Use time expressions** — "明天", "下周" help with scheduling

---

# Related Skills

- **`gtd-common`** → Query and modify tasks/projects
- **`gtd-clarify`** → Process and clarify captured items (next step)
- **`gtd-organize`** → Organize clarified items into projects and contexts
- **`gtd-complete`** → Complete tasks and archive them
- **`gtd-review`** → Weekly review and planning

---
