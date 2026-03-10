#Requires -Version 7.0
<#
.SYNOPSIS
    检查 PR 是否准备就绪

.DESCRIPTION
    验证 PR 满足所有"就绪"条件:
    - CI 通过
    - 无冲突
    - 有足够的 approve
    - UI 变更有截图（如果有）
#>

param(
    [Parameter(Mandatory=$true)]
    [int]$PRNumber,

    [switch]$RequireScreenshot,
    [int]$MinApprovals = 1
)

$ErrorActionPreference = "Continue"

Write-Host "🔍 Checking PR #$PRNumber readiness..." -ForegroundColor Cyan
Write-Host ""

# 获取 PR 信息
$pr = gh pr view $PRNumber --json title,state,mergeable,additions,deletions,changedFiles,files,reviews,statusCheckRollup,body 2>$null | ConvertFrom-Json

if (-not $pr) {
    Write-Host "❌ PR #$PRNumber not found" -ForegroundColor Red
    exit 1
}

Write-Host "📋 PR #$PRNumber : $($pr.title)" -ForegroundColor White
Write-Host "   +$($pr.additions) -$($pr.deletions) in $($pr.changedFiles) files" -ForegroundColor Gray
Write-Host ""

$checks = @()
$allPassed = $true

# 检查 1: Mergeable
Write-Host "Checking mergeability..." -ForegroundColor Yellow
if ($pr.mergeable -eq "MERGEABLE") {
    $checks += @{ name = "No conflicts"; passed = $true }
    Write-Host "   ✅ No merge conflicts" -ForegroundColor Green
} else {
    $checks += @{ name = "No conflicts"; passed = $false }
    Write-Host "   ❌ Has merge conflicts" -ForegroundColor Red
    $allPassed = $false
}

# 检查 2: CI Status
Write-Host "Checking CI status..." -ForegroundColor Yellow
$failedChecks = $pr.statusCheckRollup | Where-Object { $_.conclusion -eq "FAILURE" }
$pendingChecks = $pr.statusCheckRollup | Where-Object { $_.conclusion -eq $null }
$passedChecks = $pr.statusCheckRollup | Where-Object { $_.conclusion -eq "SUCCESS" }

if ($failedChecks) {
    Write-Host "   ❌ $($failedChecks.Count) checks failed" -ForegroundColor Red
    $checks += @{ name = "CI passed"; passed = $false }
    $allPassed = $false
} elseif ($pendingChecks) {
    Write-Host "   ⏳ $($pendingChecks.Count) checks pending" -ForegroundColor Yellow
    $checks += @{ name = "CI passed"; passed = $false }
    $allPassed = $false
} else {
    Write-Host "   ✅ All CI checks passed ($($passedChecks.Count))" -ForegroundColor Green
    $checks += @{ name = "CI passed"; passed = $true }
}

# 检查 3: Reviews
Write-Host "Checking reviews..." -ForegroundColor Yellow
$approvedReviews = $pr.reviews | Where-Object { $_.state -eq "APPROVED" }
$changesRequested = $pr.reviews | Where-Object { $_.state -eq "CHANGES_REQUESTED" }

if ($changesRequested) {
    Write-Host "   ❌ Changes requested" -ForegroundColor Red
    $checks += @{ name = "Reviews approved"; passed = $false }
    $allPassed = $false
} elseif ($approvedReviews.Count -ge $MinApprovals) {
    Write-Host "   ✅ $($approvedReviews.Count) approval(s)" -ForegroundColor Green
    $checks += @{ name = "Reviews approved"; passed = $true }
} else {
    Write-Host "   ⏳ Need $($MinApprovals - $approvedReviews.Count) more approval(s)" -ForegroundColor Yellow
    $checks += @{ name = "Reviews approved"; passed = $false }
    $allPassed = $false
}

# 检查 4: Screenshot (如果需要)
if ($RequireScreenshot) {
    Write-Host "Checking for screenshots..." -ForegroundColor Yellow
    
    # 检查文件是否包含 UI 相关变更
    $uiFiles = $pr.files | Where-Object { $_.path -match "\.(tsx|jsx|vue|css|scss|html)$" }
    
    if ($uiFiles) {
        $hasScreenshot = $pr.body -match "!\[|<img"
        
        if ($hasScreenshot) {
            Write-Host "   ✅ Contains screenshots" -ForegroundColor Green
            $checks += @{ name = "Has screenshots"; passed = $true }
        } else {
            Write-Host "   ❌ UI changes but no screenshots" -ForegroundColor Red
            $checks += @{ name = "Has screenshots"; passed = $false }
            $allPassed = $false
        }
    } else {
        Write-Host "   ⏭️ No UI files changed" -ForegroundColor Gray
        $checks += @{ name = "Has screenshots"; passed = $true; skipped = $true }
    }
}

# 总结
Write-Host ""
Write-Host "═══════════════════════════════════════" -ForegroundColor Gray

if ($allPassed) {
    Write-Host "🎉 PR #$PRNumber is READY TO MERGE!" -ForegroundColor Green
    Write-Host ""
    Write-Host "All checks passed:" -ForegroundColor Green
    $checks | Where-Object { $_.passed } | ForEach-Object {
        Write-Host "   ✅ $($_.name)" -ForegroundColor Green
    }
    exit 0
} else {
    Write-Host "⏳ PR #$PRNumber needs attention" -ForegroundColor Yellow
    Write-Host ""
    
    $checks | ForEach-Object {
        if ($_.passed) {
            Write-Host "   ✅ $($_.name)" -ForegroundColor Green
        } elseif ($_.skipped) {
            Write-Host "   ⏭️ $($_.name) (skipped)" -ForegroundColor Gray
        } else {
            Write-Host "   ❌ $($_.name)" -ForegroundColor Red
        }
    }
    exit 1
}
