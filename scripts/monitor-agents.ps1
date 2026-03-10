# Agent Swarm Monitor - Windows PowerShell Compatible
# 检查所有运行中的 Agent 任务状态

param([switch]$Verbose)

$ErrorActionPreference = "Continue"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $ScriptDir
$TasksFile = Join-Path $RepoRoot ".agent-tasks\tasks.json"

Write-Host "Agent Swarm Monitor - $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Gray

# 加载任务
if (-not (Test-Path $TasksFile)) {
    Write-Host "No tasks file found" -ForegroundColor Yellow
    Write-Host "HEARTBEAT_OK"
    exit 0
}

$tasksJson = Get-Content $TasksFile -Raw
$tasks = $tasksJson | ConvertFrom-Json

if (-not $tasks.tasks -or $tasks.tasks.Count -eq 0) {
    Write-Host "No tasks recorded" -ForegroundColor Green
    Write-Host "HEARTBEAT_OK"
    exit 0
}

# 筛选活跃任务
$activeTasks = @()
foreach ($t in $tasks.tasks) {
    if ($t.status -eq "running" -or $t.status -eq "reviewing") {
        $activeTasks += $t
    }
}

if ($activeTasks.Count -eq 0) {
    Write-Host "No active tasks" -ForegroundColor Green
    Write-Host "HEARTBEAT_OK"
    exit 0
}

Write-Host "Active tasks: $($activeTasks.Count)" -ForegroundColor Yellow
Write-Host ""

foreach ($task in $activeTasks) {
    Write-Host "Task: $($task.id)" -ForegroundColor White
    Write-Host "   Status: $($task.status)" -ForegroundColor Gray
    Write-Host "   Agent: $($task.agent)" -ForegroundColor Gray
    
    if ($task.pid) {
        $proc = Get-Process -Id $task.pid -ErrorAction SilentlyContinue
        if ($proc) {
            Write-Host "   Process: Running (PID: $($task.pid))" -ForegroundColor Green
        } else {
            Write-Host "   Process: Not running" -ForegroundColor Yellow
        }
    }
    Write-Host ""
}

Write-Host "HEARTBEAT_OK"
