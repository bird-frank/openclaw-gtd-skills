---
name: gtd-clarify-organize
description: |
  **ALWAYS USE THIS SKILL when the user wants to clarify, process, or organize tasks from their GTD inbox.**

  **Trigger phrases include:** "清理收件箱", "处理未整理任务", "inbox zero", "澄清这个任务", "分解项目", 
  "开始每日回顾", "这是什么任务", "整理收件箱", "process inbox", "clarify task", "clarify items",
  "组织任务", "分配情境", "设置优先级", "批量处理任务", "查看项目任务", "按情境查看".

  This skill implements the **Clarify + Organize** phases of GTD (Getting Things Done). It helps users process inbox items 
  by answering "What is this? Is it actionable?" — transforming vague inputs into clear next actions, breaking 
  down multi-step projects, applying the 2-minute rule, handling delegation/deferral, and organizing tasks 
  with context, project association, priority, due dates, and tags.
compatibility: |
  Requires: bash, jq, date command.
  Depends on: gtd-common (for data validation and queries)
  Data stored in: $GTD_DATA_DIR (default: ~/.openclaw/workspace/.gtd)
---

# GTD Clarify + Organize - Processing and Organizing Inbox Items

## Overview

This skill implements the **Clarify + Organize** phases of GTD (Getting Things Done). The goal is to process inbox items and organize them effectively.

**Key Principles:**

- Process inbox items one at a time (not all at once)
- Provide smart defaults to reduce cognitive load
- Support quick numeric shortcuts (1, 2, 3...)
- Apply the 2-minute rule for quick wins
- Transform vague inputs into clear next actions
- Organize tasks with context, projects, priorities, and due dates

**When to Use This Skill:**

- User wants to process their inbox ("清理收件箱", "inbox zero")
- User wants to clarify a specific vague task
- User needs to break down a project into next actions
- User wants to organize tasks (set context, project, priority)
- User wants to batch organize multiple tasks
- During daily/weekly review to process accumulated items

---

## The Clarification + Organization Workflow

For each inbox item, guide the user through these questions IN SEQUENCE:

### Step 1: "What is this?" (Clarify)

Present 4 options for the user to classify the item:

```
📋 任务: "准备季度报告"

这是什么？

1. ✅ 需要采取行动的任务
2. 🗑️ 不需要行动的垃圾/噪音
3. 📚 参考资料
4. 📅 将来可能想做

直接输入数字 (1-4) 即可 👆
```

**Process based on selection:**

| Selection      | Result             | Action                                  |
| -------------- | ------------------ | --------------------------------------- |
| 1 (Actionable) | Continue to Step 1b | Proceed to duplicate check              |
| 2 (Trash)      | Delete task        | Call `clarify-task.sh --delete`         |
| 3 (Reference)  | Move to reference  | Call `clarify-task.sh --to-reference`   |
| 4 (Someday)    | Move to someday    | Call `clarify-task.sh --status someday` |

### Step 1b: "是否有重复或相似任务?" (Clarify - Duplicate Detection)

After confirming the task is actionable, check for similar existing tasks before proceeding:

**Detection approach:**

1. Extract key terms from the task content
2. Search existing active/waiting tasks for similarity
3. Present findings to user

```
🔍 正在检查是否有重复或相似任务...

📋 当前任务: "准备季度报告"

发现以下相似任务：

1. [id1] 准备季度报告会议 (@office, proj_report, 🔥高)
   状态: waiting | 截止: 2024-03-28

2. [id2] Q3销售报告撰写 (@coding, proj_sales, 📋中)
   状态: active | 无截止日期

请选择：
1. ✅ 继续作为新任务
2. 🔄 合并到相似任务 (选择一个)
3. 🗑️ 这确实是重复，删除当前任务
4. 👀 查看详情后决定
```

**If user selects option 2 (Merge):**

```
选择要合并到的任务（输入数字）：
1. [id1] 准备季度报告会议
2. [id2] Q3销售报告撰写
3. ⬅️ 返回

直接输入数字 (1-3) 即可 👆
```

After merging, update the target task or create a link between tasks:

```bash
# Merge tasks - update target task or link them
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --merge-to "existing_task_id" \
  --note "从重复任务合并"

# Or if keeping both but linking
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --linked-tasks "existing_task_id"
```

**If user selects option 4 (View details):**

Show detailed info about similar tasks, then ask again:

