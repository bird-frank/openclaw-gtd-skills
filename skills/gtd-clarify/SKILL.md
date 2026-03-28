---
name: gtd-clarify
description: |
  **ALWAYS USE THIS SKILL when the user wants to clarify, process, or organize tasks from their GTD inbox.**
  
  **Trigger phrases include:** "清理收件箱", "处理未整理任务", "inbox zero", "澄清这个任务", "分解项目", 
  "开始每日回顾", "这是什么任务", "整理收件箱", "process inbox", "clarify task", "clarify items".
  
  This skill implements the **Clarify** phase of GTD (Getting Things Done). It helps users process inbox items 
  by answering "What is this? Is it actionable?" — transforming vague inputs into clear next actions, breaking 
  down multi-step projects, applying the 2-minute rule, and handling delegation/deferral.
compatibility: |
  Requires: bash, jq, date command.
  Depends on: gtd-common (for data validation and queries)
  Data stored in: $GTD_DATA_DIR (default: ~/.openclaw/workspace/.gtd)
---

# GTD Clarify - Processing Inbox Items

## Overview

This skill implements the **Clarify** phase of GTD (Getting Things Done). The goal is to process inbox items and answer the key question: **"What is this? Is it actionable?"**

**Key Principles:**

- Process inbox items one at a time (not all at once)
- Provide smart defaults to reduce cognitive load
- Support quick numeric shortcuts (1, 2, 3...)
- Apply the 2-minute rule for quick wins
- Transform vague inputs into clear next actions

**When to Use This Skill:**

- User wants to process their inbox ("清理收件箱", "inbox zero")
- User wants to clarify a specific vague task
- User needs to break down a project into next actions
- During daily/weekly review to process accumulated items

---

## The Clarification Workflow

For each inbox item, guide the user through these questions IN SEQUENCE (one at a time):

### Step 1: "What is this?"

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

| Selection | Result | Action |
|-----------|--------|--------|
| 1 (Actionable) | Continue to Step 2 | Proceed to actionability check |
| 2 (Trash) | Delete task | Call `clarify-task.sh --delete` |
| 3 (Reference) | Move to reference | Call `clarify-task.sh --to-reference` |
| 4 (Someday) | Move to someday | Call `clarify-task.sh --status someday` |

### Step 2: "Is it actionable?"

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
- Task moves to `active` status (ready to organize)

**If multi-step project:**
- Proceed to Step 3 (Project Decomposition)

### Step 3: Project Decomposition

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

### Step 4: 2-Minute Rule Check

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
- Continue with normal workflow (active status)

### Step 5: Delegate/Defer Check

For tasks that are actionable but not immediate:

```
🤔 "给客户发提案" 这个任务：

1. 我自己来做 — 设为 active 状态
2. 需要他人完成 — 标记为 waiting
3. 特定时间才能做 — 设置 due_date
4. 暂时不想做 — 移入 someday

直接输入数字 (1-4) 即可 👆
```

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

## Single Task Clarification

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

AI: ✅ 任务已澄清！

📋 原任务: "网站"
🔄 澄清为: "更新网站首页内容"
📊 状态: active

继续处理下一个吗？
```

---

## Scripts Reference

### query-inbox.sh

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

### clarify-task.sh

Main script for task clarification and status transitions.

```bash
# Update task status
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --status "active"

# Update task with clarification
bash scripts/clarify-task.sh \
  --id "1711077000123456789" \
  --content "更新后的任务描述" \
  --status "active"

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
- `--project <project_id>` - Associate with project
- `--due-date <date>` - Set due date (ISO 8601)
- `--to-reference` - Move to reference storage
- `--delete` - Delete the task

### decompose-project.sh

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

### delegate-task.sh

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

---

## Data Schema

### Task Transitions

```
unprocessed → clarifying → active → [organize phase]
     ↓              ↓           ↓
  [delete]    [someday]    [waiting]
  [reference]             [completed via gtd-complete]
```

### Project Creation

When a task is decomposed into a project:

1. Create project record in `projects.jsonl`
2. Create sub-tasks in `tasks.jsonl` with `project_id`
3. Update original task to `status: "completed"` with completion note
4. Or delete original task and use sub-tasks only

---

## Examples

### Example 1: Inbox Zero Flow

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

用户: 1

AI: 好的，请执行：买牛奶
    完成后告诉我，我会标记为完成。

用户: 完成了

