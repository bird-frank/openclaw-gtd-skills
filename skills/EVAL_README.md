# GTD Skills 评估指南

本目录包含使用 `skill-creator` 评估框架对 GTD 技能进行端到端评估的配置。

## 评估框架说明

这是 **OpenClaw skill-creator** 标准评估格式，特点：
- 使用 `expectations`（人工可验证的描述）而非 `assertions`（机器断言）
- 支持 with_skill vs without_skill 对比评估
- 通过 `eval-viewer` 生成交互式HTML报告
- 支持多轮迭代优化

## 文件结构

```
skills/
├── gtd-capture/
│   ├── evals/
│   │   └── evals.json          # 6个测试用例
│   └── eval-workspace/
│       └── iteration-1/        # 评估工作目录
├── gtd-clarify/
│   ├── evals/
│   │   └── evals.json          # 8个测试用例
│   └── eval-workspace/
│       └── iteration-1/
└── gtd-complete/
    ├── evals/
    │   └── evals.json          # 12个测试用例
    └── eval-workspace/
        └── iteration-1/
```

## 评估流程

### 1. 准备环境

确保已安装 `skill-creator` 工具：
```bash
# skill-creator 路径
SKILL_CREATOR="/Users/guxiaofeng/.agents/skills/skill-creator"
```

### 2. 运行单轮评估

#### 步骤 1：并行启动测试

对每个测试用例，同时启动两个子agent：
- **with_skill**: 带技能运行
- **without_skill**: 基线运行（无技能）

```bash
# 示例：运行 gtd-capture eval-1
# Subagent 1 (with_skill):
#   - 读取 skills/gtd-capture/SKILL.md
#   - 执行 prompt: "明天下午3点提醒我给客户发提案，高优先级"
#   - 保存结果到 eval-workspace/iteration-1/eval-1-with_skill/

# Subagent 2 (without_skill):
#   - 不带任何技能
#   - 执行相同 prompt
#   - 保存结果到 eval-workspace/iteration-1/eval-1-without_skill/
```

#### 步骤 2：评分

```bash
# 使用 grader agent 评估 expectations
# 读取 eval-workspace/iteration-1/eval-*/ 的输出
# 生成 grading.json
```

#### 步骤 3：聚合结果

```bash
python -m $SKILL_CREATOR/scripts/aggregate_benchmark \
  skills/gtd-capture/eval-workspace/iteration-1 \
  --skill-name gtd-capture
```

这会生成 `benchmark.json` 和 `benchmark.md`

#### 步骤 4：启动查看器

```bash
python $SKILL_CREATOR/eval-viewer/generate_review.py \
  skills/gtd-capture/eval-workspace/iteration-1 \
  --skill-name "gtd-capture" \
  --benchmark skills/gtd-capture/eval-workspace/iteration-1/benchmark.json
```

浏览器将打开，显示：
- **Outputs 标签页**: 每个测试用例的输入/输出对比
- **Benchmark 标签页**: 统计数据（通过率、时间、token）

#### 步骤 5：用户反馈

在查看器中为每个测试用例输入反馈，点击 "Submit All Reviews" 保存到 `feedback.json`

### 3. 完整评估脚本（概念）

由于需要 subagent 支持，实际执行需要类似以下流程：

```python
# 伪代码示例
for skill in ["gtd-capture", "gtd-clarify", "gtd-complete"]:
    evals = load_evals(f"skills/{skill}/evals/evals.json")
    
    for eval_case in evals:
        # 并行启动两个子agent
        with_skill_task = spawn_subagent(
            skill_path=f"skills/{skill}",
            prompt=eval_case["prompt"],
            output_dir=f"eval-workspace/iteration-1/eval-{eval_case['id']}-with_skill"
        )
        
        without_skill_task = spawn_subagent(
            skill_path=None,  # 无技能
            prompt=eval_case["prompt"],
            output_dir=f"eval-workspace/iteration-1/eval-{eval_case['id']}-without_skill"
        )
        
        # 等待两者完成，捕获 timing 数据
        wait_for_completion([with_skill_task, without_skill_task])
    
    # 评分和生成报告
    run_grader(skill)
    aggregate_benchmark(skill)
    launch_viewer(skill)
```

## 测试用例统计

| Skill | 测试数 | 主要场景 |
|-------|--------|----------|
| gtd-capture | 6 | 时间解析、优先级、2分钟规则、澄清、英文 |
| gtd-clarify | 8 | 收件箱处理、状态流转、项目分解、委托 |
| gtd-complete | 12 | 精确匹配、模糊匹配、批量、项目进度、错误处理 |

## 当前状态

✅ **evals.json 已准备就绪**（符合 skill-creator 标准格式）

⏳ **待执行评估**（需要 subagent 环境）：
- 运行 with_skill / without_skill 对比测试
- 生成 benchmark 报告
- 启动 eval-viewer

## 注意事项

1. **Subagent 要求**: skill-creator 评估框架需要 Claude Code 或支持 subagent 的环境
2. **时间数据**: 评估运行时注意捕获 `total_tokens` 和 `duration_ms`（仅运行时可用）
3. **基线对比**: without_skill 基线用于对比，展示技能带来的提升
4. **迭代优化**: 可以基于 feedback.json 改进技能后重新运行（iteration-2, iteration-3...）

## 相关文档

- `skill-creator/references/schemas.md` - JSON schema 定义
- `skill-creator/agents/grader.md` - 评分者代理指南
- `skill-creator/agents/analyzer.md` - 结果分析指南