```
📋 相似任务详情:

[id1] 准备季度报告会议
━━━━━━━━━━━━━━━━━━━━━━
📝 内容: 准备Q3季度总结会议材料
📍 情境: @office
📁 项目: proj_report
⭐ 优先级: high
📅 截止: 2024-03-28
📊 状态: waiting
🏷️ 标签: 会议,季度总结

与当前任务 "准备季度报告" 的关系:
- 都涉及"季度报告"
- 但一个是"会议材料"，一个是"报告撰写"

请选择：
1. ✅ 继续作为新任务（它们其实是不同的）
2. 🔄 合并到 [id1]
```

**If no duplicates found:**

```
🔍 未发现重复或相似任务。

继续处理这个任务吗？
1. ✅ 是的，继续
2. ⏭️ 跳过，稍后处理
```

**Implementation reference:**

```bash
# Find similar tasks (fuzzy matching on content)
bash scripts/find-similar-tasks.sh \
  --content "准备季度报告" \
  --status "active,waiting" \
  --threshold 0.6

# Output format:
# [
#   {"id": "id1", "content": "...", "similarity": 0.85, "status": "waiting", ...},
#   {"id": "id2", "content": "...", "similarity": 0.72, "status": "active", ...}
# ]
```

**Similarity detection heuristics:**

| Match Type      | Similarity Score | Example                          |
| --------------- | ---------------- | -------------------------------- |
| Exact match     | 1.0              | "准备报告" vs "准备报告"         |
| High similarity | 0.8-0.99         | "准备季度报告" vs "准备Q3报告"   |
| Medium相似度   | 0.5-0.79         | "准备报告" vs "写报告草稿"       |
| Low相似度      | 0.3-0.49         | "准备报告" vs "整理文档"         |

Key terms to search:
- Nouns: "报告", "会议", "邮件", "项目"
- Verbs: "准备", "撰写", "发送", "完成"
- Combinations often indicate duplicates

### Step 2: "Is it actionable?" (Clarify)

If the user selected "Actionable", determine if it's a single step or multi-step:

**Detection heuristics for multi-step projects:**

- Multiple verbs in description ("准备、撰写、审阅")
- Multiple phases mentioned ("先收集数据，再分析")
- Vague description that implies sub-tasks ("处理报告")
- Words like: "项目", "准备", "计划", "组织"

**Ask the user:**

```
💡 这看起来像是一个：

1. 单步行动 — 我可以直接执行
2. 多步骤项目 — 需要分解为多个行动

直接输入数字 (1-2) 即可 👆
```

**If single action:**

- Call `clarify-task.sh --status active`
- Task moves to `active` status
- Continue to Step 3 (Organize)

**If multi-step project:**

- Proceed to Step 2b (Project Decomposition)

### Step 2b: Project Decomposition (Clarify)

When a multi-step project is detected, help the user break it down:

```
📝 检测到项目："准备季度报告"

Evelyn 建议分解为以下下一步行动：

1. 收集Q3销售数据
2. 整理报告大纲
3. 撰写报告初稿
4. 审阅并修改

请确认或调整：
1. [全部确认] — 按建议分解
2. [编辑步骤] — 修改建议的步骤
3. [重新输入] — 我自己来分解
4. [作为单步任务] — 不分解了
```

**Implementation:**

Call `decompose-project.sh` to:

1. Create a project record
2. Create sub-tasks for each next action
3. Update original task to reference the project

```bash
# Example decomposition
bash scripts/decompose-project.sh \
  --task-id "1711077000123456789" \
  --project-name "季度报告准备" \
  --steps "收集Q3销售数据,整理报告大纲,撰写报告初稿,审阅并修改"
```

### Step 3: 2-Minute Rule Check (Clarify)

For single actionable tasks, check if they can be done in 2 minutes:

**2-minute task indicators:**

- Very short description (1-3 words)
- Single clear action ("回复邮件", "打印文件")
- No dependencies or complex decisions

**Ask the user:**

```
⏱️ 这个任务看起来2分钟就能搞定："回复张三邮件"

现在做掉吗？

1. ✅ 是的，现在就做
2. ⏭️ 稍后处理，继续流转

直接输入数字 (1-2) 即可 👆
```

**If user chooses to do it now:**

1. Guide them through execution
2. Call `gtd-complete` skill to mark as done
3. Provide completion feedback

**If user chooses later:**

- Continue with normal workflow (organize phase)

### Step 4: Delegate/Defer Check (Clarify)

