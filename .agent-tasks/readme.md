# Agent Swarm - 任务状态文件
# 此文件由 Agent Swarm 系统自动管理
# 请勿手动编辑

## 运行中的任务会记录在 tasks.json 中

### 任务状态说明:
- `running`: Agent 正在执行
- `reviewing`: PR 已创建，等待 review
- `ready`: PR 通过所有检查，可以合并
- `failed`: 任务失败，可能需要重试
- `completed`: 已合并到主分支

### PR 就绪条件:
1. PR 已创建
2. 分支已同步到 main（无冲突）
3. CI 通过（lint、类型检查、测试）
4. AI Reviewer 通过
5. 如果有 UI 改动，必须包含截图
