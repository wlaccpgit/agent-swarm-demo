#Requires -Version 7.0
<#
.SYNOPSIS
    Agent Swarm 统一命令入口

.DESCRIPTION
    管理 Agent 集群的命令行工具

.EXAMPLE
    ./agent.ps1 start "feat-templates" "实现自定义模板功能" -Agent codex
    ./agent.ps1 status
    ./agent.ps1 cleanup
#>

param(
    [Parameter(Position=0)]
    [ValidateSet("start", "status", "list", "cleanup", "select")]
    [string]$Command = "status",

    [Parameter(Position=1)]
    [string]$TaskId,

    [Parameter(Position=2)]
    [string]$Description,

    [string]$Agent,
    [string]$Model,
    [string]$Priority = "medium",
    [switch]$AutoSelect,
    [switch]$DryRun,
    [switch]$Verbose
)

$ScriptDir = $PSScriptRoot

function Show-Help {
    Write-Host @"
Agent Swarm - 统一命令入口

用法:
    ./agent.ps1 start <task-id> <description> [options]
    ./agent.ps1 status
    ./agent.ps1 list
    ./agent.ps1 cleanup [--dry-run]
    ./agent.ps1 select <description>

命令:
    start       启动新的 Agent 任务
    status      查看所有任务状态
    list        列出所有任务
    cleanup     清理已完成的 worktrees
    select      分析任务选择最佳 Agent

选项:
    -Agent <name>       指定 Agent (codex, claude-code, gemini)
    -Model <model>      指定模型
    -Priority <level>   优先级
    -AutoSelect         自动选择最佳 Agent
    -DryRun             只显示会做什么，不实际执行

示例:
    ./agent.ps1 start "feat-billing" "添加账单导出功能" -Agent codex
    ./agent.ps1 start "fix-login" "修复登录页面样式" -AutoSelect
    ./agent.ps1 status
    ./agent.ps1 cleanup --dry-run

"@
}

switch ($Command) {
    "start" {
        if (-not $TaskId -or -not $Description) {
            Write-Host "❌ TaskId and Description are required for start command" -ForegroundColor Red
            Show-Help
            exit 1
        }
        
        # 自动选择 Agent
        if ($AutoSelect -and -not $Agent) {
            $selection = & "$ScriptDir/select-agent.ps1" -TaskDescription $Description -Verbose:$Verbose
            $Agent = $selection.agent
        }
        
        $params = @{
            TaskId = $TaskId
            Description = $Description
            Agent = if ($Agent) { $Agent } else { "codex" }
            Priority = $Priority
        }
        if ($Model) { $params.Model = $Model }
        
        & "$ScriptDir/start-agent.ps1" @params
    }
    
    "status" {
        & "$ScriptDir/monitor-agents.ps1" -Verbose:$Verbose
    }
    
    "list" {
        $TasksFile = Join-Path (Split-Path -Parent $ScriptDir) ".agent-tasks/tasks.json"
        if (Test-Path $TasksFile) {
            $tasks = Get-Content $TasksFile | ConvertFrom-Json
            
            Write-Host "📋 All Tasks" -ForegroundColor Cyan
            Write-Host "==============" -ForegroundColor Gray
            
            $tasks.tasks | Format-Table -Property id, agent, status, @{N='Started';E={$_.startedAt.Substring(0,16)}}, branch -AutoSize
            
            Write-Host ""
            Write-Host "Total: $($tasks.tasks.Count) tasks" -ForegroundColor Gray
        } else {
            Write-Host "No tasks found" -ForegroundColor Yellow
        }
    }
    
    "cleanup" {
        $params = @{ DryRun = $DryRun }
        & "$ScriptDir/cleanup-worktrees.ps1" @params
    }
    
    "select" {
        if (-not $Description) {
            Write-Host "❌ Description is required for select command" -ForegroundColor Red
            exit 1
        }
        & "$ScriptDir/select-agent.ps1" -TaskDescription $Description -Verbose:$Verbose
    }
    
    default {
        Show-Help
    }
}