For tasks that are actionable but not immediate:

```
🤔 "给客户发提案" 这个任务：

1. 我自己来做 — 设为 active 状态，继续组织
2. 需要他人完成 — 标记为 waiting
3. 特定时间才能做 — 设置 due_date
4. 暂时不想做 — 移入 someday

直接输入数字 (1-4) 即可 👆
```

**If user chooses option 1 (Do it myself):**

- Continue to Step 5 (Organize)

**Delegation:**

```bash
bash scripts/delegate-task.sh \
  --id "1711077000123456789" \
  --to "张三" \
  --follow-up "2024-03-25"
```

**Defer with due date:**

```bash
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --status active \
  --due-date "2024-03-30T15:00:00"
```

---

## Organize Phase

Once a task is clarified as actionable and active, proceed to organize it.

### Step 5: Smart Defaults + One-Shot Confirmation (Organize)

Instead of asking one field at a time, the AI should analyze the task and provide smart defaults for **all organize fields at once**. The user can confirm everything in one step, or choose to modify specific fields.

**Present the suggested organization like this:**

```
📋 任务: 更新网站首页内容

Evelyn 建议如下组织方式：

📍 情境: @coding     （基于"网站/开发"内容智能推荐）
📁 项目: proj_website （基于"网站"内容智能推荐）
⭐ 优先级: 📋 中       （默认）
📅 截止: 无
🏷️ 标签: 无

请选择：
1. ✅ 全部确认，按建议保存
2. ✏️ 修改部分字段
3. ⏭️ 跳过组织，保持现状

直接输入数字 (1-3) 即可 👆
```

**Smart suggestion heuristics:**

| Task Contains | Suggested Context | Suggested Project |
|--------------|-------------------|-------------------|
| "写代码", "开发", "编程" | @coding | proj_gtd (if GTD相关) |
| "买", "超市", "取快递" | @errands | — |
| "邮件", "文档", "PPT" | @computer | — |
| "打电话", "联系", "预约" | @phone | — |
| "家里", "家务", "整理房间" | @home | — |
| "hkms", "HKMS" | @coding | proj_hkms |
| "网站", "web", "homepage" | @coding | proj_website |

**Default values when no strong signal:**
- Priority: `medium`
- Context: `无` (or skip)
- Project: `无` (or skip)
- Due date: `无`
- Tags: `无`

---

#### Option 1: Confirm All

If the user accepts all defaults, apply everything in a single command:

```bash
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --status "active" \
  --context "@coding" \
  --project "proj_website" \
  --priority "medium"
```

Then show the confirmation summary:

```
✅ 任务已整理完成！

📋 任务: 更新网站首页内容
📍 情境: @coding
📁 项目: proj_website
⭐ 优先级: 📋 中
📅 截止: 无
🏷️ 标签: 无
📊 状态: active

继续处理下一个任务吗？
```

---

#### Option 2: Modify Specific Fields

If the user wants to adjust fields, ask which ones to modify:

```
要修改哪些字段？（输入数字，可多选，用逗号分隔）

1. 📍 情境 — 当前: @coding
2. 📁 项目 — 当前: proj_website
3. ⭐ 优先级 — 当前: 中
4. 📅 截止日期 — 当前: 无
5. 🏷️ 标签 — 当前: 无

输入数字（如 1,3）或直接输入字段名称 👆
```

Then present the specific options for each selected field. The user can either pick a numbered option **or directly type the desired value**. After all modifications are collected, apply everything in a single `clarify-task.sh` call.

**Field-specific option references:**

**Context options:**
```
📍 选择情境（输入数字，或直接输入如 @home）：
1. @office — 办公室/工作时
2. @home — 在家
3. @coding — 编码/开发
4. @weekend — 周末/休闲
5. @phone — 电话/通讯
6. @computer — 电脑工作
7. @errands — 外出/ errands
8. ⏭️ 不分配情境
```

**Project options:**
```
📁 关联到项目（输入数字，或直接输入项目ID如 proj_x）：
1. 📂 proj_hkms — HKMS 项目
2. 📂 proj_gtd — GTD 工具开发
3. 📂 proj_website — 网站重构
4. ➕ 创建新项目（直接输入新项目名称）
5. ⏭️ 暂不关联
```

**Priority options:**
```
⭐ 设置优先级（输入数字，或直接输入 high / medium / low）：
1. 🔥 高 — 重要且紧急
2. 📋 中 — 一般任务
3. ⬇️ 低 — 有空再做
```

