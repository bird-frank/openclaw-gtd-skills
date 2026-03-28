# GTD Skills Test Suite

统一测试代码，包含单元测试、集成测试、端到端测试和模型评估。

## 目录结构

```
tests/
├── README.md                          # 本文档
├── unit/                              # 单元测试
│   └── gtd-capture/
│       ├── test-basic.sh
│       ├── test-time.sh
│       ├── test-priority.sh
│       └── test-validation.sh
├── integration/                       # 集成测试
│   ├── framework/
│   │   ├── test-framework.sh
│   │   └── test-helpers.sh
│   └── test-gtd-flow.sh
├── e2e/                              # 端到端工作流测试
│   ├── scenarios/
│   │   └── evals.json
│   └── results/
│       └── iteration-1/
└── evaluation/                       # 综合评估
    ├── skill-level/                  # Skill级别评估
    │   ├── framework/
    │   ├── capture/
    │   ├── clarify/
    │   ├── complete/
    │   └── run-all.sh
    ├── model/                        # 模型评估
    │   ├── framework/
    │   ├── test-cases/
    │   └── run-eval.sh
    └── results/                      # 所有评估结果
        ├── gtd-capture/
        │   └── iteration-1/
        │       ├── benchmark.json
        │       ├── benchmark.md
        │       └── eval-report.html
        ├── gtd-clarify/
        │   └── iteration-1/
        ├── gtd-complete/
        │   └── iteration-1/
        └── end-to-end/
            └── iteration-1/
                └── end-to-end-report.md
```

## 快速开始

### 运行单元测试

```bash
# 运行所有单元测试
bash tests/unit/run-all.sh

# 运行特定skill测试
bash tests/unit/gtd-capture/test-basic.sh
```

### 运行集成测试

```bash
bash tests/integration/test-gtd-flow.sh
```

### 运行端到端测试

```bash
# 运行所有E2E场景
bash tests/e2e/run-all.sh
```

### 运行Skill评估

```bash
# 运行综合skill评估
bash tests/evaluation/skill-level/run-all.sh

# 评估特定skill
bash tests/evaluation/skill-level/run-skill.sh gtd-capture
```

### 运行模型评估

```bash
# 运行基于模型的评估
bash tests/evaluation/model/run-eval.sh
```

## 测试分类

### 1. 单元测试 (`tests/unit/`)

测试单个skill组件：
- **gtd-capture**: 任务创建、时间解析、优先级处理
- **gtd-clarify**: 状态流转、项目分解
- **gtd-complete**: 任务完成、批量操作

### 2. 集成测试 (`tests/integration/`)

测试skills之间的交互：
- 完整流程: Capture → Clarify → Complete
- 跨skill数据一致性
- 错误处理和边界情况

### 3. 端到端测试 (`tests/e2e/`)

测试完整用户场景：
- 简单任务生命周期
- 项目分解流程
- 多轮澄清对话

### 4. Skill评估 (`tests/evaluation/skill-level/`)

综合skill评估：
- 通过率指标
- 数据结构验证
- 工作流合规性

### 5. 模型评估 (`tests/evaluation/model/`)

基于LLM的评估：
- 意图识别
- 实体提取
- 工具调用准确性
- 响应质量

## 评估结果

所有评估结果保存在 `tests/evaluation/results/`：

```bash
# 查看HTML报告
open tests/evaluation/results/gtd-capture/iteration-1/eval-report.html

# 阅读markdown报告
cat tests/evaluation/results/end-to-end/iteration-1/end-to-end-report.md
```

### 当前评估结果摘要

| Skill | With Skills | Without Skills | 关键发现 |
|-------|:-----------:|:--------------:|----------|
| gtd-capture | 100% | 53% | 技能对模糊输入至关重要 |
| end-to-end | 92% | 100% | 基线端到端流程更自然 |

查看完整报告：
- [gtd-capture评估报告](evaluation/results/gtd-capture/iteration-1/benchmark.md)
- [端到端评估报告](evaluation/results/end-to-end/iteration-1/end-to-end-report.md)

## 添加新测试

### 添加单元测试

1. 在 `tests/unit/<skill>/` 创建测试文件
2. 引用测试框架：`source "$SCRIPT_DIR/../framework/test-framework.sh"`
3. 使用断言函数：`assert_equals`, `assert_contains` 等
4. 添加到 `run-all.sh`

### 添加E2E场景

1. 添加场景到 `tests/e2e/scenarios/evals.json`
2. 定义步骤：Capture → Clarify → Complete
3. 为每个步骤添加expectations
4. 运行 `bash tests/e2e/run-all.sh`

## CI/CD集成

```bash
#!/bin/bash
set -e

echo "Running unit tests..."
bash tests/unit/run-all.sh

echo "Running integration tests..."
bash tests/integration/test-gtd-flow.sh

echo "Running E2E tests..."
bash tests/e2e/run-all.sh

echo "All tests passed!"
```
