# Agent Swarm - OpenClaw 配置示例
# 
# 将此配置添加到 OpenClaw 的 crontab 中
# 或者使用 OpenClaw 的 cron 工具创建定时任务

# 方式 1: 使用 cron 工具创建
# 在 OpenClaw 中运行:
# /cron add agent-monitor "*/10 * * * *" "Run-Script monitor-agents.ps1"

# 方式 2: 在 heartbeat 中检查
# 编辑 HEARTBEAT.md 添加:
# - Check agent-swarm status

# Cron 表达式说明:
# */10 * * * *  = 每 10 分钟
# 0 * * * *     = 每小时整点
# 0 9 * * *     = 每天早上 9:00

# 推荐的 cron 任务:

$CronJobs = @(
    @{
        name = "agent-swarm-monitor"
        schedule = "*/10 * * * *"  # 每 10 分钟
        script = "./scripts/cron-monitor.ps1"
        description = "监控 Agent 状态，更新任务进度"
    },
    @{
        name = "agent-swarm-cleanup"  
        schedule = "0 2 * * *"  # 每天凌晨 2:00
        script = "./scripts/cleanup-worktrees.ps1"
        description = "清理已完成的 worktrees 和旧任务"
    },
    @{
        name = "agent-swarm-daily-report"
        schedule = "0 9 * * *"  # 每天早上 9:00
        script = "./scripts/daily-report.ps1"
        description = "发送每日 Agent 活动报告"
    }
)

# 打印配置
$CronJobs | ForEach-Object {
    Write-Host "Cron Job: $($_.name)" -ForegroundColor Cyan
    Write-Host "  Schedule: $($_.schedule)"
    Write-Host "  Script: $($_.script)"
    Write-Host "  Description: $($_.description)"
    Write-Host ""
}