**Due date options:**
```
📅 设置截止日期（输入数字，或直接输入日期如 2024-03-30 或"明天"）：
1. 📆 今天
2. 📆 明天
3. 📆 本周五
4. 📆 下周
5. 📆 自定义日期
6. ⏭️ 无截止日期
```

**Tags options:**
```
🏷️ 添加标签（输入数字，或直接输入标签如 "客户,调研"）：
1. 重要客户
2. 紧急
3. 需要研究
4. 自定义标签
5. ⏭️ 跳过
```

---

#### Option 3: Skip Organization

If the user skips, the task remains `active` without context, project, or other organize fields. Continue to the next task or end the session.

### Implementation Reference

```bash
# One-shot update with all organize fields
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --status "active" \
  --context "@coding" \
  --project "proj_website" \
  --priority "high" \
  --due-date "2024-03-30T15:00:00"

# Individual scripts (for batch or specific updates)
bash scripts/organize-context.sh \
  --task-id "1711077000123456789" \
  --context "@coding"

bash scripts/organize-project.sh \
  --task-id "1711077000123456789" \
  --project-id "proj_hkms"

bash scripts/organize-priority.sh \
  --task-id "1711077000123456789" \
  --priority "high"

bash scripts/organize-due-date.sh \
  --task-id "1711077000123456789" \
  --date "2024-03-30"

bash scripts/organize-tags.sh \
  --task-id "1711077000123456789" \
  --add "重要客户,紧急"
```

---

## Batch Processing (Organize)

For organizing multiple tasks at once:

### Batch Context Assignment

```
📦 批量处理 5 个任务

为以下任务统一分配情境：
- [1] 买牛奶
- [2] 回复邮件
- [3] 整理书桌
...

选择情境：
1. @home
2. @office
3. @computer
4. 其他

直接输入数字 (1-4) 即可 👆
```

**Implementation:**

```bash
# Batch assign context
bash scripts/organize-batch.sh \
  --action "set-context" \
  --context "@home" \
  --task-ids "id1,id2,id3"
```

### Batch Project Association

```
📦 批量关联项目

以下任务关联到 proj_hkms：
- [1] 研究CAD转换
- [2] 调查提示词问题
...

确认？
1. ✅ 确认关联
2. ❌ 取消
```

**Implementation:**

```bash
# Batch assign project
bash scripts/organize-batch.sh \
  --action "set-project" \
  --project-id "proj_hkms" \
  --task-ids "id1,id2,id3"
```

### Batch Priority Setting

```bash
# Batch set priority
bash scripts/organize-batch.sh \
  --action "set-priority" \
  --priority "high" \
  --task-ids "id1,id2,id3"
```

---

## List Management (Organize)

View organized tasks by different dimensions:

### View by Context

```
📍 @coding 任务列表：

🔥 高优先级:
  1. [id] 开发 gtd-organize 技能 (due: 2024-03-25)
  2. [id] 研究CAD转换 (due: 2024-03-30)

📋 中优先级:
  3. [id] 重构代码 (no due date)

⬇️ 低优先级:
  4. [id] 学习新技术 (no due date)
```

**Implementation:**

```bash
# List tasks by context
bash scripts/organize-list.sh \
  --by-context "@coding" \
  --status "active"

# List all contexts
bash scripts/organize-list.sh \
  --list-contexts
```

### View by Project

```
📁 proj_hkms 任务列表：

进行中:
  1. [id] 研究CAD转换 (@coding, 🔥)
  2. [id] 调查提示词问题 (@office, 📋)

已完成:
  3. [id] 项目启动会议 (✅ 2024-03-20)
```

**Implementation:**

```bash
# List tasks by project
bash scripts/organize-list.sh \
  --by-project "proj_hkms" \
  --status "active"

# List all projects
bash scripts/organize-list.sh \
  --list-projects
```

### View by Priority

```
🔥 高优先级任务：

@coding:
  1. [id] 开发 gtd-organize 技能 (proj: gtd, due: 2024-03-25)

@office:
  2. [id] 准备季度报告 (proj: report, due: 2024-03-28)
```

**Implementation:**

```bash
# List tasks by priority
bash scripts/organize-list.sh \
  --by-priority "high" \
  --status "active"
```

---

## Batch Inbox Processing

For "清理收件箱" or "inbox zero" commands:

### Step 1: Check Inbox Count

