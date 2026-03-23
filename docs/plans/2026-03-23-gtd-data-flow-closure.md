# GTD Skills 数据流闭环修复计划

> **目标**: 修复 gtd-capture 与 gtd-complete 之间的数据流缺口，建立完整的 GTD 闭环
> **策略**: 采用单文件统一存储（tasks.jsonl），简化数据模型
> **日期**: 2026-03-23

---

## 核心决策

### 数据存储方案
- **单文件存储**: 所有活跃任务存储在 `tasks.jsonl`，通过 `status` 字段区分阶段
- **归档分离**: 已完成任务移动到 `archive/completed.jsonl`
- **项目定义**: `projects.jsonl` 独立存储项目信息

### project_id 生成规则
```
project_id = "proj_" + normalized_name

规范化规则:
1. 中文 → 保留（或转拼音，可选）
2. 空格 → 下划线
3. 大写 → 小写
4. 保留: 字母、数字、下划线
5. 去除: 特殊字符
6. 截断: 最长 50 字符
7. 冲突处理: 添加数字后缀 _2, _3...

示例:
- "销售跟进" → "proj_xiao_shou_gen_jin" (用户可覆盖为 "proj_sales")
- "网站重设计" → "proj_wang_zhan_zhong_she_ji" (用户可覆盖为 "proj_website")
```

---

## 任务清单

### Phase 1: 创建 gtd-common Skill（数据契约） ✅ COMPLETED

- [x] **Task 1.1**: 创建 `skills/gtd-common/schemas/task.json`
  - 定义 Task Schema（id, content, status, project_id, context, priority, created_at, completed_at, completion_note）

- [x] **Task 1.2**: 创建 `skills/gtd-common/schemas/project.json`
  - 定义 Project Schema（id, name, goal, created_at, status）

- [x] **Task 1.3**: 创建 `skills/gtd-common/scripts/constants.sh`
  - 定义状态值常量（STATUS_UNPROCESSED, STATUS_ACTIVE, STATUS_COMPLETED 等）
  - 定义文件路径常量（TASKS_FILE, PROJECTS_FILE, COMPLETED_FILE 等）

- [x] **Task 1.4**: 创建 `skills/gtd-common/scripts/validate.sh`
  - 验证 JSON 是否符合 Task/Project Schema

- [x] **Task 1.5**: 创建 `skills/gtd-common/SKILL.md`
  - 文档化数据契约、字段定义、使用方式

---

### Phase 2: 删除 gtd-capture 越界代码

- [ ] **Task 2.1**: 删除 `skills/gtd-capture/scripts/complete.sh`
  - 该脚本超出 capture skill 的职责范围

- [ ] **Task 2.2**: 更新 `skills/gtd-capture/SKILL.md`
  - 移除 complete.sh 的引用
  - 更新 2-Minute Rule 部分：直接设置 status="completed"，而非调用脚本

---

### Phase 3: 更新 gtd-capture 存储逻辑

- [x] **Task 3.1**: 更新 `skills/gtd-capture/SKILL.md` 数据 Schema 部分
  - 移除嵌套的 `parsed` 对象，扁平化为顶层字段
  - 添加 `project_id`, `context`, `completed_at`, `completion_note` 字段
  - 更新状态值枚举（unprocessed, clarifying, active, waiting, someday, completed）

- [x] **Task 3.2**: 更新 Step 4 存储示例代码
  - 修改所有 record 示例，使用新的扁平化 schema

- [ ] **Task 3.3**: 更新项目上下文检测部分
  - 说明如何存储 project_id（规范化格式）
  - 说明如何自动创建 projects.jsonl 记录（草稿状态）

- [ ] **Task 3.4**: 创建 `skills/gtd-capture/scripts/create-project.sh`
  - 根据项目名称生成 project_id
  - 检查冲突，添加数字后缀
  - 创建 projects.jsonl 记录

---

### Phase 4: 更新 gtd-complete 使用共享契约

- [ ] **Task 4.1**: 更新 `skills/gtd-complete/scripts/find-task.sh`
  - 改为查询 `tasks.jsonl`（不再查询 inbox + next_actions）
  - 添加 source gtd-common/scripts/constants.sh

- [ ] **Task 4.2**: 更新 `skills/gtd-complete/scripts/complete-task.sh`
  - 改为查询 `tasks.jsonl`
  - 使用 gtd-common 常量
  - 归档时移动到 `archive/completed.jsonl`

- [ ] **Task 4.3**: 更新 `skills/gtd-complete/scripts/get-project-progress.sh`
  - 改为查询 `tasks.jsonl` 中 status != "completed" 且 project_id 匹配的任务
  - 使用 gtd-common 常量

- [ ] **Task 4.4**: 更新 `skills/gtd-complete/scripts/get-completion-stats.sh`
  - 改为查询 `archive/completed.jsonl`
  - 使用 gtd-common 常量

- [ ] **Task 4.5**: 创建 `skills/gtd-complete/scripts/complete-batch.sh`
  - 批量标记任务完成

---

### Phase 5: 创建测试

- [ ] **Task 5.1**: 创建 `tests/integration/test_gtd_flow.sh`
  - 测试完整流程: capture → complete → archive
  - 测试项目创建和关联
  - 测试数据一致性

---

### Phase 6: 更新文档

- [ ] **Task 6.1**: 创建/更新 `dev_docs/architecture.md`
  - 说明新的单文件存储架构
  - 说明 skills 职责划分
  - 说明数据流

---

## 文件变更汇总

### 新增文件
```
skills/gtd-common/
├── SKILL.md
├── schemas/
│   ├── task.json
│   └── project.json
└── scripts/
    ├── constants.sh
    └── validate.sh

skills/gtd-capture/scripts/
└── create-project.sh

skills/gtd-complete/scripts/
└── complete-batch.sh

tests/integration/
└── test_gtd_flow.sh
```

### 修改文件
```
skills/gtd-capture/SKILL.md
skills/gtd-complete/scripts/find-task.sh
skills/gtd-complete/scripts/complete-task.sh
skills/gtd-complete/scripts/get-project-progress.sh
skills/gtd-complete/scripts/get-completion-stats.sh
```

### 删除文件
```
skills/gtd-capture/scripts/complete.sh
```

---

## 数据流（目标状态）

```
用户输入
    ↓
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│ gtd-capture  │───►│  tasks.jsonl │───►│ gtd-complete │
│              │    │              │    │              │
│ - 检测项目   │    │ - status     │    │ - 查询任务   │
│ - 创建项目   │    │ - project_id │    │ - 标记完成   │
│ - 存储任务   │    │              │    │ - 归档       │
└──────────────┘    └──────────────┘    └──────────────┘
       │                                          │
       ▼                                          ▼
projects.jsonl                            archive/completed.jsonl
```

---

## 关键设计点

1. **单文件存储**: 所有活跃任务在 `tasks.jsonl`，通过 `status` 区分阶段
2. **项目自动创建**: capture 检测项目时，自动创建 projects.jsonl 记录
3. **共享契约**: gtd-common 提供 schema、常量、验证工具
4. **职责清晰**: capture 负责创建，complete 负责归档，organize 留待后续实现
