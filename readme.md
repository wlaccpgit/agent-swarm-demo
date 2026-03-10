# Agent Swarm 系统

基于 OpenClaw 的 AI Agent 集群编排系统。

## 📖 架构概览

```
┌─────────────────────────────────────────────────────────────┐
│                         用户层                               │
│                    (你 - 发起任务)                           │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                     编排层 (OpenClaw)                        │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ 业务上下文    │  │ 任务拆解     │  │ Agent 选择   │      │
│  │ - 会议记录    │  │ - 生成 Prompt │  │ - Codex     │      │
│  │ - 客户信息    │  │ - 精确指令    │  │ - Claude    │      │
│  │ - 历史决策    │  │              │  │ - Gemini    │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ 监控         │  │ 重试机制     │  │ 通知         │      │
│  │ - 进程状态    │  │ - 动态调整   │  │ - PR 就绪   │      │
│  │ - PR 检查    │  │ - Prompt 优化 │  │ - 失败告警  │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    执行层 (Agents)                           │
│                                                              │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐   │
│  │ Codex    │  │ Claude   │  │ Gemini   │  │ 更多...  │   │
│  │ worktree │  │ worktree │  │ worktree │  │          │   │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘   │
│                                                              │
│  每个 Agent:                                                 │
│  - 独立的 git worktree                                       │
│  - 独立的分支                                                 │
│  - 只读代码，不接触业务数据                                    │
└─────────────────────────────────────────────────────────────┘
```

## 🚀 快速开始

### 1. 启动新任务

```powershell
# 使用指定 Agent
./scripts/agent.ps1 start "feat-billing" "添加账单导出功能" -Agent codex

# 自动选择最佳 Agent
./scripts/agent.ps1 start "fix-login" "修复登录页面样式" -AutoSelect
```

### 2. 查看状态

```powershell
./scripts/agent.ps1 status
```

### 3. 检查 PR 就绪

```powershell
./scripts/check-pr-ready.ps1 -PRNumber 42
```

### 4. 清理

```powershell
# 预览清理内容
./scripts/agent.ps1 cleanup -DryRun

# 实际清理
./scripts/agent.ps1 cleanup
```

## 📂 目录结构

```
agent-swarm/
├── .agent-tasks/
│   ├── tasks.json          # 任务状态追踪
│   ├── monitor.log         # 监控日志
│   └── *.pid               # Agent 进程 ID
│
├── scripts/
│   ├── agent.ps1           # 统一命令入口
│   ├── start-agent.ps1     # 启动 Agent
│   ├── monitor-agents.ps1  # 监控状态
│   ├── select-agent.ps1    # 选择最佳 Agent
│   ├── generate-prompt.ps1 # 生成详细 Prompt
│   ├── check-pr-ready.ps1  # 检查 PR 状态
│   ├── cleanup-worktrees.ps1
│   ├── cron-monitor.ps1    # Cron 监控脚本
│   └── cron-setup.ps1      # Cron 配置
│
├── worktrees/              # Agent 工作目录
│   ├── feat-xxx/           # 功能分支 worktree
│   └── fix-xxx/            # 修复分支 worktree
│
├── src/                    # 示例项目代码
│   ├── index.js
│   └── features/
│
└── README.md
```

## 🤖 Agent 选择策略

| Agent | 适合任务 | 特点 |
|-------|---------|------|
| **Codex** | 后端、API、重构、复杂 bug | 彻底但慢 |
| **Claude Code** | 前端、组件、快速修复 | 速度快 |
| **Gemini** | 设计、样式、UI | 有设计审美 |

## ✅ PR 就绪条件

一个 PR 被认为"准备就绪"需要满足：

1. ✅ PR 已创建
2. ✅ 分支无冲突（与 main 同步）
3. ✅ CI 全部通过
4. ✅ 至少 1 个 approve
5. ✅ 如果有 UI 改动，必须包含截图

## 🔄 监控机制

### Cron 监控（每 10 分钟）

```powershell
# 检查项：
# - Agent 进程是否存活
# - PR 是否已创建
# - CI 状态如何
# - Review 状态如何
```

### 重试机制

任务失败时：
1. 分析失败原因
2. 调整 Prompt（添加更多上下文）
3. 最多重试 3 次

## 📊 任务状态

| 状态 | 说明 |
|------|------|
| `running` | Agent 正在执行 |
| `reviewing` | PR 已创建，等待 review |
| `ready` | PR 通过所有检查，可以合并 |
| `failed` | 任务失败 |
| `completed` | 已合并到 main |

## 🔔 通知

当 PR 准备就绪时，系统会发送通知：
- Telegram（如果配置）
- 控制台输出
- 日志文件

## ⚙️ 配置

编辑 `.agent-tasks/tasks.json`:

```json
{
  "config": {
    "maxConcurrentAgents": 4,
    "maxRetries": 3,
    "checkIntervalMs": 600000,
    "defaultAgent": "codex"
  }
}
```

## 🔗 与 OpenClaw 集成

### 作为 OpenClaw Skill 使用

将此目录作为一个 skill，OpenClaw 可以：
- 自动读取业务上下文
- 生成精确的 Agent prompt
- 监控所有 Agent 进度
- 失败时调整策略重试

### 配置 Cron

在 OpenClaw 中设置 cron：

```javascript
// 每 10 分钟监控
{
  "name": "agent-swarm-monitor",
  "schedule": "*/10 * * * *",
  "command": "pwsh -File ./scripts/cron-monitor.ps1"
}
```

## 💡 最佳实践

1. **明确任务描述** - 越具体，Agent 越容易成功
2. **提供上下文** - 告诉 Agent 客户是谁、为什么需要这个功能
3. **信任自动化** - 让 Agent 跑完整个流程，只在 PR ready 时 review
4. **学习失败** - 记录每次失败的原因，优化 prompt

---

Inspired by: [OpenClaw + Codex/Claude Code Agent Swarm](https://zhuanlan.zhihu.com/p/2010127051726792220)