```bash
# Query unprocessed tasks
bash scripts/query-inbox.sh --count
```

**If empty:**

```
🎉 收件箱已清空！没有待澄清的任务。
```

**If has items:**

```
📥 收件箱有 5 个待澄清任务，开始处理吗？

1. ✅ 开始逐个处理
2. 📋 先列出所有任务
3. ⏭️ 稍后处理
```

### Step 2: Process Sequentially

Process items one by one, showing progress:

```
📥 处理中 (1/5)
━━━━━━━━━━ 20%

📋 任务: "网站"

这是什么？
1. 需要采取行动
2. 垃圾/噪音
3. 参考资料
4. 将来可能想做
```

**After each task:**

- Show completion confirmation
- Ask to continue or pause
- Save progress if user wants to stop

---

## Single Task Clarification + Organization

For "澄清这个任务" commands with specific task reference:

### Direct Clarification Flow

```
用户: 澄清 "网站" 这个任务

AI: 🤔 "网站" 这个词比较模糊。请选择最符合的选项：

    1. 更新网站首页内容
    2. 修复网站bug或技术问题
    3. 重新设计网站页面
    4. 其他（请描述具体内容）

    直接输入数字 (1-4) 即可 👆

用户: 1

AI: 明白了，你是想"更新网站首页内容"。

这是一个：
1. 单步行动
2. 多步骤项目

用户: 1

AI: 📍 为这个任务分配情境：
1. @office
2. @coding
3. @computer
...

用户: 2

AI: 📁 关联到项目：
1. proj_website
2. 暂不关联
...

用户: 1

AI: ⭐ 设置优先级：
1. 🔥 高
2. 📋 中
3. ⬇️ 低

用户: 1

AI: ✅ 任务已整理完成！

📋 原任务: "网站"
🔄 澄清为: "更新网站首页内容"
📍 情境: @coding
📁 项目: proj_website
⭐ 优先级: 🔥 高
📊 状态: active

继续处理下一个吗？
```

---

## Scripts Reference

### Clarify Scripts

#### query-inbox.sh

Query unprocessed tasks from the inbox.

```bash
# Get count of unprocessed tasks
bash scripts/query-inbox.sh --count

# Get list of unprocessed tasks
bash scripts/query-inbox.sh --format json
bash scripts/query-inbox.sh --format pretty

# Get specific unprocessed task by ID
bash scripts/query-inbox.sh --id <task_id>
```

**Returns:** JSON array of unprocessed tasks or count

#### clarify-task.sh

Main script for task clarification and status transitions.

```bash
# Update task status
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --status "active"

# Update task with clarification and organize fields
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --content "更新后的任务描述" \
  --status "active" \
  --context "@coding" \
  --project "proj_hkms" \
  --priority "high" \
  --due-date "2024-03-30T15:00:00"

# Move to someday
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --status "someday"

# Move to reference (external storage)
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --to-reference

# Delete task
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --delete
```

**Options:**

- `--id <task_id>` - Task ID (required)
- `--status <status>` - New status (active, waiting, someday, reference)
- `--content <content>` - Updated task content
- `--project <project_id>` - Associate with project (or "null" to remove)
- `--context <context>` - Set context tag (or "null" to remove)
- `--due-date <date>` - Set due date (ISO 8601, or "null" to remove)
- `--priority <priority>` - Set priority (high, medium, low)
- `--tags <tags>` - Set tags (comma-separated, or "null" to remove)
- `--to-reference` - Move to reference storage
- `--delete` - Delete the task

#### decompose-project.sh

Break down a project into sub-tasks.

```bash
# Basic decomposition
bash scripts/decompose-project.sh \
  --task-id "1711077000123456789" \
  --project-name "季度报告准备" \
  --steps "收集数据,整理大纲,撰写初稿,审阅修改"

# With explicit next action
bash scripts/decompose-project.sh \
  --task-id "1711077000123456789" \
  --project-name "网站重设计" \
  --steps "调研竞品,画线框图,设计视觉稿,开发页面,测试上线" \
  --next-action "调研竞品"
```

**Options:**

- `--task-id <id>` - Original task ID (required)
- `--project-name <name>` - Project name (required)
- `--steps <steps>` - Comma-separated list of steps (required)
- `--next-action <step>` - Which step is the next action (optional, defaults to first)

#### delegate-task.sh

Handle task delegation.

