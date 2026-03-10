#Requires -Version 7.0
<#
.SYNOPSIS
    监控所有运行中的 Agent 任务

.DESCRIPTION
    检查每个任务的：
    - 进程是否还在运行
    - 是否已创建 PR
    - CI 状态
    - Review 状态
    
    如果任务完成且通过所有检查，发送通知
#>

param(
    [switch]$Verbose,
    [switch]$Notify
)

$ErrorActionPreference = "Continue"

$ScriptDir = Split-Path -Parent $PSScriptRoot
$RepoRoot = Split-Path -Parent $ScriptDir
$TasksFile = Join-Path $RepoRoot ".agent-tasks/tasks.json"

Write-Host "🔍 Agent Swarm Monitor - $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Gray

# 加载任务
if (-not (Test-Path $TasksFile)) {
    Write-Host "No tasks file found" -ForegroundColor Yellow
    exit 0
}

$tasks = Get-Content $TasksFile | ConvertFrom-Json
$runningTasks = $tasks.tasks | Where-Object { $_.status -eq "running" -or $_.status -eq "reviewing" }

if (-not $runningTasks) {
    Write-Host "No active tasks" -ForegroundColor Green
    exit 0
}

Write-Host "Active tasks: $($runningTasks.Count)" -ForegroundColor Yellow
Write-Host ""

$updated = $false

foreach ($task in $runningTasks) {
    Write-Host "📋 Task: $($task.id)" -ForegroundColor White
    Write-Host "   Status: $($task.status)" -ForegroundColor Gray
    Write-Host "   Agent: $($task.agent) ($($task.model))" -ForegroundColor Gray
    
    # 检查进程是否还在运行
    if ($task.pid) {
        $process = Get-Process -Id $task.pid -ErrorAction SilentlyContinue
        if (-not $process) {
            Write-Host "   ⚠️ Process is not running (PID: $($task.pid))" -ForegroundColor Yellow
            
            # 检查是否创建了 PR
            $pr = gh pr list --head $task.branch --json number,state,url --jq ".[0]" 2>$null | ConvertFrom-Json
            
            if ($pr -and $pr.number) {
                Write-Host "   ✅ PR #$($pr.number) created!" -ForegroundColor Green
                $task.status = "reviewing"
                $task.prNumber = $pr.number
                $task.prUrl = $pr.url
                $updated = $true
            } else {
                Write-Host "   ❌ No PR found - task may have failed" -ForegroundColor Red
                $task.status = "failed"
                $task.completedAt = (Get-Date -AsUTC).ToString("o")
                $updated = $true
            }
        } else {
            Write-Host "   ✅ Process running (PID: $($task.pid))" -ForegroundColor Green
        }
    }
    
    # 如果有 PR，检查状态
    if ($task.prNumber) {
        Write-Host "   Checking PR #$($task.prNumber)..." -ForegroundColor Yellow
        
        # 获取 PR 状态
        $prInfo = gh pr view $task.prNumber --json state,mergeable,statusCheckRollup,reviews --jq "." 2>$null | ConvertFrom-Json
        
        if ($prInfo) {
            $checksPassed = $true
            $checkDetails = @()
            
            # 检查 mergeable
            if ($prInfo.mergeable -eq "MERGEABLE") {
                $checkDetails += "✅ No conflicts"
            } else {
                $checkDetails += "❌ Has conflicts"
                $checksPassed = $false
            }
            
            # 检查 CI
            $ciStatus = $prInfo.statusCheckRollup | Where-Object { $_.conclusion -ne "SUCCESS" }
            if (-not $ciStatus) {
                $checkDetails += "✅ CI passed"
            } else {
                $checkDetails += "❌ CI failing/pending"
                $checksPassed = $false
            }
            
            # 检查 reviews
            $approvedReviews = $prInfo.reviews | Where-Object { $_.state -eq "APPROVED" }
            if ($approvedReviews) {
                $checkDetails += "✅ Reviews approved ($($approvedReviews.Count))"
            }
            
            $checkDetails | ForEach-Object { Write-Host "      $_" -ForegroundColor Gray }
            
            if ($checksPassed -and $approvedReviews) {
                Write-Host "   🎉 PR is READY to merge!" -ForegroundColor Green
                $task.status = "ready"
                $updated = $true
                
                if ($Notify -or $task.notifyOnComplete) {
                    # 发送通知（通过 OpenClaw 的 message 工具或其他方式）
                    Write-Host "   📢 Notification: PR #$($task.prNumber) is ready for review!" -ForegroundColor Cyan
                }
            }
        }
    }
    
    Write-Host ""
}

# 保存更新
if ($updated) {
    $tasks | ConvertTo-Json -Depth 10 | Out-File $TasksFile -Encoding utf8
    Write-Host "Tasks file updated" -ForegroundColor Yellow
}

# 统计
$stats = @{
    running = ($tasks.tasks | Where-Object { $_.status -eq "running" }).Count
    reviewing = ($tasks.tasks | Where-Object { $_.status -eq "reviewing" }).Count
    ready = ($tasks.tasks | Where-Object { $_.status -eq "ready" }).Count
    failed = ($tasks.tasks | Where-Object { $_.status -eq "failed" }).Count
    completed = ($tasks.tasks | Where-Object { $_.status -eq "completed" }).Count
}

Write-Host "Statistics:" -ForegroundColor Cyan
Write-Host "   Running: $($stats.running) | Reviewing: $($stats.reviewing) | Ready: $($stats.ready)" -ForegroundColor Gray
Write-Host "   Failed: $($stats.failed) | Completed: $($stats.completed)" -ForegroundColor Gray
