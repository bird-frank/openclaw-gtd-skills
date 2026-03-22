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

## 许可证

MIT
