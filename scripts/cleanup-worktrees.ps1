#Requires -Version 7.0
<#
.SYNOPSIS
    清理已完成/失败的 worktrees

.DESCRIPTION
    - 删除已合并分支的 worktree
    - 清理失败的 task 记录
    - 保留最近 N 天的历史记录
#>

param(
    [int]$KeepDays = 7,
    [switch]$Force,
    [switch]$DryRun
)

$ErrorActionPreference = "Continue"

$ScriptDir = Split-Path -Parent $PSScriptRoot
$RepoRoot = Split-Path -Parent $ScriptDir
$TasksFile = Join-Path $RepoRoot ".agent-tasks/tasks.json"
$WorktreesPath = Join-Path $RepoRoot "worktrees"

Write-Host "🧹 Cleaning up agent worktrees..." -ForegroundColor Cyan
Write-Host "   Keep days: $KeepDays" -ForegroundColor Gray
Write-Host "   Dry run: $DryRun" -ForegroundColor Gray
Write-Host ""

# 加载任务
$tasks = Get-Content $TasksFile | ConvertFrom-Json
$originalCount = $tasks.tasks.Count

$toRemove = @()
$toKeep = @()

$cutoffDate = (Get-Date).AddDays(-$KeepDays)

foreach ($task in $tasks.tasks) {
    $shouldRemove = $false
    
    # 已完成的任务
    if ($task.status -in @("completed", "failed")) {
        $taskDate = [DateTime]::Parse($task.completedAt ?? $task.startedAt)
        if ($taskDate -lt $cutoffDate) {
            $shouldRemove = $true
        }
    }
    
    if ($shouldRemove) {
        $toRemove += $task
    } else {
        $toKeep += $task
    }
}

Write-Host "Tasks to process:" -ForegroundColor Yellow
Write-Host "   Total: $originalCount" -ForegroundColor Gray
Write-Host "   Keeping: $($toKeep.Count)" -ForegroundColor Gray
Write-Host "   Removing: $($toRemove.Count)" -ForegroundColor Gray
Write-Host ""

# 清理 worktrees
foreach ($task in $toRemove) {
    $worktreePath = $task.worktree
    
    if ($worktreePath -and (Test-Path $worktreePath)) {
        Write-Host "   Removing worktree: $($task.id)" -ForegroundColor Yellow
        
        if (-not $DryRun) {
            Push-Location $RepoRoot
            try {
                git worktree remove $worktreePath --force 2>$null
                Remove-Item -Recurse -Force $worktreePath -ErrorAction SilentlyContinue
                Write-Host "      ✅ Removed" -ForegroundColor Green
            } catch {
                Write-Host "      ⚠️ Failed to remove: $_" -ForegroundColor Yellow
            } finally {
                Pop-Location
            }
        } else {
            Write-Host "      [DRY RUN] Would remove" -ForegroundColor Gray
        }
    }
    
    # 删除分支（如果已合并或强制）
    if ($Force -or $task.status -eq "completed") {
        Write-Host "   Deleting branch: $($task.branch)" -ForegroundColor Yellow
        if (-not $DryRun) {
            git branch -D $task.branch 2>$null
            git push origin --delete $task.branch 2>$null
        }
    }
}

# 更新任务文件
if (-not $DryRun -and $toRemove.Count -gt 0) {
    $tasks.tasks = $toKeep
    $tasks.history += $toRemove
    $tasks | ConvertTo-Json -Depth 10 | Out-File $TasksFile -Encoding utf8
    Write-Host ""
    Write-Host "✅ Tasks file updated" -ForegroundColor Green
}

Write-Host ""
Write-Host "Cleanup complete!" -ForegroundColor Green
