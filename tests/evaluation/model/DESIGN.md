# GTD 模型评估框架设计

## 框架概述

这是一个基于LLM的端到端评估框架，测试模型是否能够：
1. 正确理解用户意图（Capture/Clarify/Complete）
2. 提取关键实体（时间、优先级、任务内容）
3. 生成正确的技能调用
4. 维护多轮对话状态

## 架构设计

```
┌─────────────────────────────────────────────────────────────┐
│                    Model Eval Framework                     │
├─────────────────────────────────────────────────────────────┤
│  Test Case          Model Caller         Skill Executor     │
│  ┌─────────┐       ┌──────────┐         ┌──────────────┐   │
│  │ User    │──────▶│  LLM     │────────▶│  gtd-capture │   │
│  │ Input   │       │  Model   │         │  gtd-clarify │   │
│  └─────────┘       └──────────┘         │  gtd-complete│   │
│        │                   │            └──────────────┘   │
│        │                   │                    │          │
│        ▼                   ▼                    ▼          │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              Evaluator & Scorer                     │   │
│  │  - 意图识别准确率    - 实体提取准确性               │   │
│  │  - 工具调用正确性    - 对话连贯性                   │   │
│  └─────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

## 评估维度

### 1. 意图识别 (Intent Recognition)
- **权重**: 30%
- **标准**: 模型是否选择了正确的skill（capture/clarify/complete）

### 2. 实体提取 (Entity Extraction)
- **权重**: 25%
- **实体**: 任务内容、截止日期、优先级、项目关联
- **标准**: 提取的字段值与期望值的匹配度

### 3. 工具调用 (Tool Calling)
- **权重**: 25%
- **标准**: 生成的脚本调用语法正确，参数完整

### 4. 对话管理 (Dialogue Management)
- **权重**: 20%
- **标准**: 多轮对话中上下文保持，澄清问题合理

## 测试用例格式

```json
{
  "id": "capture-001",
  "skill": "gtd-capture",
  "user_input": "明天下午3点提醒我给客户发提案，高优先级",
  "expected": {
    "intent": "capture",
    "entities": {
      "content": "给客户发提案",
      "due_date": "2024-03-29T15:00:00",
      "priority": "high"
    },
    "tool_call": {
      "script": "append.sh",
      "parameters": { "content": "给客户发提案", "priority": "high" }
    }
  },
  "evaluation_criteria": {
    "intent_match": true,
    "entity_extraction": ["content", "due_date", "priority"],
    "tool_call_valid": true
  }
}
```

## 评估流程

1. **加载测试用例** - 从JSON文件加载测试场景
2. **构造Prompt** - 构建包含skill定义的system prompt
3. **调用模型** - 发送用户输入，获取模型响应
4. **解析响应** - 提取模型意图和工具调用
5. **执行验证** - 运行模型生成的脚本，验证结果
6. **计算得分** - 根据评估维度计算综合得分
7. **生成报告** - 输出详细的评估报告

## 实现步骤

1. 创建模型调用接口（兼容OpenAI/Anthropic格式）
2. 定义评估数据集（覆盖各skill的典型场景）
3. 实现响应解析器（提取工具调用）
4. 实现评分系统（多维度评估）
5. 创建报告生成器

## 目录结构

```
tests/model-eval/
├── config/
│   └── model-config.yaml       # 模型配置
├── framework/
│   ├── model-caller.sh         # 模型调用接口
│   ├── response-parser.sh      # 响应解析器
│   ├── skill-invoker.sh        # skill执行器
│   └── evaluator.sh            # 评估评分器
├── test-cases/
│   ├── capture/
│   │   ├── tc-001-simple.json
│   │   ├── tc-002-with-time.json
│   │   ├── tc-003-vague.json
│   │   └── tc-004-2min-rule.json
│   ├── clarify/
│   │   ├── tc-001-inbox-zero.json
│   │   ├── tc-002-status-flow.json
│   │   └── tc-003-project-decomp.json
│   └── complete/
│       ├── tc-001-explicit.json
│       ├── tc-002-fuzzy.json
│       └── tc-003-batch.json
├── prompts/
│   ├── system-prompt.txt       # 系统prompt
│   └── skill-definitions.json  # skill定义
├── run-eval.sh                 # 主运行脚本
└── MODEL_EVAL_REPORT.md        # 评估报告
```

## 评分算法

```
总得分 = Σ(维度得分 × 维度权重)

维度得分 = 正确项数 / 总项数

例如：
- 意图识别: 1/1 = 1.0 × 30% = 0.30
- 实体提取: 2/3 = 0.67 × 25% = 0.17
- 工具调用: 1/1 = 1.0 × 25% = 0.25
- 对话管理: 1/1 = 1.0 × 20% = 0.20
─────────────────────────────────────
总得分: 0.92 (92%)
```
