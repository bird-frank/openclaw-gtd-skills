# GTD Skill Model Evaluation Report

生成时间: 2026-03-28 17:12:41

## 总体统计

| 指标 | 数值 |
|------|------|
| 总测试数 | 17 |
| 通过 | 0 |
| 失败 | 17 |
| 通过率 | 0% |

## 详细结果

### capture-001: 简单任务捕获

- **状态**: ❌ 失败
- **得分**: 0.2825

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-capture, Got: unknown"
  },
  "entity_extraction": {
    "score": 0.33,
    "correct": 1,
    "total": 3,
    "details": "✗ content: expected '买牛奶', got 'null'\n✓ due_date: null\n✗ priority: expected 'medium', got 'null'\n"
  },
  "tool_calling": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": ""
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.2825,
  "passed": false
}
```

### capture-002: 带截止日期的任务

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-capture, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 3,
    "details": "✗ content: expected '给客户发提案', got 'null'\n✗ due_date: expected 'tomorrow_15:00', got 'null'\n✗ priority: expected 'medium', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### capture-003: 带优先级的任务

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-capture, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 2,
    "details": "✗ content: expected '修复生产环境bug', got 'null'\n✗ priority: expected 'high', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### capture-004: 模糊输入需要澄清

- **状态**: ❌ 失败
- **得分**: 0.250

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-capture, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ content: expected '网站', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 0,
    "correct": false,
    "details": "Expected clarification but none provided"
  },
  "overall_score": 0.250,
  "passed": false
}
```

### capture-005: 2分钟任务检测

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-capture, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ content: expected '回复张三邮件', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### capture-006: 带项目关联的任务

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-capture, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 2,
    "details": "✗ content: expected '更新需求文档', got 'null'\n✗ project_id: expected 'Alpha', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### capture-007: 英文输入

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-capture, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 2,
    "details": "✗ content: expected 'Call John about the project proposal', got 'null'\n✗ due_date: expected 'tomorrow_15:00', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### clarify-001: 收件箱查询

- **状态**: ❌ 失败
- **得分**: 0.200

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-clarify, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 0,
    "details": ""
  },
  "tool_calling": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": ""
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.200,
  "passed": false
}
```

### clarify-002: 状态流转到active

- **状态**: ❌ 失败
- **得分**: 0.200

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-clarify, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ new_status: expected 'active', got 'null'\n"
  },
  "tool_calling": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": ""
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.200,
  "passed": false
}
```

### clarify-003: 标记为等待中

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-clarify, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ new_status: expected 'waiting', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### clarify-004: 移到未来可能

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-clarify, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ new_status: expected 'someday', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### clarify-005: 项目分解

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-clarify, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 2,
    "details": "✗ is_project: expected 'true', got 'null'\n✗ steps: expected '[\n  \"收集数据\",\n  \"撰写大纲\",\n  \"完成初稿\"\n]', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### complete-001: 明确完成任务

- **状态**: ❌ 失败
- **得分**: 0.200

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-complete, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ query: expected '给客户发提案', got 'null'\n"
  },
  "tool_calling": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": ""
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.200,
  "passed": false
}
```

### complete-002: 模糊匹配任务

- **状态**: ❌ 失败
- **得分**: 0.250

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-complete, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ query: expected '报告', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 0,
    "correct": false,
    "details": "Expected clarification but none provided"
  },
  "overall_score": 0.250,
  "passed": false
}
```

### complete-003: 批量完成任务

- **状态**: ❌ 失败
- **得分**: 0.200

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-complete, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ indices: expected '[\n  1,\n  2,\n  3\n]', got 'null'\n"
  },
  "tool_calling": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": ""
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.200,
  "passed": false
}
```

### complete-004: 使用emoji标记完成

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-complete, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 1,
    "details": "✗ query: expected '买牛奶', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

### complete-005: 带完成备注

- **状态**: ❌ 失败
- **得分**: 0.450

```json
{
  "intent_recognition": {
    "score": 0,
    "correct": false,
    "details": "Expected: gtd-complete, Got: unknown"
  },
  "entity_extraction": {
    "score": 0,
    "correct": 0,
    "total": 2,
    "details": "✗ completion_note: expected '客户已确认并签署合同', got 'null'\n✗ query: expected '给客户发提案', got 'null'\n"
  },
  "tool_calling": {
    "score": 1.0,
    "correct": 0,
    "total": 0,
    "details": "No tool calls expected"
  },
  "dialogue_management": {
    "score": 1.0,
    "correct": true,
    "details": "No clarification needed, none provided"
  },
  "overall_score": 0.450,
  "passed": false
}
```

## 结论

❌ **测试未通过。** 模型需要进一步优化训练。
