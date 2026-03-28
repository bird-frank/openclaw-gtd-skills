---
name: gtd-complete
description: |
  **ALWAYS USE THIS SKILL when the user indicates they have completed a task or want to mark something as done.** This includes phrases like "完成了", "搞定了", "做完了", "done", "✅", or "/done" commands. Use this skill to handle task completion, fuzzy matching to find the right task, archiving completed items, and providing immediate positive feedback with project progress updates.

  **Trigger phrases include:** "我完成了...", "搞定了...", "做完了...", "finished the task", "mark as done", "completed", "✅ ...", "/done", "任务完成了", "搞定", "完成第X个任务".

  **Even if the user doesn't explicitly say "complete"**, use this skill when they indicate something is finished or they want to check off an item from their list.
---

# Task Completion and Archival

## Overview

This skill implements the **completion and archival** phase of the GTD (Getting Things Done) workflow. It bridges the gap between finishing work and keeping the system clean and up-to-date.

**Key Principles:**

- **Trust the system**: Immediate confirmation builds confidence
- **Keep lists clean**: Archive completed tasks promptly
- **Maintain context**: Project progress updates keep you oriented
- **Celebrate wins**: Positive feedback reinforces the habit

**When to Use This Skill:**

- User says they finished/completed/did something
- User wants to mark a task as done
- User references completing "that thing" or "the task"
- Any indication of task completion, even vague

---

## Step 1: Recognize Completion Intent

**Recognize these completion patterns:**

| Pattern Type             | Examples                                        |
| ------------------------ | ----------------------------------------------- |
| **Explicit completion**  | "完成了给客户发提案", "搞定了网站设计"          |
| **Casual completion**    | "做完了", "弄好了", "处理完了"                  |
| **Emoji/Shortcut**       | "✅ 回复邮件", "/done 买牛奶"                   |
| **Reference completion** | "那个报告做完了", "第1个完成了"                 |
| **Implicit completion**  | "终于把客户的提案发出去了" (implies completion) |

**Extract the core task description:**

- Remove completion markers: "完成了", "搞定了", "✅", "/done"
- Keep the core noun phrases: "给客户发提案" → "客户" + "提案"
- Note any context references: "那个报告" → will need to resolve from context

---

## Step 2: Find the Task

### 2.1 Build Search Query

Extract keywords from the user's completion statement:

```
Input: "完成了给客户发提案"
Keywords: "客户", "提案"

Input: "搞定了那个报告"
Keywords: "报告" + (check recent context for which report)

Input: "✅ 买牛奶"
Keywords: "买牛奶"
```

### 2.2 Query for Candidate Tasks

Call the atomic script to find matching tasks:

```bash
# Search across all active task lists
bash scripts/find-task.sh --query "客户 提案" --status active --limit 5
```

**Expected output format:**

```json
[
  {
    "id": "1711077000123456789",
    "content": "给客户发提案",
    "status": "active",
    "project_id": "proj_123",
    "priority": "high",
    "due_date": "2024-03-23T15:00:00",
    "score": 0.95
  },
  {
    "id": "1711077000123456790",
    "content": "准备客户会议材料",
    "status": "unprocessed",
    "project_id": null,
    "priority": "medium",
    "due_date": null,
    "score": 0.72
  }
]
```

### 2.3 Determine the Right Task

**If 0 matches found:**

- Ask user for clarification: "我找不到匹配的任务。请告诉我具体任务名称，或者先列出您的待办事项？"

**If 1 match found (score > 0.8):**

- Proceed directly to completion

**If 2-3 matches found:**

- Present options to user for confirmation:

```
🤔 找到了几个可能的任务，请确认是哪个：

1. 给客户发提案 (匹配度: 95%)
2. 准备客户会议材料 (匹配度: 72%)

请回复数字 (1-2) 或任务名称：
```

**If >3 matches or low scores:**

- Show top 3 and ask if they want to see more
- Or suggest being more specific

### 2.4 Handle Context References

When user says "那个", "这个", "刚才的":

1. Check conversation history for recently discussed tasks
2. If found, present as primary candidate
3. If ambiguous, ask for clarification

**Example:**

