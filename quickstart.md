# Agent Swarm - 快速开始指南 (Claude Code)

## ✅ 已配置

- **默认 Agent**: Claude Code
- **Claude Code 版本**: 2.1.63 ✓
- **Cron 监控**: 每 10 分钟自动检查任务状态

## 🚀 立即试用

### 方式 1: 启动 Claude Code Agent

```powershell
cd agent-swarm

# 启动一个任务
./scripts/start-claude-agent.ps1 `
  -TaskId "demo-hello" `
  -Description "在 src/features/hello.js 创建一个简单的问候模块，导出 sayHello(name) 函数"
```

### 方式 2: 通过 OpenClaw (推荐)

直接告诉我：
> "启动一个 Agent 实现用户登录功能"

我会自动：
1. 选择合适的 Agent (Claude Code)
2. 生成详细的 prompt
3. 创建 worktree 和分支
4. 启动 Agent 后台运行
5. 监控进度

## 📋 任务状态

| 状态 | 说明 |
|------|------|
| running | Agent 正在工作 |
| reviewing | PR 已创建，等待检查 |
| ready | PR 可以合并 |
| completed | 已合并 |

## 🔔 通知

Cron 每 10 分钟自动检查，PR 就绪时会通知你。

## 🎯 示例任务

```powershell
# 1. 添加功能
./scripts/start-claude-agent.ps1 `
  -TaskId "feat-export" `
  -Description "为 BillingService 添加 CSV 导出功能"

# 2. 修复问题
./scripts/start-claude-agent.ps1 `
  -TaskId "fix-templates" `
  -Description "完成 TemplateService 的 CRUD 方法实现"

# 3. 添加测试
./scripts/start-claude-agent.ps1 `
  -TaskId "test-billing" `
  -Description "为 BillingService 编写单元测试"
```

## 📊 查看状态

```powershell
# 查看所有任务
./scripts/agent.ps1 status

# 列出任务
./scripts/agent.ps1 list
```

## 🧹 清理

```powershell
# 预览清理
./scripts/agent.ps1 cleanup -DryRun

# 实际清理
./scripts/agent.ps1 cleanup
```
