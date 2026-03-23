# US-ENG-06: 任务完成确认与归档 - 实现计划

**Date**: 2026-03-23  
**User Story**: US-ENG-06  
**Priority**: P1 (Should Have)  
**Estimated Story Points**: 5  
**Status**: Draft

---

## 1. 概述

### 1.1 目标
实现任务完成后的完整闭环流程：
- 通过自然语言快速标记任务完成
- 自动归档已完成任务
- 项目级联状态更新
- 即时反馈与完成统计

### 1.2 核心原则
- **AI处理智能部分**（意图理解、模糊匹配、反馈生成）
- **脚本处理原子操作**（数据查询、状态变更、文件IO）
- **保持JSONL架构**（与P0数据设计一致）
- **单一职责脚本**（每个脚本只做一件事）

---

## 2. 功能分层架构

```
┌─────────────────────────────────────────────────────────────┐
│  AI Layer (Skill) - gtd-complete/SKILL.md                   │
│  • 自然语言意图识别                                         │
│  • 模糊任务匹配                                             │
│  • 项目级联推理                                             │
│  • 个性化反馈生成                                           │
└──────────────────────┬──────────────────────────────────────┘
                       │ JSON API Calls
┌──────────────────────▼──────────────────────────────────────┐
│  Atomic Layer (Shell Scripts) - scripts/*.sh                │
│  • 精确数据查询                                             │
│  • 状态变更操作                                             │
│  • 文件IO操作                                               │
│  • 统计计算                                                 │
└──────────────────────┬──────────────────────────────────────┘
                       │ Read/Write
┌──────────────────────▼──────────────────────────────────────┐
│  Data Layer (JSONL) - ~/.openclaw/workspace/.gtd/          │
│  • inbox.jsonl                                              │
│  • next_actions.jsonl                                       │
│  • projects.jsonl                                           │
│  • archive/completed.jsonl                                  │
└─────────────────────────────────────────────────────────────┘
```

---

## 3. AI层功能规范

### 3.1 意图识别矩阵

| 用户输入模式 | 识别意图 | 示例 |
|--------------|----------|------|
| "完成了[任务内容]" | 标记完成 | "完成了给客户发提案" |
| "搞定了[任务内容]" | 标记完成 | "搞定了网站首页设计" |
| "做完了" | 确认完成最近任务 | 需结合上下文 |
| "✅[任务内容]" | 标记完成 | "✅回复客户邮件" |
| "/done [任务]" | 快捷指令 | "/done 买牛奶" |
| "完成第1、2、3个" | 批量完成 | 基于查询结果列表 |

### 3.2 模糊匹配策略

**步骤1: 关键词提取**
- 去除完成标记词（"完成了"、"搞定了"）
- 提取核心名词短语（"给客户发提案"→"客户"+"提案"）
- 识别上下文指代（"那个报告"→需结合对话历史）

**步骤2: 候选任务检索**
```bash
# AI调用原子脚本获取候选列表
scripts/find-task.sh --query "客户 提案" --limit 5
```

**步骤3: 智能排序**
- 精确匹配 > 部分匹配 > 关键词匹配
- 最近创建的任务优先
- 与用户当前上下文相关的优先（如最近查询的项目）

**步骤4: 交互确认**
- 1个匹配：直接确认并执行
- 2-3个匹配：列出让用户选择
- >3个匹配：列出最相关的3个，询问是否需要查看更多

### 3.3 项目级联逻辑

```
任务标记完成后:
  IF task.project_id EXISTS:
    1. 查询项目下剩余未完成任务数
    2. IF 剩余任务 == 0:
         → 提示"项目XX的所有任务已完成，是否归档项目？"
       ELSE:
         → 显示项目进度 "XX项目进度: 3/5 完成"
         → 推荐下一个项目任务 "建议继续: XX项目的下一个任务"
  ELSE:
    → 显示今日完成统计
```

### 3.4 反馈文案模板

**基础反馈**:
```
✅ 任务完成: {task.content}
⏱️ 实际用时: {elapsed_time} (预估: {estimated_time})
```