```
User: "终于搞定了那个报告"
→ Check recent messages for "报告" mentions
→ Found: "完成Q3销售报告" (discussed 3 messages ago)
→ Present: "是指 '完成Q3销售报告' 吗？"
```

---

## Step 3: Execute Completion

### 3.1 Mark Task as Complete

Once the task is identified (or confirmed by user), mark it complete:

```bash
# Mark complete and archive
bash scripts/complete-task.sh \
  --id "1711077000123456789" \
  --archive \
  --note "客户已确认并签署合同"
```

**Parameters:**

- `--id` (required): Task ID
- `--archive` (optional): Move to archive/completed.jsonl
- `--note` (optional): Completion note from user

### 3.2 Handle Batch Completion

If user indicates multiple tasks:

```
User: "完成了第1、2、3个"
→ Previous query showed a numbered list
→ Map numbers to task IDs
→ Execute batch completion

bash scripts/complete-batch.sh \
  --ids "id1,id2,id3" \
  --archive
```

### 3.3 Ask for Completion Note (Optional)

For significant tasks, ask if user wants to add a note:

```
✅ 任务已完成：给客户发提案

要添加完成备注吗？（如实际用时、结果等）
[跳过] [添加备注]
```

---

## Step 4: Project Cascade Update

### 4.1 Check Project Association

After marking complete, check if task belongs to a project:

```bash
# Query project status
bash scripts/get-project-progress.sh --project-id "proj_123"
```

**Expected output:**

```json
{
  "project_id": "proj_123",
  "project_name": "销售跟进",
  "total_tasks": 5,
  "completed_tasks": 3,
  "remaining_tasks": 2,
  "progress_percentage": 60,
  "remaining_task_ids": ["id4", "id5"],
  "next_recommended_task": "跟进客户反馈"
}
```

### 4.2 Generate Project Progress Feedback

**If project has remaining tasks:**

```
📊 项目更新：销售跟进
进度：3/5 完成 (60%)
⏳ 剩余任务：
  • 跟进客户反馈
  • 签订合同

🎯 建议下一步：跟进客户反馈
```

**If project is complete (no remaining tasks):**

```
🎉 项目完成！销售跟进的所有任务都已完成！

要归档这个项目吗？
[归档项目] [保持开放]
```

**If no project association:**

- Skip project section, show general stats

---

## Step 5: Generate Completion Feedback

### 5.1 Immediate Positive Feedback

Provide instant recognition:

```
✅ 任务完成！

📋 给客户发提案
⏱️ 实际用时：45分钟 (预估: 30分钟)
```

### 5.2 Statistics Feedback

Query and display completion statistics:

```bash
bash scripts/get-completion-stats.sh --period today
```

**Display format:**

```
🎉 太棒了！今天已完成 4 个任务
📈 本周累计：12 个任务
🔥 连续完成：3 天
```

### 5.3 Contextual Recommendation

Based on time, context, and remaining tasks, suggest next action:

```
💡 接下来可以：
1. 跟进客户反馈（同属销售跟进项目）
2. 处理收件箱中的新任务（还有3项）
3. 休息5分钟，你已连续工作2小时
```

---

## Complete Example Dialogues

### Example 1: Single Task Completion

```
User: 完成了给客户发提案

AI: ✅ 任务已找到并完成！

    📋 给客户发提案
    ⏱️ 创建时间: 2024-03-20 09:00
    ✅ 完成时间: 2024-03-23 14:30

    📊 项目更新：销售跟进
    进度：3/5 完成 (60%)
    ⏳ 剩余任务：
      • 跟进客户反馈
      • 签订合同

    🎉 今天已完成 4 个任务，继续保持！

    💡 建议下一步：跟进客户反馈
```

### Example 2: Fuzzy Match Multiple Results

```
User: 搞定了报告

AI: 🤔 找到了3个可能的任务：

    1. 完成Q3销售报告 (匹配度: 85%)
    2. 准备周报 (匹配度: 62%)
    3. 审阅团队报告 (匹配度: 45%)

    请回复数字 (1-3)：

User: 1

AI: ✅ 任务完成：完成Q3销售报告

    📊 项目更新...
```

### Example 3: Context Reference

```
User: 做完了

AI: 是指最近讨论的任务吗？

    1. 给客户发提案（刚刚讨论）
    2. 准备周会材料（今天上午）

    请回复数字，或告诉我具体任务：

User: 1

AI: ✅ 任务完成：给客户发提案
    ...
```

