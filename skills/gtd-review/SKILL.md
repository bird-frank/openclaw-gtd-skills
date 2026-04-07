---
name: gtd-review
description: |
  **ALWAYS USE THIS SKILL when the user wants to do a weekly review, check GTD system health, or generate review reports.**
  
  **Trigger phrases include:** "开始周回顾", "weekly review", "检查 GTD 系统", "查看本周完成情况",
  "项目进度如何", "生成回顾报告", "system health check", "review my tasks", "本周总结", "下周计划".
  
  This skill implements the **Review** phase of GTD (Getting Things Done). It checks inbox status,
  project health, task distributions, completion statistics, and generates smart suggestions for
  the coming week. Use it for weekly reviews, progress checks, and planning sessions.
  
  **CRITICAL RULE: NEVER generate shell commands or scripts that directly modify data files.**
  You MUST only invoke the provided scripts to read task/project data and generate reports.
  
  Key components:
  - Inbox health check
  - Project health and progress tracking
  - Weekly completion statistics
  - Context distribution analysis
  - Smart suggestions for stale tasks and next-week priorities
  - Standard weekly review report generation
compatibility: |
  Requires: bash, jq, date command.
  Depends on: gtd-common (for data queries and constants)
  Data stored in: $GTD_DATA_DIR (default: ~/.openclaw/workspace/.gtd)
---

# GTD Review - Weekly Review and System Health Reports

## Overview

This skill implements the **Review** phase of GTD (Getting Things Done). The goal is to help users maintain a trusted system by regularly reviewing their tasks, projects, and priorities.

**Key Principles:**

- **Trust the system**: Regular reviews ensure nothing falls through the cracks
- **Stay oriented**: Project progress updates keep you focused on what matters
- **Spot issues early**: Health checks surface stale tasks and unhealthy projects
- **Plan ahead**: Weekly statistics inform better decisions for the coming week

**When to Use This Skill:**

- User wants to start a weekly review ("开始周回顾", "weekly review")
- User asks about system health ("检查 GTD 系统")
- User wants progress updates ("项目进度如何", "本周完成情况")
- User requests a review report ("生成回顾报告")
- During planning sessions to set next-week priorities

---

## Step 1: Determine Review Scope

**Automatic review** (full system check):

```
User: "开始周回顾"
→ Run full weekly review workflow
```

**Targeted review** (specific area):

```
User: "查看收件箱状态"
→ Run inbox check only

User: "项目进度如何"
→ Run project health check only
```

---

## Step 2: System Health Check

Check the overall health of the GTD system using the provided scripts.

### 2.1 Inbox Check

```bash
bash scripts/check-inbox.sh
```

**Expected output:**

```json
{
  "count": 3,
  "tasks": [...],
  "status": "warning",
  "suggestion": "请清理收件箱，澄清这些任务"
}
```

**Response format:**

```
📥 收件箱状态

状态: ⚠️ 需要关注
- 未处理任务: 3 个
- 建议: 请清理收件箱，澄清这些任务
```

### 2.2 Project Health Check

```bash
bash scripts/check-projects.sh
```

**Expected output:**

```json
{
  "projects": [
    {
      "id": "proj_gtd_skills",
      "name": "GTD Skills Development",
      "active_count": 2,
      "waiting_count": 1,
      "health": "ok",
      "no_next_action": false
    },
    {
      "id": "proj_hkms",
      "name": "HKMS",
      "active_count": 0,
      "waiting_count": 3,
      "health": "warning",
      "no_next_action": true,
      "suggestion": "为 \"HKMS\" 添加下一步行动"
    }
  ],
  "total": 3,
  "needs_attention": 1
}
```

**Response format:**

```
📁 项目健康报告

🟢 proj_gtd_skills: 正常（2 个活跃任务，1 个 waiting）
🟡 proj_hkms: 警告（3 个 waiting，无下一步行动）
   └─ 建议: 为 "HKMS" 添加下一步行动

总计: 3 个项目，1 个需要关注
```

### 2.3 Task Status Distribution

```bash
bash gtd-common/scripts/query-tasks.sh --status active --format count
bash gtd-common/scripts/query-tasks.sh --status waiting --format count
bash gtd-common/scripts/query-tasks.sh --status unprocessed --format count
bash gtd-common/scripts/query-tasks.sh --status someday --format count
```

**Response format:**

```
📊 任务状态分布

✅ active:      7 个（可执行）
⏳ waiting:     4 个（等待中）
📥 unprocessed: 0 个（未处理）
📅 someday:     1 个（将来/可能）

总计: 12 个活跃任务
```

---

## Step 3: Weekly Statistics

### 3.1 Completion Stats

```bash
bash scripts/get-weekly-stats.sh --week current
```

**Expected output:**

```json
{
  "week": "current",
  "completed_count": 12,
  "new_count": 8,
  "avg_time_days": 2.5,
  "last_week_completed": 9,
  "diff": 3,
  "percent_change": 33,
  "by_project": [...],
  "project_progress": [...]
}
```

**Response format:**