```bash
# Delegate task
bash scripts/delegate-task.sh \
  --id "1711077000123456789" \
  --to "张三" \
  --follow-up "2024-03-25" \
  --note "等待客户反馈"
```

**Options:**

- `--id <task_id>` - Task ID (required)
- `--to <person>` - Person delegated to (required)
- `--follow-up <date>` - Follow-up date (ISO 8601, optional)
- `--note <note>` - Delegation note (optional)

### Organize Scripts

#### organize-context.sh

Set or remove context for a task.

```bash
# Set context
bash scripts/organize-context.sh \
  --task-id "1711077000123456789" \
  --context "@coding"

# Remove context
bash scripts/organize-context.sh \
  --task-id "1711077000123456789" \
  --remove
```

**Options:**

- `--task-id <id>` - Task ID (required)
- `--context <context>` - Context to set (e.g., @office, @home)
- `--remove` - Remove context from task

#### organize-project.sh

Associate task with project or create new project.

```bash
# Associate with existing project
bash scripts/organize-project.sh \
  --task-id "1711077000123456789" \
  --project-id "proj_hkms"

# Create new project and associate
bash scripts/organize-project.sh \
  --task-id "1711077000123456789" \
  --create-project "新项目名称"

# Remove project association
bash scripts/organize-project.sh \
  --task-id "1711077000123456789" \
  --remove
```

**Options:**

- `--task-id <id>` - Task ID (required)
- `--project-id <id>` - Associate with existing project
- `--create-project <name>` - Create new project with this name
- `--remove` - Remove project association

#### organize-priority.sh

Set priority for a task.

```bash
bash scripts/organize-priority.sh \
  --task-id "1711077000123456789" \
  --priority "high"
```

**Options:**

- `--task-id <id>` - Task ID (required)
- `--priority <priority>` - Priority level: high, medium, low

#### organize-due-date.sh

Set or remove due date for a task.

```bash
# Set specific date
bash scripts/organize-due-date.sh \
  --task-id "1711077000123456789" \
  --date "2024-03-30"

# Set relative date
bash scripts/organize-due-date.sh \
  --task-id "1711077000123456789" \
  --relative "tomorrow"

# Remove due date
bash scripts/organize-due-date.sh \
  --task-id "1711077000123456789" \
  --remove
```

**Options:**

- `--task-id <id>` - Task ID (required)
- `--date <date>` - Specific date (ISO 8601)
- `--relative <when>` - Relative date: today, tomorrow, friday, next-week
- `--remove` - Remove due date

#### organize-tags.sh

Add or remove tags for a task.

```bash
# Add tags
bash scripts/organize-tags.sh \
  --task-id "1711077000123456789" \
  --add "重要客户,紧急"

# Remove tags
bash scripts/organize-tags.sh \
  --task-id "1711077000123456789" \
  --remove "紧急"
```

**Options:**

- `--task-id <id>` - Task ID (required)
- `--add <tags>` - Comma-separated tags to add
- `--remove <tags>` - Comma-separated tags to remove

#### organize-batch.sh

Batch organize multiple tasks.

```bash
# Batch set context
bash scripts/organize-batch.sh \
  --action "set-context" \
  --context "@home" \
  --task-ids "id1,id2,id3"

# Batch set project
bash scripts/organize-batch.sh \
  --action "set-project" \
  --project-id "proj_hkms" \
  --task-ids "id1,id2,id3"

# Batch set priority
bash scripts/organize-batch.sh \
  --action "set-priority" \
  --priority "high" \
  --task-ids "id1,id2,id3"
```

**Options:**

- `--action <action>` - Action to perform: set-context, set-project, set-priority
- `--task-ids <ids>` - Comma-separated task IDs
- `--context <context>` - Context for set-context action
- `--project-id <id>` - Project ID for set-project action
- `--priority <priority>` - Priority for set-priority action

#### organize-list.sh

List tasks organized by different dimensions.

```bash
# List by context
bash scripts/organize-list.sh \
  --by-context "@coding" \
  --status "active"

# List by project
bash scripts/organize-list.sh \
  --by-project "proj_hkms" \
  --status "active"

# List by priority
bash scripts/organize-list.sh \
  --by-priority "high" \
  --status "active"

# List all contexts
bash scripts/organize-list.sh \
  --list-contexts

# List all projects
bash scripts/organize-list.sh \
  --list-projects
```

**Options:**