### Example 4: Batch Completion

```
User: 显示待办事项

AI: 📋 您的待办事项：
    1. 买牛奶
    2. 回复客户邮件
    3. 预约牙医
    4. 完成项目文档

User: 完成1、2和3

AI: ✅ 已完成3个任务：

    ✓ 买牛奶
    ✓ 回复客户邮件
    ✓ 预约牙医

    🎉 今天已完成6个任务！
    📈 本周累计：15个任务
```

### Example 5: With Completion Note

```
User: 搞定了给客户发提案

AI: ✅ 任务完成：给客户发提案

    要添加完成备注吗？
    [跳过] [添加备注]

User: 客户已确认并签署合同

AI: ✅ 备注已记录！

    📋 给客户发提案
    📝 完成备注：客户已确认并签署合同

    📊 项目更新...
```

---

## Error Handling

### Task Not Found

```
User: 完成了不存在的任务

AI: 🤔 我找不到匹配的任务。

    您最近创建的任务：
    1. 买牛奶
    2. 回复客户邮件
    3. 完成Q3报告

    是要完成其中的某个吗？或者请提供更具体的任务描述。
```

### Already Completed

```
User: 完成了买牛奶

AI: ⚠️ 任务 "买牛奶" 已经标记为完成了。

    完成时间：今天 09:30

    要查看今日完成的所有任务吗？
```

### System Error

```
AI: ❌ 抱歉，标记完成时遇到了问题。

    任务 "给客户发提案" 未能归档。
    错误：无法写入归档文件

    请检查磁盘空间或稍后重试。
    您的任务数据：[显示任务信息]
```

---

## Scripts Reference

### find-task.sh

```bash
bash scripts/find-task.sh \
  --query "关键词" \
  [--status active|completed|all] \
  [--limit N]
```

Returns: JSON array of matching tasks with scores

### complete-task.sh

```bash
bash scripts/complete-task.sh \
  --id "task_id" \
  [--archive] \
  [--note "完成备注"]
```

Returns: Completed task object with project impact

### complete-batch.sh

```bash
bash scripts/complete-batch.sh \
  --ids "id1,id2,id3" \
  [--archive]
```

Returns: Batch completion summary

### get-project-progress.sh

```bash
bash scripts/get-project-progress.sh \
  --project-id "proj_id"
```

Returns: Project progress statistics

### get-completion-stats.sh

```bash
bash scripts/get-completion-stats.sh \
  --period today|week|month \
  [--format json|summary]
```

Returns: Completion statistics for the period

---

## Best Practices

### For AI (When Using This Skill)

1. **Always confirm uncertain matches** — Don't assume, ask the user
2. **Provide immediate feedback** — Users need to know the system received their input
3. **Show project context** — Keep users oriented within their larger goals
4. **Celebrate wins** — Positive reinforcement builds the habit
5. **Suggest next steps** — Reduce decision fatigue by offering recommendations

### Clarification Guidelines

**DO:**

- ✅ Present numbered options when multiple matches exist
- ✅ Use conversation history to resolve "that"/"this" references
- ✅ Ask for completion notes on significant tasks
- ✅ Show project progress when applicable
- ✅ Provide statistics to reinforce the completion habit

**DON'T:**

- ❌ Complete tasks without user confirmation (unless very high confidence)
- ❌ Archive without telling the user where it went
- ❌ Ignore project associations
- ❌ Use overly robotic language — be warm and encouraging

---

## Related Skills

- **gtd-capture** → Use when user wants to ADD new tasks (opposite of completion)
- **gtd-clarify** → Use when task needs to be broken down or better defined
- **gtd-review** → Use for weekly review and planning

---

## Data Flow

```
User Input
    ↓
Intent Recognition (this skill)
    ↓
Task Matching (find-task.sh)
    ↓
User Confirmation (if needed)
    ↓
Mark Complete (complete-task.sh)
    ↓
Archive (archive-task.sh)
    ↓
Project Update (get-project-progress.sh)
    ↓
Statistics (get-completion-stats.sh)
    ↓
Feedback Generation (this skill)
    ↓
User Response
```
