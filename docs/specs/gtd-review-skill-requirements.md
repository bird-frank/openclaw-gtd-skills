# GTD Review 技能需求文档

## 概述

**技能名称**: gtd-review  
**核心功能**: 每周回顾（Weekly Review）检查与报告  
**使用场景**: 用户进行 GTD 每周回顾时，自动检查系统健康状况并生成报告

---

## 触发条件

**自动触发**:
- 每周固定时间（建议周五下午或周末）
- 通过 cron 定时任务执行

**手动触发**:
- 用户说"开始周回顾"、"weekly review"、"检查 GTD 系统"
- 用户说"查看本周完成情况"、"项目进度如何"

---

## 核心功能模块

### 1. 系统健康检查（System Health Check）

#### 1.1 收件箱检查
```
📥 收件箱状态

状态: ⚠️ 需要关注
- 未处理任务: 3 个
- 建议: 请清理收件箱，澄清这些任务
```

#### 1.2 项目健康检查
```
📁 项目健康报告

🟢 proj_gtd_skills: 正常（2 个活跃任务，1 个 waiting）
🟡 proj_hkms: 警告（3 个 waiting，1 个项目无下一步行动）
   └─ 建议: 为 "hkms项目讨论OpenClaw集成需求" 添加下一步行动
🟢 proj_obsidian: 正常（1 个活跃任务）

总计: 3 个项目，1 个需要关注
```

#### 1.3 任务状态分布
```
📊 任务状态分布

✅ active:     7 个（可执行）
⏳ waiting:    4 个（等待中）
📥 unprocessed: 0 个（未处理）
📅 someday:    1 个（将来/可能）

总计: 12 个活跃任务
```

---

### 2. 本周统计报告（Weekly Statistics）

#### 2.1 完成情况
```
📈 本周完成情况

✅ 已完成:     12 个任务
📋 新增:        8 个任务
📊 完成率:      60%
⏰ 平均用时:    2.5 天/任务

与上周对比: ↑ 3 个任务（+33%）
```

#### 2.2 项目进展
```
📁 项目进展

proj_gtd_skills:
  本周完成: 1 个任务（更新 gtd-capture 技能文档）
  剩余: 2 个高优先级任务
  进度: 33%

proj_hkms:
  本周完成: 1 个任务（Excel切片任务改为 waiting）
  活跃: 2 个任务
  waiting: 3 个任务
  进度: 20%

proj_obsidian:
  本周完成: 2 个任务（阅读报告 + 转化项目）
  活跃: 1 个任务
  进度: 67%
```

#### 2.3 情境分布
```
📍 情境分布

@coding:   8 个任务（67%）
@office:   1 个任务（8%）
@weekend:  1 个任务（8%）
无情境:    2 个任务（17%）

建议: 2 个任务未分配情境，建议补充
```

---

### 3. 智能建议（Smart Suggestions）

#### 3.1 需要关注的任务
```
⚠️ 需要关注的任务

1. "hkms项目讨论OpenClaw集成需求"（waiting 5 天）
   └─ 建议: 是否需要跟进或激活？

2. "阅读关于Agent模式的报告"（active 7 天）
   └─ 建议: 已创建 7 天，是否开始阅读？

3. "调查hkms回答问题的提示词没有指定语言"（waiting 10 天）
   └─ 建议: 是否需要激活或更新状态？
```

#### 3.2 项目建议
```
💡 项目建议

1. proj_hkms 有 3 个 waiting 任务
   └─ 建议: 检查这些任务是否可以激活或需要跟进

2. proj_gtd_skills 有 2 个高优先级任务
   └─ 建议: 优先处理 "开发 gtd-organize 技能" 和 "开发 gtd-review 技能"
```

#### 3.3 下周建议
```
📅 下周建议

🔥 高优先级:
  - 开发 gtd-organize 技能
  - 开发 gtd-review 技能

📋 中等优先级:
  - 研究CAD文件转换
  - 创建笔记卡片技能

⏳ 需要跟进:
  - hkms waiting 任务（3个）
```

---

### 4. 回顾清单检查（Review Checklist）

#### 4.1 标准回顾流程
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

## 输出格式

### 标准周回顾报告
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

## 脚本需求

### 1. 查询脚本

#### check-inbox.sh
```bash
# 检查收件箱状态
bash scripts/check-inbox.sh
# 返回: 未处理任务数量 + 任务列表
```

#### check-projects.sh
```bash
# 检查项目健康状态
bash scripts/check-projects.sh
# 返回: 每个项目的状态、任务数、是否有下一步行动
```

#### get-weekly-stats.sh
```bash
# 获取本周统计数据
bash scripts/get-weekly-stats.sh --week current
# 返回: 完成数、新增数、完成率、平均用时
```

#### get-context-distribution.sh
```bash
# 获取情境分布
bash scripts/get-context-distribution.sh
# 返回: 各情境的任务数量
```

### 2. 报告生成脚本

#### generate-weekly-report.sh
```bash
# 生成周回顾报告
bash scripts/generate-weekly-report.sh
# 返回: 完整的 Markdown 格式报告
```

#### get-suggestions.sh
```bash
# 获取智能建议
bash scripts/get-suggestions.sh
# 返回: 需要关注的任务、项目建议、下周建议
```

---

## 与其他技能的协作

| 技能 | 协作方式 |
|-----|---------|
| gtd-capture | Review 发现需要捕获的新任务时调用 |
| gtd-clarify | Review 发现未处理任务时建议澄清 |
| gtd-complete | Review 统计已完成任务数据 |
| gtd-common | 共享数据查询和验证功能 |

---

## 待办事项

- [ ] 创建 check-inbox.sh 脚本
- [ ] 创建 check-projects.sh 脚本
- [ ] 创建 get-weekly-stats.sh 脚本
- [ ] 创建 generate-weekly-report.sh 脚本
- [ ] 创建 get-suggestions.sh 脚本
- [ ] 编写 SKILL.md 文档
- [ ] 设置每周定时回顾任务（cron）

---

## 附录：GTD 每周回顾标准流程

1. **清空收件箱** - 确保所有收集到的任务都已处理
2. **回顾 Next Actions** - 确认每个任务都是可执行的
3. **回顾 Projects** - 检查每个项目是否有下一步行动
4. **回顾 Waiting** - 跟进等待中的任务
5. **回顾 Someday/Maybe** - 决定是否有任务可以激活
6. **回顾 Reference** - 整理参考资料
7. **清理已完成** - 归档 completed 任务
8. **设定下周目标** - 根据回顾结果规划下周

---

创建时间: 2026-04-04
创建者: Evelyn
版本: 1.0
