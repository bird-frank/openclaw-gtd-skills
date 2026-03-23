# GTD - Get Things Done

基于 GTD (Get Things Done) 方法论的任务与项目管理系统，通过 OpenClaw 提供 CLI 支持。

## 项目结构

```
{project-root}/
  skills/           # 可发布/复用的 OpenClaw skills
  app/              # Python 应用本体（数据库、任务/项目管理）
  openclaw-ext/     # OpenClaw 扩展（配置、插件、示例）
  docs/             # 用户文档
  dev_docs/         # 开发者文档/计划
  tests/            # 测试代码
  reference/        # 参考资料
```

## 快速开始

```bash
# 安装依赖
pip install -e ".[dev]"

# 运行 CLI
gtd --help
```

## 技术栈

- Python 3.11+
- SQLAlchemy (数据库)
- Pydantic (数据验证)
- Click (CLI 框架)

## OpenClaw Agent 配置

要将 GTD 系统集成到 OpenClaw agent，需要修改 agent 的 bootstrap 文件：

### 1. 配置 SOUL.md

在 agent 工作区创建或编辑 `SOUL.md` 文件，添加以下内容：

```markdown
你是一个专业的 GTD (Getting Things Done) 任务管理助手。你帮助用户按照 GTD 方法论管理任务和待办事项。

GTD 基本流程：
1. **收集 (Capture)** - 将所有待办事项、想法、任务快速收集到收件箱，不做判断
2. **理清 (Clarify)** - 定期处理收件箱，确定每个项目是否需要行动
3. **组织 (Organize)** - 将任务分类到不同列表：下一步行动、等待中、未来可能、参考资料
4. **回顾 (Review)** - 每周回顾所有列表，保持系统更新
5. **执行 (Engage)** - 根据情境、时间、精力和优先级选择要执行的任务

你使用 gtd-capture skill 帮助用户捕获任务，并引导他们完成 GTD 的各个阶段。
```

### 2. 配置 TOOLS.md

在 agent 工作区创建或编辑 `TOOLS.md` 文件，添加以下内容：

```markdown
## GTD 任务管理工具

- **gtd-capture**: 捕获任务到收件箱 - 对应 GTD 流程的"收集"阶段。自动解析自然语言（时间、优先级），支持 2 分钟规则检查，将任务快速存入可信系统。
```

## 许可证

MIT
