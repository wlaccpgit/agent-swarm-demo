#Requires -Version 7.0
<#
.SYNOPSIS
    选择最佳 Agent 执行任务

.DESCRIPTION
    根据任务类型自动选择合适的 Agent
    - 后端/重构/Bug -> Codex
    - 前端/UI -> Claude Code  
    - 设计/样式 -> Gemini
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$TaskDescription,

    [switch]$Verbose
)

$ErrorActionPreference = "Stop"

# Agent 特长映射
$AgentStrengths = @{
    "codex" = @{
        keywords = @("backend", "api", "database", "refactor", "bug", "fix", "logic", "server", "auth", "payment", "billing", "complex", "multi-file")
        description = "后端逻辑、复杂 bug、多文件重构、API 设计"
    }
    "claude-code" = @{
        keywords = @("frontend", "ui", "component", "react", "vue", "css", "html", "page", "button", "form", "modal", "quick", "simple")
        description = "前端工作、组件开发、快速修复"
    }
    "gemini" = @{
        keywords = @("design", "style", "layout", "animation", "responsive", "beautiful", "pretty", "ux", "theme", "color")
        description = "UI 设计、样式、动画、响应式布局"
    }
}

function Get-Agent-Score {
    param($agent, $description)
    
    $desc = $description.ToLower()
    $strengths = $AgentStrengths[$agent]
    $score = 0
    $matchedKeywords = @()
    
    foreach ($keyword in $strengths.keywords) {
        if ($desc -match $keyword) {
            $score += 1
            $matchedKeywords += $keyword
        }
    }
    
    return @{
        score = $score
        matched = $matchedKeywords
    }
}

Write-Host "🎯 Analyzing task for optimal agent selection..." -ForegroundColor Cyan
Write-Host "   Task: $TaskDescription" -ForegroundColor Gray
Write-Host ""

# 计算每个 Agent 的分数
$scores = @{}
foreach ($agent in $AgentStrengths.Keys) {
    $result = Get-Agent-Score -agent $agent -description $TaskDescription
    $scores[$agent] = $result
    
    if ($Verbose) {
        Write-Host "   $agent : $($result.score) points" -ForegroundColor Gray
        if ($result.matched) {
            Write-Host "      Matched: $($result.matched -join ', ')" -ForegroundColor DarkGray
        }
    }
}

# 选择最高分的 Agent
$bestAgent = $scores.Keys | Sort-Object { $scores[$_].score } -Descending | Select-Object -First 1

if ($scores[$bestAgent].score -eq 0) {
    # 没有匹配，使用默认
    $bestAgent = "codex"
    Write-Host "   No strong match, using default: codex" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "✅ Selected Agent: $bestAgent" -ForegroundColor Green
Write-Host "   Specialty: $($AgentStrengths[$bestAgent].description)" -ForegroundColor Gray

if ($scores[$bestAgent].matched) {
    Write-Host "   Matched keywords: $($scores[$bestAgent].matched -join ', ')" -ForegroundColor Gray
}

# 返回结果
return @{
    agent = $bestAgent
    score = $scores[$bestAgent].score
    matched = $scores[$bestAgent].matched
}
