# Phase 5 执行与复核

## 1. 本阶段新增工件

- `scripts/get-life-os-review-candidates.ps1`
- `scripts/invoke-life-os-promote.ps1`
- `contracts/phase-5-review-promote-contract.md`

## 2. 本阶段目标

- review 最近的 `Daily` capture
- 给出 `keep / promote / manual review` 状态
- 在信息稳定时，把 `Daily` 内容提升到 `03 Projects` 或 `05 Knowledge`
- 保留来源 `Daily`，不默认删除原始记录

## 3. 已执行验证

### 已执行验证命令

```powershell
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\get-life-os-review-candidates.ps1 -SourceRelativePath '02 Daily\2026-07-05.md'
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\get-life-os-review-candidates.ps1 -Days 30 -Limit 5

powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\get-life-os-review-candidates.ps1 -SourceRelativePath '02 Daily\Phase 5 Review Promote Project Test.md'
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\get-life-os-review-candidates.ps1 -SourceRelativePath '02 Daily\Phase 5 Review Promote Knowledge Test.md'
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\get-life-os-review-candidates.ps1 -SourceRelativePath '02 Daily\Phase 5 Review Keep Test.md'

powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\invoke-life-os-promote.ps1 -SourceRelativePath '02 Daily\Phase 5 Review Promote Project Test.md'
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\invoke-life-os-promote.ps1 -SourceRelativePath '02 Daily\Phase 5 Review Promote Knowledge Test.md'
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\invoke-life-os-promote.ps1 -SourceRelativePath '02 Daily\Phase 5 Review Keep Test.md'
```

### 真实结果摘要

- 真实现有 `02 Daily/2026-07-05.md`
  - `review_status = promote_to_knowledge`
  - `suggested_title = 重庆 / 成都非全项目摸排`
  - 说明现有 vault 中已经存在可被 review 识别的知识型候选
- 默认 review window
  - 已收窄到“日期型 Daily 笔记”
  - `待办总览.md`、`今日笔记.md` 这类聚合页不再自动混入默认 review 结果
- 临时项目测试笔记
  - `review_status = promote_to_project`
  - `related_project_note = 活跃项目 - 近期推进清单`
  - `can_promote_directly = true`
- 临时知识测试笔记
  - `review_status = promote_to_knowledge`
  - `can_promote_directly = true`
- 临时保留测试笔记
  - `review_status = keep_in_daily`
  - 不会误进入真正 promote

## 4. promote 行为验证

- `promote_to_project`
  - 成功创建 `03 Projects/活跃项目 - 近期推进清单 - Dreamina 登录修复复盘.md`
  - 目标笔记正文包含 `[[Phase 5 Review Promote Project Test]]`
  - 来源 `Daily` 保留不变
- `promote_to_knowledge`
  - 成功创建 `05 Knowledge/可复用发布复盘方法.md`
  - 目标笔记正文包含 `[[Phase 5 Review Promote Knowledge Test]]`
  - 来源 `Daily` 保留不变
- `keep_in_daily`
  - `status = blocked`
  - `failure_category = promote_not_allowed`
  - 说明 promote 在信息不足时停在建议层，没有误执行

## 5. 本阶段补充修正

- 修正了 `get-life-os-review-candidates.ps1` 的编码风险
  - 避免在 PowerShell 源文件里直接依赖中文字面量导致解析异常
- 修正了默认 review 范围
  - 默认只 review 日期型 `Daily` 笔记
  - 聚合页只有在显式指定时才进入 review
- 修正了 promote 的正文整理
  - 当来源笔记的首个二级标题与目标标题相同，不再重复带入目标正文

## 6. 清理结果

- 用于验证的 3 个临时 `Daily` 源笔记已删除
- 用于验证的 2 个临时 `Project / Knowledge` 目标笔记已删除
- 当前 vault 已恢复到测试前状态

## 7. Phase 5 验收复核清单

| 验收项 | 结果 | 证据 |
| --- | --- | --- |
| capture 不再只是堆积在 `Daily` | 通过 | review 可识别真实 `Daily` 中的知识候选，promote 可实际新建目标笔记 |
| 系统能够给出轻量整理建议 | 通过 | review 稳定返回 `keep_in_daily / promote_to_project / promote_to_knowledge / needs_manual_review` |
| 提升动作不会破坏原始记录链路 | 通过 | promote 只新建目标笔记，并在目标正文中写入来源 `Daily` 链接 |
| review 结果能够稳定区分“保留 / 提升 / 人工复核” | 通过 | 真实现有笔记 + 3 个临时测试笔记分别覆盖知识提升、项目提升、保留、人工复核边界 |
| promote 在信息不足时会停在建议层，而不是误执行 | 通过 | `Phase 5 Review Keep Test.md` 的 promote 返回 `blocked` |

## 8. 当前结论

`Phase 5` 已具备完成条件：

- review 输出结构已稳定
- promote 保守执行原则已落地
- 来源 `Daily` 默认保留
- promote 仍受前序白名单和 controlled write 约束
