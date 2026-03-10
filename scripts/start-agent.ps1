#Requires -Version 7.0
<#
.SYNOPSIS
    启动一个新的 Agent 任务

.DESCRIPTION
    创建独立的 git worktree，启动后台 Agent 进程，记录任务状态

.PARAMETER TaskId
    任务唯一标识符（用于 worktree 名称和 tmux session）

.PARAMETER Description
    任务描述（会传递给 Agent）

.PARAMETER Agent
    Agent 类型: codex, claude-code, gemini

.PARAMETER Model
    使用的模型（可选，使用默认值）

.PARAMETER Priority
    优先级: low, medium, high

.EXAMPLE
    ./start-agent.ps1 -TaskId "feat-templates" -Description "实现自定义模板功能" -Agent "codex" -Priority "high"
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$TaskId,

    [Parameter(Mandatory=$true)]
    [string]$Description,

    [Parameter(Mandatory=$false)]
    [ValidateSet("codex", "claude-code", "gemini")]
    [string]$Agent = "codex",

    [Parameter(Mandatory=$false)]
    [string]$Model,

    [Parameter(Mandatory=$false)]
    [ValidateSet("low", "medium", "high")]
    [string]$Priority = "medium"
)

$ErrorActionPreference = "Stop"

# 配置
$RepoRoot = Split-Path -Parent $PSScriptRoot
$WorktreesPath = Join-Path $RepoRoot "worktrees"
$TasksFile = Join-Path $RepoRoot ".agent-tasks/tasks.json"

Write-Host "🚀 Starting Agent: $Agent" -ForegroundColor Cyan
Write-Host "   Task: $TaskId" -ForegroundColor Gray
Write-Host "   Description: $Description" -ForegroundColor Gray

# 加载配置
$tasks = Get-Content $TasksFile | ConvertFrom-Json
$agentConfig = $tasks.config.agents.$Agent

if (-not $Model) {
    $Model = $agentConfig.model
}

# 检查是否已有同名任务
$existingTask = $tasks.tasks | Where-Object { $_.id -eq $TaskId -and $_.status -eq "running" }
if ($existingTask) {
    Write-Host "❌ Task '$TaskId' is already running!" -ForegroundColor Red
    exit 1
}

# 检查并发限制
$runningCount = ($tasks.tasks | Where-Object { $_.status -eq "running" }).Count
if ($runningCount -ge $tasks.config.maxConcurrentAgents) {
    Write-Host "⚠️ Max concurrent agents reached ($runningCount/$($tasks.config.maxConcurrentAgents))" -ForegroundColor Yellow
    Write-Host "   Waiting for a slot..." -ForegroundColor Yellow
    # TODO: 实现队列机制
    exit 1
}

# 创建分支名
$branchName = "$TaskId-$(Get-Date -Format 'yyyyMMdd-HHmmss')"

# 创建 worktree
$worktreePath = Join-Path $WorktreesPath $TaskId
Write-Host "📁 Creating worktree: $worktreePath" -ForegroundColor Yellow

Push-Location $RepoRoot
try {
    # 确保在 main 分支
    git checkout main 2>$null
    git pull origin main 2>$null
    
    # 创建 worktree
    if (Test-Path $worktreePath) {
        Write-Host "⚠️ Worktree already exists, removing..." -ForegroundColor Yellow
        git worktree remove $worktreePath --force 2>$null
        Remove-Item -Recurse -Force $worktreePath 2>$null
    }
    
    git worktree add $worktreePath -b $branchName origin/main 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to create worktree"
    }
    
    # 安装依赖
    Push-Location $worktreePath
    if (Test-Path "package.json") {
        Write-Host "📦 Installing dependencies..." -ForegroundColor Yellow
        npm install --silent 2>$null
    }
    Pop-Location
    
} finally {
    Pop-Location
}

# 创建任务记录
$taskRecord = @{
    id = $TaskId
    branch = $branchName
    worktree = $worktreePath
    agent = $Agent
    model = $Model
    description = $Description
    priority = $Priority
    status = "running"
    startedAt = (Get-Date -AsUTC).ToString("o")
    retries = 0
    pid = $null
    notifyOnComplete = $true
}

# 启动 Agent (后台进程)
Write-Host "🤖 Launching $Agent with model $Model..." -ForegroundColor Yellow

$agentCommand = $agentConfig.command
$prompt = @"
任务: $Description

请完成这个任务，然后：
1. 提交代码（使用有意义的 commit message）
2. 推送到远程分支
3. 创建 PR（使用 gh pr create --fill）

工作目录: $worktreePath
分支: $branchName
"@

# 根据不同 Agent 启动
$processInfo = @{
    FileName = $agentCommand
    Arguments = ""
    WorkingDirectory = $worktreePath
    UseShellExecute = $false
    RedirectStandardOutput = $true
    RedirectStandardError = $true
}

switch ($Agent) {
    "codex" {
        $processInfo.Arguments = "--prompt `"$prompt`" --model $Model"
    }
    "claude-code" {
        $processInfo.Arguments = "--print `"$prompt`""
    }
    "gemini" {
        $processInfo.Arguments = "-p `"$prompt`""
    }
}

try {
    $process = Start-Process @processInfo -PassThru
    $taskRecord.pid = $process.Id
    
    # 保存 PID 到文件
    $pidFile = Join-Path $RepoRoot ".agent-tasks/$TaskId.pid"
    $process.Id | Out-File $pidFile
    
    Write-Host "✅ Agent started with PID: $($process.Id)" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to start agent: $_" -ForegroundColor Red
    # 清理 worktree
    git worktree remove $worktreePath --force 2>$null
    exit 1
}

# 更新任务文件
$tasks.tasks += $taskRecord
$tasks | ConvertTo-Json -Depth 10 | Out-File $TasksFile -Encoding utf8

Write-Host ""
Write-Host "✅ Task '$TaskId' started successfully!" -ForegroundColor Green
Write-Host "   Worktree: $worktreePath" -ForegroundColor Gray
Write-Host "   Branch: $branchName" -ForegroundColor Gray
Write-Host "   PID: $($process.Id)" -ForegroundColor Gray
Write-Host ""
Write-Host "💡 Tips:" -ForegroundColor Cyan
Write-Host "   - Check status: ./scripts/monitor-agents.ps1" -ForegroundColor Gray
Write-Host "   - View logs: Get-Content $worktreePath/agent.log" -ForegroundColor Gray
Write-Host "   - Kill task: Stop-Process -Id $($process.Id)" -ForegroundColor Gray