- `--by-context <context>` - List tasks by context
- `--by-project <project>` - List tasks by project
- `--by-priority <priority>` - List tasks by priority
- `--status <status>` - Filter by status (active, waiting, etc.)
- `--list-contexts` - List all available contexts
- `--list-projects` - List all available projects

---

## Data Schema

### Task Transitions

```
unprocessed → clarifying → active → [organize phase]
     ↓              ↓           ↓
  [delete]    [someday]    [waiting]
   [reference]             [completed via gtd-complete]
```

### Task Data Structure

```json
{
  "id": "1711077000123456789",
  "content": "更新网站首页内容",
  "raw_input": "网站",
  "status": "active",
  "context": "@coding",
  "project_id": "proj_website",
  "priority": "high",
  "due_date": "2024-03-30T15:00:00",
  "tags": ["重要客户", "紧急"],
  "created_at": 1711077000123456789,
  "updated_at": 1711077000123456789
}
```

### Project Creation

When a task is decomposed into a project:

1. Create project record in `projects.jsonl`
2. Create sub-tasks in `tasks.jsonl` with `project_id`
3. Update original task to `status: "completed"` with completion note
4. Or delete original task and use sub-tasks only

---

## Examples

### Example 1: Inbox Zero Flow with Organize

```
用户: 清理收件箱

AI: 📥 收件箱有 3 个待澄清任务，开始处理吗？

    [开始处理]

AI: 📥 处理中 (1/3)
    ━━━━━━━━━━ 33%

    📋 任务: "买牛奶"

    这是什么？
    1. 需要采取行动
    2. 垃圾/噪音
    3. 参考资料
    4. 将来可能想做

用户: 1

AI: 💡 这看起来像是一个：
    1. 单步行动
    2. 多步骤项目

用户: 1

AI: ⏱️ 这个任务看起来2分钟就能搞定。现在做掉吗？
    1. 是的，现在就做
    2. 稍后处理

用户: 2

AI: 🤔 这个任务：
    1. 我自己来做
    2. 需要他人完成
    3. 特定时间才能做
    4. 暂时不想做

用户: 1

AI: 📋 任务: 买牛奶

    Evelyn 建议如下组织方式：

    📍 情境: @errands    （基于"买"相关内容智能推荐）
    📁 项目: 无
    ⭐ 优先级: 📋 中      （默认）
    📅 截止: 无
    🏷️ 标签: 无

    请选择：
    1. ✅ 全部确认，按建议保存
    2. ✏️ 修改部分字段
    3. ⏭️ 跳过组织，保持现状

用户: 1

AI: ✅ 任务已整理完成！

    📋 任务: 买牛奶
    📍 情境: @errands
    ⭐ 优先级: 📋 中
    📊 状态: active

    继续处理下一个吗？ (2/3 剩余)

用户: 是

AI: 📥 处理中 (2/3)
    ━━━━━━━━━━━━━━━━━━━ 66%

    📋 任务: "准备季度报告"

    ... [继续流程]
```

### Example 2: Vague Task Clarification + Organize

```
用户: 澄清 "处理一下那个报告"

AI: 🤔 "处理"比较笼统。请选择：

    1. 审阅/批注报告内容
    2. 修改/更新报告内容
    3. 提交/发送报告
    4. 其他（请具体说明）

    另外，"那个报告"是指哪个？请补充报告名称。

用户: 2, Q3销售报告

AI: 明白了，你需要"修改Q3销售报告"。

    这是一个：
    1. 单步行动
    2. 多步骤项目

用户: 2

AI: 📝 检测到项目："修改Q3销售报告"

    建议分解为：
    1. 审阅现有报告内容
    2. 更新销售数据
    3. 调整分析和结论
    4. 发送给经理审阅

    请确认或调整：
    1. [全部确认]
    2. [编辑步骤]

用户: 1

AI: ✅ 项目已创建！

    📁 项目: 修改Q3销售报告
    📋 子任务:
      1. 审阅现有报告内容 (active)
      2. 更新销售数据 (active)
      3. 调整分析和结论 (active)
      4. 发送给经理审阅 (active)

AI: 📋 为项目任务统一组织：

    Evelyn 建议如下组织方式：

    📍 情境: @office      （报告相关，推荐办公室场景）
    📁 项目: 修改Q3销售报告
    ⭐ 优先级: 📋 中       （默认）
    📅 截止: 无
    🏷️ 标签: 无

    请选择：
    1. ✅ 全部确认，按建议保存
    2. ✏️ 修改部分字段
    3. ⏭️ 跳过组织，保持现状

用户: 1

AI: ✅ 项目任务已组织完成！
```

