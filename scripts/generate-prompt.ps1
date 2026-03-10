#Requires -Version 7.0
<#
.SYNOPSIS
    生成详细的 Agent Prompt

.DESCRIPTION
    根据任务类型和业务上下文，生成包含所有必要信息的 prompt
    这是 "双层架构" 中编排层的核心 - OpenClaw 负责提供业务上下文
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$TaskDescription,

    [Parameter(Mandatory=$false)]
    [string]$ContextFile,

    [Parameter(Mandatory=$false)]
    [string]$CustomerNotes,

    [Parameter(Mandatory=$false)]
    [string]$TechStack,

    [Parameter(Mandatory=$false)]
    [string]$Constraints,

    [string]$BranchName,
    [string]$WorktreePath
)

$ErrorActionPreference = "Stop"

# 默认技术栈
if (-not $TechStack) {
    $TechStack = @"
- Node.js + Express/Fastify
- TypeScript
- React/Vue for frontend
- PostgreSQL database
- Jest/Vitest for testing
"@
}

# 构建 prompt
$prompt = @"

═══════════════════════════════════════════════════════════════
                        AGENT TASK BRIEF
═══════════════════════════════════════════════════════════════

## 📋 Task Overview

**Task:** $TaskDescription

"@

if ($CustomerNotes) {
    $prompt += @"

## 👤 Customer Context

$CustomerNotes

"@
}

$prompt += @"

## 🛠️ Technical Context

### Tech Stack
$TechStack

### Project Structure
- Source code: src/
- Tests: tests/ or __tests__/
- Config: config/
- Database migrations: migrations/

### Code Style
- Use TypeScript for all new files
- Follow existing patterns in the codebase
- Write unit tests for new functionality
- Update documentation if changing APIs

"@

if ($Constraints) {
    $prompt += @"

## ⚠️ Constraints & Requirements

$Constraints

"@
}

$prompt += @"

## 📁 Working Environment

- Branch: $BranchName
- Working Directory: $WorktreePath
- Base Branch: main

## ✅ Definition of Done

Before marking this task complete, ensure:

1. [ ] Code compiles without errors
2. [ ] All existing tests pass
3. [ ] New code has test coverage
4. [ ] No TypeScript errors
5. [ ] Code follows project conventions
6. [ ] Commit message is descriptive
7. [ ] PR created with: `gh pr create --fill`

## 🚀 Steps to Complete

1. Explore the codebase to understand current implementation
2. Plan your changes (consider edge cases)
3. Implement the solution
4. Write/update tests
5. Run tests locally to verify
6. Commit with a clear message
7. Push branch and create PR
8. Wait for CI results (fix any issues)

## 💡 Tips

- Look for similar patterns in existing code
- Check for TODO comments related to this task
- Keep changes minimal and focused
- Ask for clarification if requirements are unclear

═══════════════════════════════════════════════════════════════
                      BEGIN YOUR WORK NOW
═══════════════════════════════════════════════════════════════

"@

# 输出 prompt
Write-Output $prompt

# 也可以保存到文件
if ($WorktreePath) {
    $promptFile = Join-Path (Split-Path -Parent $WorktreePath) ".agent-tasks\$BranchName-prompt.md"
    $prompt | Out-File $promptFile -Encoding utf8
    Write-Host ""
    Write-Host "Prompt saved to: $promptFile" -ForegroundColor Gray
}