**项目关联反馈**:
```
📊 {project.name} 项目进度: {completed_count}/{total_count} ({progress}%)
🎯 建议下一步: {next_recommended_task}
```

**统计反馈**:
```
🎉 太棒了！今天已完成 {today_count} 个任务
📈 本周累计: {week_count} 个任务
🔥 连续完成: {streak_days} 天
```

---

## 4. 原子层脚本规范

### 4.1 脚本清单

| 脚本名 | 功能 | 复杂度 | 依赖 |
|--------|------|--------|------|
| `find-task.sh` | 模糊搜索任务 | 中等 | `inbox.jsonl`, `next_actions.jsonl` |
| `get-task-by-id.sh` | 精确查询任务 | 低 | 所有任务文件 |
| `complete-task.sh` | 标记单个任务完成 | 低 | `inbox.jsonl` → `archive/completed.jsonl` |
| `complete-batch.sh` | 批量标记完成 | 中等 | `complete-task.sh` |
| `archive-task.sh` | 归档已完成任务 | 低 | 文件移动操作 |
| `get-project-tasks.sh` | 获取项目任务列表 | 低 | `inbox.jsonl` |
| `get-project-progress.sh` | 获取项目进度统计 | 低 | `get-project-tasks.sh` |
| `get-completion-stats.sh` | 获取完成统计 | 中等 | `archive/completed.jsonl` |
| `unarchive-task.sh` | 撤销归档（恢复） | 低 | 逆向归档操作 |

### 4.2 脚本接口详细规范

#### `find-task.sh` - 模糊搜索任务

```bash
#!/bin/bash
# Usage: find-task.sh --query "关键词" [--status active|completed|all] [--limit N]
# Output: JSON array of matching tasks

# Example:
# $ find-task.sh --query "客户 提案" --status active --limit 5
# Output:
# [
#   {"id": "123", "content": "给客户发提案", "status": "active", "score": 0.95},
#   {"id": "124", "content": "准备客户会议", "status": "active", "score": 0.72}
# ]
```

**参数**:
- `--query` (required): 搜索关键词，空格分隔多个词
- `--status` (optional): 过滤状态，默认 `active`
- `--limit` (optional): 返回数量上限，默认 `10`

**实现要点**:
- 使用 `jq` 在 content 和 raw_input 字段中搜索
- 简单评分：完全匹配 > 包含所有词 > 包含部分词
- 返回结果包含匹配分数（score）供AI排序

---

#### `complete-task.sh` - 标记任务完成

```bash
#!/bin/bash
# Usage: complete-task.sh --id <task_id> [--archive] [--note "完成备注"]
# Output: JSON object of completed task

# Example:
# $ complete-task.sh --id "1711077000123456789" --archive --note "客户已确认"
# Output:
# {
#   "success": true,
#   "task": {
#     "id": "1711077000123456789",
#     "content": "给客户发提案",
#     "status": "completed",
#     "completed_at": 1711182000,
#     "completion_note": "客户已确认",
#     "archived": true
#   },
#   "project_impact": {
#     "project_id": "proj123",
#     "project_name": "销售跟进",
#     "project_total": 5,
#     "project_completed": 3,
#     "project_remaining": 2
#   }
# }
```

**参数**:
- `--id` (required): 任务ID
- `--archive` (optional): 同时归档到 `archive/completed.jsonl`
- `--note` (optional): 完成备注

**实现要点**:
- 在源文件中更新 `status` → `completed`
- 添加 `completed_at` 时间戳
- 如指定 `--archive`，移动记录到 `archive/completed.jsonl`
- 查询并返回项目影响信息

---

#### `get-completion-stats.sh` - 完成统计

```bash
#!/bin/bash
# Usage: get-completion-stats.sh --period today|week|month [--format json|summary]
# Output: Statistics JSON

# Example:
# $ get-completion-stats.sh --period today
# Output:
# {
#   "period": "today",
#   "period_start": 1711104000,
#   "period_end": 1711190400,
#   "completed_count": 5,
#   "by_project": [
#     {"project_id": "proj123", "project_name": "销售跟进", "count": 3},
#     {"project_id": null, "project_name": "个人", "count": 2}
#   ],
#   "by_context": [
#     {"context": "@电脑", "count": 3},
#     {"context": "@电话", "count": 2}
#   ],
#   "streak": {
#     "current_streak": 3,
#     "longest_streak": 7
#   }
# }
```

