# App

Python 应用本体，被 skills 通过 CLI 调用。

负责：
- 数据库管理
- 任务、项目等数据存储
- 核心业务逻辑

## 结构

```
app/
  __init__.py
  cli.py          # CLI 入口
  models/         # 数据模型
  services/       # 业务逻辑
  db/             # 数据库相关
```