```
📈 本周完成情况

✅ 已完成:     12 个任务
📋 新增:        8 个任务
📊 完成率:      60%
⏰ 平均用时:    2.5 天/任务

与上周对比: ↑ 3 个任务（+33%）
```

### 3.2 Context Distribution

```bash
bash scripts/get-context-distribution.sh
```

**Response format:**

```
📍 情境分布

@coding:   8 个任务（67%）
@office:   1 个任务（8%）
@weekend:  1 个任务（8%）
无情境:    2 个任务（17%）

建议: 2 个任务未分配情境，建议补充
```

---

## Step 4: Smart Suggestions

Generate actionable suggestions based on the current state of the system.

```bash
bash scripts/get-suggestions.sh
```

**Expected output:**

```json
{
  "stale_tasks": [...],
  "project_suggestions": [...],
  "high_priority_tasks": [...],
  "follow_up_tasks": [...],
  "next_week": {
    "high_priority": [...],
    "follow_up": [...],
    "projects_to_review": [...]
  }
}
```

**Response format - Stale tasks:**

```
⚠️ 需要关注的任务

1. "hkms项目讨论OpenClaw集成需求"（waiting 5 天）
   └─ 建议: 是否需要跟进或激活？

2. "阅读关于Agent模式的报告"（active 7 天）
   └─ 建议: 已创建 7 天，是否开始阅读？
```

**Response format - Next week recommendations:**

```
📅 下周建议

🔥 高优先级:
  - 开发 gtd-organize 技能
  - 开发 gtd-review 技能

⏳ 需要跟进:
  - hkms waiting 任务（3个）
```

---

## Step 5: Generate Weekly Report

For a full weekly review, generate the complete report:

```bash
bash scripts/generate-weekly-report.sh
```

This outputs a formatted markdown report combining all checks, stats, and suggestions.

**Example report header:**

```
🗓️ GTD 每周回顾报告
生成时间: 2026-04-04 周六 10:00

═══════════════════════════════════════

📊 本周概览
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
✅ 已完成: 12 个任务
📋 新增: 8 个任务
📈 完成率: 60%

═══════════════════════════════════════

⚠️ 需要关注
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
1. 收件箱有 3 个未处理任务
2. proj_hkms 有 1 个项目无下一步行动
3. 2 个任务未分配情境

═══════════════════════════════════════

📁 项目状态
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🟢 proj_gtd_skills: 正常（2 个活跃）
🟡 proj_hkms: 警告（需关注）
🟢 proj_obsidian: 正常（1 个活跃）

═══════════════════════════════════════

💡 下周建议
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🔥 优先处理: 开发 gtd-organize 技能
📋 其次处理: 研究CAD文件转换
⏳ 跟进: hkms waiting 任务

═══════════════════════════════════════
```

---

## Step 6: Review Checklist

After generating the report, present the standard GTD weekly review checklist with completion status:

```
✅ 每周回顾检查清单

□ 清空收件箱
  └─ 状态: ⚠️ 3 个未处理任务

□ 回顾 Next Actions 列表
  └─ 状态: ✅ 7 个活跃任务

□ 回顾 Projects 列表
  └─ 状态: ⚠️ 1 个项目需要关注

□ 回顾 Waiting 列表
  └─ 状态: ✅ 4 个等待任务

□ 回顾 Someday/Maybe 列表
  └─ 状态: ✅ 1 个将来任务

□ 清理已完成任务
  └─ 状态: ✅ 本周已归档 12 个任务

完成度: 83%（5/6 项完成）
```

---

## Collaboration with Other Skills

During a review, you may discover issues that require action from other GTD skills:

| Discovery | Action | Skill to Call |
|-----------|--------|---------------|
| Unprocessed inbox items | Suggest clarifying tasks | gtd-clarify |
| Missing tasks identified | Capture new tasks | gtd-capture |
| Tasks that are done | Mark as complete | gtd-complete |
| Need to reorganize tasks | Set context/project/status | gtd-organize |
| Data validation issue | Validate and fix records | gtd-common |

**Example collaboration flow:**

```
User: 开始周回顾

AI: [runs full review]

⚠️ 收件箱有 3 个未处理任务
💡 建议: 现在清理收件箱吗？

User: 好的

AI: [switches to gtd-clarify skill]
→ 开始逐个处理收件箱任务...
```

---

## Data Model

This skill reads task and project data using the shared schemas defined in `gtd-common`.

### Relevant Task Fields

| Field | Used For |
|-------|----------|
| `status` | Task distribution, health checks |
| `project_id` | Project progress tracking |
| `context` | Context distribution analysis |
| `priority` | High-priority recommendations |
| `created_at` | New task counts, task age calculations |
| `completed_at` | Weekly completion statistics |
| `due_date` | Overdue checks (via gtd-common query scripts) |

### Project Fields

| Field | Used For |
|-------|----------|
| `status` | Filter active projects for health checks |
| `name` | Display project names in reports |

For the complete schema definition, see `gtd-common` skill.

---

## Script Reference

### check-inbox.sh

Check the current inbox status.

```bash
bash scripts/check-inbox.sh
```

Returns: JSON with count, tasks, status, and suggestion

### check-projects.sh

Check the health of all active projects.