**参数**:
- `--period` (required): 统计周期
- `--format` (optional): 输出格式，默认 `json`

---

### 4.3 脚本返回值约定

**退出码**:
- `0`: 成功
- `1`: 参数错误
- `2`: 任务未找到
- `3`: 文件IO错误
- `4`: 重复操作（任务已完成）

**错误输出**:
```json
{"error": true, "code": 2, "message": "Task not found: 123456"}
```

---

## 5. 数据模型更新

### 5.1 新增/修改字段

#### `inbox.jsonl` / `next_actions.jsonl`

```json
{
  "id": "1711077000123456789",
  "content": "给客户发提案",
  "raw_input": "明天下午3点给客户发提案",
  "created_at": 1711077000,
  "parsed": {
    "time": "2024-03-23T15:00:00",
    "priority": "high"
  },
  "status": "completed",
  "completed_at": 1711182000,
  "completion_note": "客户很满意，已签单",
  "project_id": "proj123",
  "time_estimate": 30,
  "actual_time": 45
}
```

**新增字段**:
- `completed_at` (number, optional): 完成时间戳
- `completion_note` (string, optional): 完成备注
- `project_id` (string, optional): 关联项目ID
- `time_estimate` (number, optional): 预估用时（分钟）
- `actual_time` (number, optional): 实际用时（分钟）

#### `archive/completed.jsonl` (新文件)

归档存储已完成的任务，结构与源文件相同，额外包含:
- `archived_at`: 归档时间戳
- `original_location`: 原始文件（`inbox` 或 `next_actions`）

### 5.2 目录结构更新

```
~/.openclaw/workspace/.gtd/
├── inbox.jsonl
├── next_actions.jsonl
├── projects.jsonl
├── waiting_for.jsonl
├── someday_maybe.jsonl
├── contexts.jsonl
└── archive/
    ├── completed.jsonl      # 归档的已完成任务
    ├── deleted.jsonl        # 已删除任务
    └── metadata.json        # 归档统计信息（可选）
```

---

## 6. Skill 配置

### 6.1 `gtd-complete/SKILL.md` 结构

```yaml
---
name: gtd-complete
description: |
  **ALWAYS USE THIS SKILL when the user indicates task completion.**
  Handles natural language completion, archiving, and project cascade updates.
compatibility: |
  Requires: bash, jq
  Data stored in: $GTD_DATA_DIR (default: ~/.openclaw/workspace/.gtd)
---

# Task Completion Process

## Overview

This skill implements the completion and archival phase of GTD workflow.

**Key Principles:**
- Understand natural language completion signals
- Fuzzy match to find the right task
- Archive completed tasks to keep active lists clean
- Provide immediate positive feedback
- Cascade updates to project status

## Step 1: Intent Recognition

Recognize completion patterns:
- "完成了...", "搞定了...", "做完了..."
- "✅ ..."
- "/done ..."
- "第X个完成了"

## Step 2: Task Matching

... (详见上文)

## Step 3: Completion & Archival

... (详见上文)

## Step 4: Feedback Generation

... (详见上文)
```

---

## 7. 实施计划

### Phase 1: 基础原子脚本 (2 days)

**目标**: 实现核心数据操作脚本

**任务清单**:
- [ ] 创建 `find-task.sh` - 模糊搜索
- [ ] 创建 `get-task-by-id.sh` - 精确查询
- [ ] 增强 `complete-task.sh` - 扩展参数支持
- [ ] 创建 `archive-task.sh` - 归档功能
- [ ] 创建 `get-completion-stats.sh` - 基础统计

**验收标准**:
- 所有脚本通过单元测试
- 返回格式符合JSON规范
- 错误处理完善

### Phase 2: 批量与项目支持 (2 days)

**目标**: 实现批量操作和项目级联