AI: ✅ 任务完成！买牛奶

    继续处理下一个吗？ (2/3 剩余)

用户: 是

AI: 📥 处理中 (2/3)
    ━━━━━━━━━━━━━━━━━━━ 66%
    
    📋 任务: "准备季度报告"
    
    ... [继续流程]
```

### Example 2: Vague Task Clarification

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
```

### Example 3: Delegation Flow

```
用户: 澄清 "等待客户反馈"

AI: 📋 任务: "等待客户反馈"

    这是什么？
    1. 需要采取行动
    2. 垃圾/噪音
    3. 参考资料
    4. 将来可能想做

用户: 1

AI: 这是一个：
    1. 单步行动
    2. 多步骤项目

用户: 1

AI: 🤔 这个任务：
    1. 我自己来做
    2. 需要他人完成 — 标记为 waiting
    3. 特定时间才能做 — 设置 due_date
    4. 暂时不想做 — 移入 someday

用户: 2

AI: 请提供委托信息：

    委托给谁？ 张三
    期望何时跟进？ 2024-03-25
    备注？ 等待客户对提案的反馈

AI: ✅ 任务已委托！

    📋 任务: 等待客户反馈
    👤 委托给: 张三
    ⏰ 跟进时间: 2024-03-25
    ⏳ 状态: waiting
```

### Example 4: Reference Material

```
用户: 澄清 "这篇关于Python的文章"

AI: 📋 任务: "这篇关于Python的文章"

    这是什么？
    1. 需要采取行动
    2. 垃圾/噪音
    3. 参考资料
    4. 将来可能想做

用户: 3

AI: ✅ 已移入参考资料库！

    📚 参考资料: "这篇关于Python的文章"
    
    需要添加标签或分类吗？
    1. Python/技术
    2. 待读文章
    3. 不需要标签

用户: 1

AI: ✅ 标签已添加！
```

---

## Error Handling

### Common Scenarios

| Scenario | Response |
|----------|----------|
| No unprocessed tasks | "🎉 收件箱已清空！" |
| Task not found | "❌ 找不到该任务，请检查ID" |
| Invalid status transition | "❌ 无法从 [status] 转换到 [new_status]" |
| Script failure | "❌ 操作失败，请重试或联系管理员" |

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
   
2. **Ask ONE question at a time** — Don't overwhelm the user

3. **Provide smart defaults** — Pre-select likely options based on task content

4. **Use numbered options** — ALWAYS present choices as 1, 2, 3...

5. **Show progress** — For batch processing, display "X/Y" and percentage

6. **Allow pause/resume** — Users should be able to stop and continue later

7. **Apply 2-minute rule** — Suggest immediate execution for quick tasks

### Clarification Guidelines

**DO:**

- ✅ Ask one question at a time
- ✅ Provide 3-4 specific, actionable options
- ✅ Include a catch-all "other" option
- ✅ Use clear, descriptive language
- ✅ Show progress for batch operations
- ✅ Allow exit at any time with progress saved
- ✅ Apply 2-minute rule when appropriate

**DON'T:**

- ❌ Ask multiple questions at once
- ❌ Assume the user wants to delete something
- ❌ Force decomposition — let user choose
- ❌ Over-automate — GTD is the user's system

---

## Related Skills

- **gtd-capture** → Creates tasks (feeds into this skill's inbox)
- **gtd-complete** → Marks tasks as done (for 2-minute tasks)
- **gtd-organize** → Sets context, project organization (next phase)
- **gtd-review** → Weekly review and planning
- **gtd-common** → Shared data schemas and validation

---

## Data Flow

```
┌─────────────────┐
│  unprocessed    │ ← From gtd-capture
│   (收件箱)       │
└────────┬────────┘
         ↓
┌─────────────────┐
│   gtd-clarify   │ ← This skill
│   (本技能)       │
└────────┬────────┘
         ↓
    ┌────┴────┬────────┬────────┐
    ↓         ↓        ↓        ↓
┌───────┐ ┌───────┐ ┌───────┐ ┌───────┐
│ 删除   │ │参考资料│ │someday│ │active │
│垃圾/噪音│ │       │ │未来可能│ │下一步 │
└───────┘ └───────┘ └───────┘ └───┬───┘
                                  ↓
                            ┌─────────┐
                            │waiting  │ ← Delegated
                            │等待中   │
                            └─────────┘
```

---

*Part of the GTD Task Management System*  
*Version: 1.0*
