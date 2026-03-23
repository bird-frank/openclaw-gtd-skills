# Agent Instructions

Guidelines for AI agents working in this codebase.

# Project Summary

通过OpenClaw，根据GTD（Get Things Down）的原则、流程和方法为用户管理任务、项目和待办事项。

# 技术栈

## Python app

- python 3.11

# 目录结构

```
{project-root}/
  skills/           # 一组可发布/复用的 OpenClaw skills
  app/              # Python 应用本体（被 skills 通过 CLI 调用）。用于管理数据库，存储任务、项目等数据。
  openclaw-ext/     # 对 OpenClaw 的扩展（配置、插件、示例等）
  docs/             # 面向用户文档
  dev_docs/         # 面向开发者的文档，或计划文档
  tests/            # 统一测试代码
  reference/        # 参考资料
  pyproject.toml    # for Python应用
  README.md
```

# Reference

Read these documents only when necessary.

- [Agent Skill Specification](https://agentskills.io/specification)
- [OpenClaw skill](https://docs.openclaw.ai/tools/skills)
- [GTD Introduction](./docs/gtd.md)
