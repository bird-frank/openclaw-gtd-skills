# OpenClaw 功能扩展规划参考报告

> **研究日期**: 2026-03-04  
> **研究目标**: 为规划"如何扩展OpenClaw功能"提供全面的架构参考报告

---

## 目录

1. [OpenClaw概述](#1-openclaw概述)
2. [典型使用场景](#2-典型使用场景)
3. [可扩展组件架构](#3-可扩展组件架构)
   - 3.1 [Skills（技能）](#31-skills技能)
   - 3.2 [Hooks（钩子）](#32-hooks钩子)
   - 3.3 [Heartbeat（心跳）](#33-heartbeat心跳)
   - 3.4 [Cron（定时任务）](#34-cron定时任务)
   - 3.5 [Session（会话管理）](#35-session会话管理)
4. [Bootstrap文件扩展](#4-bootstrap文件扩展)
5. [官方文档与参考资料](#5-官方文档与参考资料)

---

## 1. OpenClaw概述

**OpenClaw** 是一个开源的个人AI助手框架，由 **Peter Steinberger**（@steipete）创建。它的核心理念是：**"The AI that actually does things"** —— 一个能够真正执行任务的AI助手。

### 核心特性

| 特性 | 描述 |
|------|------|
| **多平台支持** | WhatsApp、Telegram、Discord、Slack、Signal、iMessage 等 |
| **本地运行** | 代码和数据完全在用户本地控制 |
| **持久记忆** | 支持Markdown文件形式的长期记忆 |
| **技能扩展** | 通过Skills系统扩展功能 |
| **自动化** | 支持Heartbeat和Cron两种自动化机制 |
| **多智能体** | 支持多个隔离的智能体实例 |
| **开源** | 完全开源，支持自定义修改 |

### 架构理念

OpenClaw采用**TypeScript**编写，设计为可hackable（可修改）的框架。它不是封闭的商业产品，而是用户可以完全控制和理解的开源系统。

**官方描述**:
> "OpenClaw is the AI that actually does things. It runs on your devices, in your channels, with your rules."

---

## 2. 典型使用场景

### 2.1 个人助理场景

根据用户反馈和官方文档，OpenClaw的典型使用场景包括：

| 场景 | 功能 |
|------|------|
| **邮件管理** | 清理收件箱、自动发送邮件、邮件摘要 |
| **日程管理** | 日历事件提醒、会议安排、日程冲突检测 |
| **任务自动化** | 定期健康检查、文件备份、报告生成 |
| **信息聚合** | 天气、新闻、股票价格等日常信息汇总 |
| **出行辅助** | 航班值机、导航、行程安排 |

### 2.2 工作流自动化

- **代码审查**: 通过subagent执行代码分析和PR审查
- **项目监控**: 监控GitHub仓库、Sentry错误日志
- **文档生成**: 自动总结文档、生成报告
- **数据同步**: 在不同服务间同步数据

### 2.3 多用户/团队协作

- 通过多智能体路由，不同团队成员可使用独立的AI助手
- 支持Broadcast Groups进行群组消息广播
- 可在Discord等平台上实现多角色分工

---

## 3. 可扩展组件架构

### 3.1 Skills（技能）

**Skills** 是OpenClaw的核心扩展机制，允许用户为AI助手添加新功能。

#### 技能发现机制

技能从三个位置自动发现（按优先级排序）：

```
1. Workspace Skills: <workspace>/skills/       (最高优先级)
2. Managed Skills:   ~/.openclaw/skills/       (用户安装)
3. Bundled Skills:   <openclaw>/dist/skills/   (系统内置)
```

#### SKILL.md 格式

每个技能目录必须包含 `SKILL.md` 文件：

```yaml
---
name: skill-name
description: "技能描述"
metadata:
  openclaw:
    emoji: "🔧"
    requires:
      bins: ["git", "node"]
      env: ["API_KEY"]
---

# 技能名称

## 功能描述
详细说明该技能提供的功能...

## 配置
- 需要的环境变量
- 需要的配置文件

## 使用方法
如何使用该技能...
```

#### 技能注册与管理

```bash
# 查看已安装技能
openclaw skills list

# 查看符合条件的技能
openclaw skills list --eligible

# 获取技能详情
openclaw skills info <name>

# 检查技能状态
openclaw skills check
```

#### ClawHub 技能仓库

官方技能托管在 **ClawHub** (https://clawhub.com)：
- 用户可以搜索、安装、更新技能
- 支持通过npm方式安装技能包
- 社区可以贡献和分享自定义技能

**官方文档**:
- https://docs.openclaw.ai/concepts/skills
- https://docs.openclaw.ai/cli/skills

---

### 3.2 Hooks（钩子）

**Hooks** 提供事件驱动的自动化系统，在特定事件发生时执行自定义脚本。

#### 钩子类型

| 事件类型 | 描述 |
|----------|------|
| **Command Events** | `/new`, `/reset`, `/stop` 等命令事件 |
| **Agent Events** | `agent:bootstrap` 等智能体生命周期事件 |
| **Gateway Events** | `gateway:startup` 等网关事件 |
| **Message Events** | `message:received`, `message:sent` 等消息事件 |
| **Session Events** | `session:start`, `session:end` 等会话事件 |

#### 钩子发现目录

```
1. Workspace Hooks:  <workspace>/hooks/       (最高优先级)
2. Managed Hooks:    ~/.openclaw/hooks/       (用户安装)
3. Bundled Hooks:    <openclaw>/dist/hooks/   (系统内置)
```

#### HOOK.md 格式

```yaml
---
name: my-hook
description: "钩子描述"
metadata:
  openclaw:
    emoji: "🔗"
    events: ["command:new", "command:reset"]
    requires:
      bins: ["node"]
---
```

#### 系统内置钩子

| 钩子名称 | 功能 |
|----------|------|
| **session-memory** | 在`/new`命令时保存会话上下文到记忆 |
| **bootstrap-extra-files** | 在`agent:bootstrap`时注入额外引导文件 |
| **command-logger** | 记录所有命令事件到日志文件 |
| **boot-md** | 网关启动时运行 `BOOT.md` |

#### 钩子管理CLI

```bash
# 列出钩子
openclaw hooks list

# 启用钩子
openclaw hooks enable session-memory

# 禁用钩子
openclaw hooks disable command-logger

# 安装钩子包
openclaw hooks install <path-or-spec>

# 更新钩子
openclaw hooks update <id>
```

**官方文档**:
- https://docs.openclaw.ai/automation/hooks
- https://docs.openclaw.ai/cli/hooks

---

### 3.3 Heartbeat（心跳）

**Heartbeat** 是OpenClaw的定期任务机制，在**主会话**中以固定间隔运行。

#### 核心特性

| 特性 | 说明 |
|------|------|
| **运行位置** | 主会话中 |
| **默认间隔** | 30分钟（或1小时用于Anthropic OAuth） |
| **目的** | 定期检查需要关注的事项 |
| **响应契约** | 无事时回复 `HEARTBEAT_OK` |

#### 使用场景

- **批量检查**: 在一个周期内检查邮箱、日历、天气、通知等
- **上下文感知**: 使用完整的主会话上下文做出智能决策
- **低API成本**: 一次heartbeat比多个独立的cron任务更便宜
- **智能抑制**: 无事时不发送消息

#### HEARTBEAT.md 配置

```markdown
## Heartbeat Checklist
- 检查邮箱紧急邮件
- 查看日历2小时内的事件
- 如果后台任务完成，总结结果
- 如果空闲超过8小时，发送简短问候
```

#### 配置选项

```json5
{
  agents: {
    defaults: {
      heartbeat: {
        every: "30m",
        target: "last",
        activeHours: {
          start: "08:00",
          end: "22:00"
        },
        prompt: "Read HEARTBEAT.md if it exists...",
        ackMaxChars: 300
      }
    }
  }
}
```

#### Heartbeat vs Cron 对比

| 特性 | Heartbeat | Cron |
|------|-----------|------|
| 运行位置 | 主会话 | 独立会话 |
| 定时精度 | 允许漂移（约30分钟） | 精确时间 |
| 上下文 | 完整主会话上下文 | 干净或无上下文 |
| 适用场景 | 批量检查、低精度任务 | 精确时间、独立任务 |
| 成本 | 较低（单次多任务） | 每个任务独立运行 |

**官方文档**:
- https://docs.openclaw.ai/gateway/heartbeat
- https://docs.openclaw.ai/automation/cron-vs-heartbeat

---

### 3.4 Cron（定时任务）

**Cron** 是OpenClaw的精确调度系统，支持在**独立会话**或**主会话**中运行任务。

#### 执行模式

| 模式 | 描述 |
|------|------|
| **Main Session** | 在主会话中作为系统事件运行 |
| **Isolated Session** | 在独立的 `cron:<jobId>` 会话中运行 |

#### 调度类型

1. **at**: 一次性定时任务（ISO 8601时间戳）
2. **every**: 固定间隔（毫秒）
3. **cron**: 5/6字段Cron表达式，支持时区

#### 核心配置

```json5
{
  cron: {
    enabled: true,
    runLog: {
      maxBytes: "50mb",
      keepLines: 10000
    }
  }
}
```

#### CLI 命令

```bash
# 添加定时任务
openclaw cron add \
  --name "Morning brief" \
  --cron "0 7 * * *" \
  --tz "America/Los_Angeles" \
  --session isolated \
  --message "Summarize overnight updates." \
  --announce \
  --channel slack

# 一次性提醒
openclaw cron add \
  --name "Reminder" \
  --at "20m" \
  --session main \
  --system-event "Meeting in 10 minutes" \
  --wake now \
  --delete-after-run

# 查看任务状态
openclaw cron status
openclaw cron list
openclaw cron runs --id <jobId>
```

#### 负载均衡

- 整点任务自动分散在0-5分钟窗口内
- 可通过 `--stagger` 自定义分散窗口
- `--exact` 强制精确时间执行

#### 交付模式

| 模式 | 说明 |
|------|------|
| **announce** | 向目标频道发送摘要（隔离任务默认） |
| **webhook** | POST到指定URL |
| **none** | 仅内部执行，不发送消息 |

**官方文档**:
- https://docs.openclaw.ai/automation/cron-jobs
- https://docs.openclaw.ai/automation/cron-vs-heartbeat
- https://docs.openclaw.ai/automation/troubleshooting

---

### 3.5 Session（会话管理）

**Session** 是OpenClaw的状态管理核心，负责维护对话历史和上下文。

#### 会话键格式

```
agent:<agentId>:main              # 主会话
agent:<agentId>:dm:<peerId>       # 直接消息（按DM范围设置）
agent:<agentId>:<channel>:dm:<peerId>  # 按频道+用户隔离
cron:<jobId>                      # Cron任务会话
hook:<uuid>                       # Webhook会话
node-<nodeId>                     # 节点会话
```

#### 会话隔离模式（DM Scope）

```json5
{
  session: {
    dmScope: "per-channel-peer"  // 推荐用于多用户设置
  }
}
```

| 模式 | 描述 |
|------|------|
| **main** (默认) | 所有DM共享主会话 |
| **per-peer** | 按发送者ID隔离 |
| **per-channel-peer** | 按频道+发送者隔离 |
| **per-account-channel-peer** | 按账户+频道+发送者隔离 |

#### 会话维护

```bash
# 查看会话列表
openclaw sessions
openclaw sessions --all-agents

# 会话清理
openclaw sessions cleanup --dry-run
openclaw sessions cleanup --enforce
```

#### Sub-Agent（子智能体）

OpenClaw支持从主会话派生子智能体：

```
agent:<agentId>:subagent:<uuid>                    # 一级子智能体
agent:<agentId>:subagent:<uuid>:subagent:<uuid>    # 二级子智能体（嵌套）
```

**特性**:
- 并行执行长时间任务
- 隔离的会话上下文
- 支持嵌套深度配置（`maxSpawnDepth`）
- 支持Thread绑定（Discord等频道）

#### ACP Harness 支持

OpenClaw支持通过 **ACP（Agent Control Protocol）** 调用外部智能体：
- Claude Code
- Codex CLI
- Gemini CLI

通过 `sessions_spawn` 工具指定 `runtime: "acp"` 即可。

#### Slash 命令

```bash
/subagents list
/subagents spawn <agentId> <task>
/focus <session>
/unfocus
/agents
```

**官方文档**:
- https://docs.openclaw.ai/concepts/session
- https://docs.openclaw.ai/tools/subagents
- https://docs.openclaw.ai/cli/sessions

---

## 4. Bootstrap文件扩展

### 4.1 引导文件概述

Bootstrap文件位于智能体工作区，在每次会话开始时注入到系统提示中。

### 4.2 标准引导文件

| 文件 | 用途 | 加载时机 |
|------|------|----------|
| **AGENTS.md** | 智能体操作指令和记忆规则 | 每次会话 |
| **SOUL.md** | 角色人格、语气、边界 | 每次会话 |
| **USER.md** | 用户信息、称呼方式 | 每次会话 |
| **IDENTITY.md** | 智能体名称、头像、emoji | 每次会话 |
| **TOOLS.md** | 本地工具使用说明 | 每次会话 |
| **HEARTBEAT.md** | Heartbeat检查清单 | Heartbeat运行时 |
| **BOOT.md** | 网关启动检查清单 | 网关启动时 |
| **BOOTSTRAP.md** | 首次运行仪式 | 仅首次运行 |

### 4.3 引导文件注入限制

```json5
{
  agents: {
    defaults: {
      bootstrapMaxChars: 20000,      // 单个文件限制
      bootstrapTotalMaxChars: 150000  // 总注入限制
    }
  }
}
```

- 大文件会被截断并标记 `TRUNCATED`
- 缺失文件会注入 `MISSING` 标记
- 空文件被跳过

### 4.4 扩展引导文件

通过 `bootstrap-extra-files` 钩子可以注入额外的引导文件：

```bash
openclaw hooks enable bootstrap-extra-files
```

配置方式：

```json5
{
  hooks: {
    internal: {
      entries: {
        "bootstrap-extra-files": {
          enabled: true,
          config: {
            files: [
              "/path/to/extra/AGENTS.md",
              "~/shared/TOOLS.md"
            ]
          }
        }
      }
    }
  }
}
```

### 4.5 禁用引导文件

```json5
{
  agent: {
    skipBootstrap: true  // 完全禁用引导文件创建
  }
}
```

**官方文档**:
- https://docs.openclaw.ai/concepts/agent-workspace
- https://docs.openclaw.ai/concepts/context

---

## 5. 官方文档与参考资料

### 5.1 官方资源

| 资源 | 链接 |
|------|------|
| **官方网站** | https://openclaw.ai |
| **GitHub** | https://github.com/openclaw/openclaw |
| **官方文档** | https://docs.openclaw.ai |
| **ClawHub** | https://clawhub.com |
| **文档索引** | https://docs.openclaw.ai/llms.txt |

### 5.2 核心文档页面

#### 概念文档
- https://docs.openclaw.ai/concepts/agent - 智能体运行时
- https://docs.openclaw.ai/concepts/agent-loop - 智能体循环
- https://docs.openclaw.ai/concepts/agent-workspace - 智能体工作区
- https://docs.openclaw.ai/concepts/architecture - 网关架构
- https://docs.openclaw.ai/concepts/context - 上下文管理
- https://docs.openclaw.ai/concepts/memory - 记忆系统
- https://docs.openclaw.ai/concepts/multi-agent - 多智能体路由
- https://docs.openclaw.ai/concepts/session - 会话管理
- https://docs.openclaw.ai/concepts/features - 功能概览

#### 自动化文档
- https://docs.openclaw.ai/automation/hooks - 钩子系统
- https://docs.openclaw.ai/automation/cron-jobs - Cron任务
- https://docs.openclaw.ai/automation/cron-vs-heartbeat - Cron vs Heartbeat
- https://docs.openclaw.ai/automation/troubleshooting - 故障排除

#### 网关文档
- https://docs.openclaw.ai/gateway/heartbeat - Heartbeat配置
- https://docs.openclaw.ai/gateway/configuration-reference - 配置参考

#### CLI文档
- https://docs.openclaw.ai/cli/skills - 技能CLI
- https://docs.openclaw.ai/cli/hooks - 钩子CLI
- https://docs.openclaw.ai/cli/sessions - 会话CLI
- https://docs.openclaw.ai/cli/cron - Cron CLI

#### 工具文档
- https://docs.openclaw.ai/tools/subagents - 子智能体

### 5.3 相关项目

| 项目 | 链接 | 说明 |
|------|------|------|
| OpenClaw | https://github.com/openclaw/openclaw | 核心项目 |
| mcporter | https://github.com/steipete/mcporter | MCP集成桥接器 |
| ClawHub | https://clawhub.com | 技能仓库 |

### 5.4 DeepWiki 页面

**DeepWiki** 搜索结果显示:
- deepwiki.com 上确实存在 OpenClaw 相关页面
- 页面正在加载中（实时同步GitHub内容）
- 建议直接访问 GitHub 获取最新文档

### 5.5 研究来源

本次研究使用了以下信息来源：

1. **OpenClaw 官方文档** (docs.openclaw.ai) - 主要来源
2. **OpenClaw GitHub 仓库** (github.com/openclaw) - 项目代码和README
3. **ClawHub 官网** (clawhub.com) - 技能仓库信息
4. **OpenClaw 官方网站** (openclaw.ai) - 产品描述和用户案例

---

## 总结

OpenClaw 提供了丰富的扩展机制：

1. **Skills** 用于添加新的工具功能
2. **Hooks** 用于事件驱动的自动化
3. **Heartbeat** 用于定期批量检查
4. **Cron** 用于精确时间调度
5. **Session** 和 **Sub-Agents** 用于复杂的任务编排
6. **Bootstrap 文件** 用于自定义智能体行为

这些组件共同构成了一个灵活、可扩展的个人AI助手框架。

---

*报告生成时间: 2026-03-04*  
*研究任务: OpenClaw功能扩展规划*