```bash
bash scripts/check-projects.sh
```

Returns: JSON with project health, task counts, and suggestions

### get-weekly-stats.sh

Get weekly completion and creation statistics.

```bash
bash scripts/get-weekly-stats.sh --week current
bash scripts/get-weekly-stats.sh --week last
```

Returns: JSON with completed_count, new_count, avg_time_days, diff, percent_change, by_project

### get-context-distribution.sh

Get task distribution by context.

```bash
bash scripts/get-context-distribution.sh
```

Returns: JSON with contexts array, total count, no_context_count, suggestion

### get-suggestions.sh

Generate smart suggestions for stale tasks, project issues, and next-week priorities.

```bash
bash scripts/get-suggestions.sh
```

Returns: JSON with stale_tasks, project_suggestions, high_priority_tasks, follow_up_tasks, next_week

### generate-weekly-report.sh

Generate the complete weekly review report in markdown format.

```bash
bash scripts/generate-weekly-report.sh
```

Returns: Formatted markdown report printed to stdout

---

## Examples

### Example 1: Full Weekly Review

```
User: 开始周回顾

AI: 🗓️ GTD 每周回顾报告
    生成时间: 2026-04-04 周六 10:00
    
    ═══════════════════════════════════════
    
    📊 本周概览
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    ✅ 已完成: 12 个任务
    📋 新增: 8 个任务
    📈 完成率: 60%
    
    ═══════════════════════════════════════
    
    ⚠️ 需要关注
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    1. 收件箱有 3 个未处理任务
    2. proj_hkms 有 1 个项目无下一步行动
    
    ═══════════════════════════════════════
    
    💡 下周建议
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    🔥 优先处理: 开发 gtd-organize 技能
    ⏳ 跟进: hkms waiting 任务
    
    要现在清理收件箱吗？
```

### Example 2: Quick System Check

```
User: 检查 GTD 系统

AI: 📊 系统健康检查
    
    📥 收件箱: ⚠️ 3 个未处理任务
    📁 项目: 1 个需要关注
    📊 活跃任务: 12 个
    
    需要生成完整的周回顾报告吗？
```

### Example 3: Project Progress Query

```
User: 项目进度如何

AI: 📁 项目健康报告
    
    🟢 proj_gtd_skills: 正常（2 个活跃，1 个 waiting）
    🟡 proj_hkms: 警告（3 个 waiting，无下一步行动）
    🟢 proj_obsidian: 正常（1 个活跃）
    
    总计: 3 个项目，1 个需要关注
```

---

## Best Practices

### For AI (When Using This Skill)

1. **NEVER directly modify data files** — Always invoke the provided scripts for reading and reporting
2. **Call the right script for the scope** — Use targeted scripts for specific questions, full report for weekly reviews
3. **Surface actionable insights** — Don't just dump numbers; explain what they mean
4. **Propose next steps** — After a review, suggest concrete actions (clarify inbox, follow up on waiting tasks, etc.)
5. **Collaborate with other skills** — When review reveals issues, seamlessly hand off to gtd-clarify, gtd-complete, etc.

### Review Guidelines

**DO:**

- ✅ Run a full report for "weekly review" requests
- ✅ Present health checks in a visually scannable format (icons, bullets)
- ✅ Highlight issues that need attention
- ✅ Suggest follow-up actions based on the data
- ✅ Offer to trigger other GTD skills when issues are found

**DON'T:**

- ❌ Directly read or write data files using `cat`, `jq`, `echo`, etc.
- ❌ Overwhelm the user with raw JSON
- ❌ Skip the suggestions section — it's the most valuable part of the review
- ❌ Make up statistics — always call the scripts

---

## Related Skills

- **gtd-capture** → Use when review reveals missing tasks that need to be captured
- **gtd-clarify** → Use when inbox needs processing or tasks need clarification
- **gtd-organize** → Use when tasks need context, project, or status updates
- **gtd-complete** → Use when review identifies completed tasks that should be archived
- **gtd-common** → Shared data contracts, query scripts, and validation

---

## Data Flow

```
User Input (review request)
    ↓
Intent Recognition (this skill)
    ↓
Scope Determination (full vs targeted)
    ↓
Script Execution:
  - check-inbox.sh
  - check-projects.sh
  - get-weekly-stats.sh
  - get-context-distribution.sh
  - get-suggestions.sh
    ↓
Report Generation (generate-weekly-report.sh or inline formatting)
    ↓
Feedback Generation with actionable next steps
    ↓
(Optional) Handoff to other GTD skills
    ↓
User Response
```

---

## Error Handling

### No Data Found

If the user hasn't set up any tasks yet:

```
🤔 看起来你的 GTD 系统中还没有任务。

要不要先添加一些任务？我可以帮你用 gtd-capture 开始收集。
```

### Script Failure

If a script fails during report generation:

```
⚠️ 生成报告时部分数据获取失败，以下是可用信息：

📥 收件箱: 2 个未处理任务
❌ 项目数据暂时无法获取

需要重试吗？
```

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2026-04-05 | Initial release with weekly review and health checks |

---

*Part of the GTD Task Management System*  
*Schema Version: 1.1*
