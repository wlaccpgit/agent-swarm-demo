#!/usr/bin/env pwsh
# OpenClaw Cron: Agent Swarm Monitor
# 每 10 分钟检查所有 Agent 状态

param(
    [string]$RepoRoot = "C:\Users\wlxia\.openclaw\workspace\agent-swarm"
)

$ErrorActionPreference = "Continue"
$LogFile = Join-Path $RepoRoot ".agent-tasks\monitor.log"

function Write-Log {
    param($message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] $message"
    Add-Content -Path $LogFile -Value $logEntry -Encoding utf8
    Write-Host $logEntry
}

Write-Log "=== Agent Swarm Monitor Started ==="

try {
    Push-Location $RepoRoot
    
    $TasksFile = Join-Path $RepoRoot ".agent-tasks\tasks.json"
    
    if (-not (Test-Path $TasksFile)) {
        Write-Log "No tasks file found, exiting"
        exit 0
    }
    
    $tasks = Get-Content $TasksFile | ConvertFrom-Json
    $runningTasks = $tasks.tasks | Where-Object { $_.status -eq "running" }
    
    Write-Log "Found $($runningTasks.Count) running tasks"
    
    foreach ($task in $runningTasks) {
        Write-Log "Checking task: $($task.id)"
        
        # 检查进程
        if ($task.pid) {
            $process = Get-Process -Id $task.pid -ErrorAction SilentlyContinue
            if (-not $process) {
                Write-Log "Task $($task.id) process not running, checking for PR..."
                
                # 检查 PR
                $pr = gh pr list --head $task.branch --json number,state 2>$null | ConvertFrom-Json
                
                if ($pr -and $pr.number) {
                    Write-Log "PR #$($pr.number) found for task $($task.id)"
                    $task.status = "reviewing"
                    $task.prNumber = $pr.number
                } else {
                    Write-Log "No PR found for task $($task.id), marking as failed"
                    $task.status = "failed"
                    $task.completedAt = (Get-Date -AsUTC).ToString("o")
                    
                    # 检查是否需要重试
                    if ($task.retries -lt 3) {
                        Write-Log "Task $($task.id) will be retried (attempt $($task.retries + 1)/3)"
                        # TODO: 实现重试逻辑
                    }
                }
            } else {
                Write-Log "Task $($task.id) process still running (PID: $($task.pid))"
            }
        }
        
        # 检查 review 状态
        if ($task.status -eq "reviewing" -and $task.prNumber) {
            $prInfo = gh pr view $task.prNumber --json state,mergeable,statusCheckRollup 2>$null | ConvertFrom-Json
            
            if ($prInfo.mergeable -eq "MERGEABLE") {
                $allChecksPassed = ($prInfo.statusCheckRollup | Where-Object { $_.conclusion -ne "SUCCESS" }).Count -eq 0
                
                if ($allChecksPassed) {
                    Write-Log "PR #$($task.prNumber) is ready! (CI passed, no conflicts)"
                    $task.status = "ready"
                    
                    # 通知
                    Write-Log "NOTIFICATION: PR #$($task.prNumber) for task $($task.id) is ready for review!"
                }
            }
        }
    }
    
    # 保存更新
    $tasks | ConvertTo-Json -Depth 10 | Out-File $TasksFile -Encoding utf8
    Write-Log "Tasks file updated"
    
} catch {
    Write-Log "ERROR: $_"
} finally {
    Pop-Location
}

Write-Log "=== Monitor Run Complete ==="