### Example 3: Batch Organize

```
用户: 批量组织这3个任务：买牛奶、取快递、买菜

AI: 📦 批量处理 3 个任务

    为以下任务统一分配情境：
    - [1] 买牛奶
    - [2] 取快递
    - [3] 买菜

    选择情境：
    1. @errands
    2. @home
    3. 其他

用户: 1

AI: ✅ 已批量分配情境 @errands 给 3 个任务！

    是否继续批量设置其他属性？
    1. 设置优先级
    2. 关联项目
    3. 完成

用户: 3

AI: ✅ 批量组织完成！
```

### Example 4: List by Context

```
用户: 查看 @coding 的任务

AI: 📍 @coding 任务列表：

    🔥 高优先级:
      1. [id1] 开发 gtd-clarify-organize 技能
         项目: proj_gtd | 截止: 2024-03-25
      2. [id2] 修复生产环境bug
         项目: proj_website | 截止: 2024-03-24

    📋 中优先级:
      3. [id3] 重构用户认证模块
         项目: proj_hkms | 标签: 技术债务

    ⬇️ 低优先级:
      4. [id4] 学习Rust编程
         标签: 自我提升

    共 4 个任务
```

---

## Error Handling

### Common Scenarios

| Scenario                  | Response                                 |
| ------------------------- | ---------------------------------------- |
| No unprocessed tasks      | "🎉 收件箱已清空！"                      |
| Task not found            | "❌ 找不到该任务，请检查ID"              |
| Invalid status transition | "❌ 无法从 [status] 转换到 [new_status]" |
| Invalid context           | "❌ 无效的情境标签"                      |
| Invalid project           | "❌ 项目不存在"                          |
| Script failure            | "❌ 操作失败，请重试或联系管理员"        |

### Recovery Strategies

**If clarification script fails:**

```
抱歉，保存时遇到了问题。这是您澄清后的任务：

📋 任务: [content]
📊 状态: [status]

请稍后重试，或手动记录这个变更。
```

**If user wants to stop mid-process:**

```
好的，已保存当前进度。

📊 本次处理:
  ✓ 已澄清: 3 个任务
  ⏳ 剩余: 2 个任务

输入 "继续清理收件箱" 可随时恢复。
```

---

## Best Practices

### For AI (When Using This Skill)

1. **🚨 NEVER write to data files directly — ONLY use provided scripts**
   - Forbidden: `echo`, `cat`, `jq`, `>>`, shell redirection
   - Required: Always invoke `bash scripts/clarify-task.sh ...`
2. **During Clarify: Ask ONE question at a time** — For classification and decision points, keep it simple

3. **During Organize: Provide ALL smart defaults at once** — Pre-fill context, project, priority, due date, and tags based on task content, then let the user confirm or modify in one step

4. **Use numbered options** — ALWAYS present choices as 1, 2, 3...

5. **Show progress** — For batch processing, display "X/Y" and percentage

6. **Allow pause/resume** — Users should be able to stop and continue later

7. **Apply 2-minute rule** — Suggest immediate execution for quick tasks

8. **Suggest smart context/project** — Use heuristics to recommend based on task content

### Clarification + Organization Guidelines

**DO:**

- ✅ During Clarify: Ask one question at a time
- ✅ During Organize: Provide all smart defaults at once for user confirmation
- ✅ Provide 3-4 specific, actionable options
- ✅ Include a catch-all "other" or "skip" option
- ✅ Use clear, descriptive language
- ✅ Show progress for batch operations
- ✅ Allow exit at any time with progress saved
- ✅ Apply 2-minute rule when appropriate
- ✅ Suggest smart context/project/priority/due date based on task content
- ✅ Organize tasks immediately after clarifying

**DON'T:**

- ❌ During Organize: Ask fields one by one (too tedious)
- ❌ Ask multiple clarification questions at once
- ❌ Assume the user wants to delete something
- ❌ Force decomposition — let user choose
- ❌ Over-automate — GTD is the user's system
- ❌ Skip the organize phase after clarify

---

## Related Skills

- **gtd-capture** → Creates tasks (feeds into this skill's inbox)
- **gtd-complete** → Marks tasks as done (for 2-minute tasks)
- **gtd-review** → Weekly review and planning
- **gtd-common** → Shared data schemas and validation