**任务清单**:
- [ ] 创建 `complete-batch.sh` - 批量完成
- [ ] 创建 `get-project-tasks.sh` - 项目任务查询
- [ ] 创建 `get-project-progress.sh` - 项目进度统计
- [ ] 更新 `complete-task.sh` - 集成项目影响查询

**验收标准**:
- 支持批量完成3个任务 < 1秒
- 项目进度统计准确
- 级联更新逻辑正确

### Phase 3: AI Skill 实现 (1 day)

**目标**: 实现 Skill 配置和AI层逻辑

**任务清单**:
- [ ] 创建 `gtd-complete/SKILL.md`
- [ ] 定义意图识别模式
- [ ] 设计交互流程和示例对话
- [ ] 创建评估测试用例 (`evals/evals.json`)

**验收标准**:
- Skill 文档完整
- 覆盖主要完成场景
- 评估测试通过

### Phase 4: 集成测试 (1 day)

**目标**: 端到端验证

**任务清单**:
- [ ] 编写集成测试脚本
- [ ] 测试典型用户场景
- [ ] 性能测试（100+任务场景）
- [ ] 边界情况测试

**验收标准**:
- 所有P0场景测试通过
- 性能满足要求
- 无数据丢失风险

---

## 8. 依赖关系

```
US-ENG-06 依赖:
  ├── US-CAP-01 (自然语言捕获) - 数据格式兼容
  ├── US-ORG-01 (列表管理) - 任务状态管理
  └── US-ORG-03 (项目关联) - project_id 字段

US-ENG-06 被依赖:
  ├── US-ENG-04 (统计与激励) - 使用完成统计数据
  ├── US-RFL-01 (周回顾) - 需要归档数据
  └── US-RFL-04 (生产力分析) - 需要完成历史
```

---

## 9. 风险评估

| 风险 | 影响 | 缓解措施 |
|------|------|----------|
| 模糊匹配准确率不足 | 中 | 提供候选列表让用户确认，避免误操作 |
| 归档操作数据丢失 | 高 | 先复制后删除，保留备份机制 |
| 批量操作部分失败 | 中 | 原子操作+事务日志，支持部分回滚 |
| 项目级联逻辑复杂 | 低 | 分阶段实现，先单任务后项目 |

---

## 10. 验收标准 (Acceptance Criteria)

- [ ] 用户可以通过自然语言（"完成了给客户发提案"）标记任务完成
- [ ] 系统支持模糊匹配，列出候选任务供确认
- [ ] 已完成任务自动归档到 `archive/completed.jsonl`
- [ ] 任务完成后显示项目进度更新
- [ ] 系统提供即时正向反馈和完成统计
- [ ] 支持批量完成（"完成第1、2、3个"）
- [ ] 支持完成时添加备注
- [ ] 支持撤销归档（误操作恢复）

---

## 11. 附录

### 11.1 示例对话流程

**场景1: 单任务完成**
```
用户: 完成了给客户发提案

AI: ✅ 找到了匹配任务：给客户发提案
    [确认完成] [不是这个]

用户: [确认完成]

AI: ✅ 任务完成！
    
    📊 销售跟进项目进度：3/5 (60%)
    ⏳ 剩余任务：
      - 跟进客户反馈
      - 签订合同
    
    🎉 今天已完成4个任务，继续保持！
    
    建议下一步：跟进客户反馈（同属销售跟进项目）
```

**场景2: 模糊匹配多个结果**
```
用户: 搞定了报告

AI: 🤔 找到了3个可能的任务：
    
    1. 完成Q3销售报告
    2. 准备周报
    3. 审阅团队报告
    
    请回复数字（1-3）或具体任务名称

用户: 1

AI: ✅ 任务完成：完成Q3销售报告
    
    📊 项目进度更新...
```

**场景3: 批量完成**
```
用户: 显示待办
AI: [显示列表]
    1. 买牛奶
    2. 回复邮件
    3. 预约牙医
    
用户: 完成1和2

AI: ✅ 已完成2个任务：
    - 买牛奶
    - 回复邮件
    
    🎉 今天已完成6个任务！
```

---

*文档版本: 1.0*  
*创建日期: 2026-03-23*  
*作者: AI Assistant*
