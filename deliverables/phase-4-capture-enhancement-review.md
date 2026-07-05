# Phase 4 执行与复核

## 1. 本阶段新增工件

- `scripts/invoke-life-os-capture-preview.ps1`
- `contracts/phase-4-capture-enhancement-contract.md`

## 2. 本阶段目标

- dry-run 预览
- 双产物预览
- 来源追踪建议
- 最小链接补全建议

## 3. 待执行验证

已执行验证场景：

1. 普通 dry-run 预览
2. 混合项目/知识内容的双产物预览
3. 输入不足时返回 `needs_user_input`
4. 双产物场景会把主产物与次产物都纳入最小链接建议

### 已执行验证命令

```powershell
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\invoke-life-os-capture-preview.ps1 -Text "Deployment decisions for this release." -ProjectName "CodeX Skill" -Topic "Phase 4 Preview Test"
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\invoke-life-os-capture-preview.ps1 -Text "This project lesson documents a reusable workflow checklist and deployment method for future releases." -ProjectName "CodeX Skill" -Topic "Phase 4 Dual Artifact Test" -DualArtifact
powershell -ExecutionPolicy Bypass -File .\skills\life-os-capture\scripts\invoke-life-os-capture-preview.ps1 -Text ""
```

## 4. Phase 4 验收复核清单

| 验收项 | 结果 | 证据 |
| --- | --- | --- |
| 用户可以先看预览再落盘 | 通过 | 普通 dry-run 返回 `write_ready` 预览结果 |
| 系统能区分“上下文记录”和“通用知识” | 通过 | 双产物场景返回 `primary + secondary` |
| dry-run 与真实写入链路保持可预测 | 通过 | primary 结果包含目录、标题、模式、路径 |
| 双产物模式在置信度不足时可退回单产物或 `needs_user_input` | 通过 | 普通场景 `secondary = null`；空输入返回 `needs_user_input` |
| 来源追踪与链接补全不会污染正文 | 通过 | 当前仅返回建议结构，不实际落盘 |
| 双产物预览能形成最小关系网络建议 | 通过 | 双产物场景 `suggested_links` 包含 `[[Phase 4 Dual Artifact Test]]` 与 `[[CodeX Skill - Context Note]]` |

## 5. 本轮补充验证结果

- 普通 dry-run：
  - `preview_status = write_ready`
  - `primary.recommended_directory = 03 Projects`
  - `link_plan.suggested_links = [[CodeX Skill]], [[CodeX Skill - Phase 4 Preview Test]]`
- 双产物预览：
  - `preview_status = write_ready`
  - `primary.classification = knowledge_note`
  - `secondary.classification = project_note`
  - `link_plan.suggested_links = [[CodeX Skill]], [[Phase 4 Dual Artifact Test]], [[CodeX Skill - Context Note]]`
- 空输入：
  - `status = success`
  - `preview.preview_status = needs_user_input`
  - `link_plan.suggested_links = []`

## 6. 当前结论

`Phase 4` 已具备进入 `Phase 5` 的条件：

- dry-run 稳定
- 双产物 capture 预览可选使用
- 来源追踪和链接补全边界清楚
- 本阶段增强没有绕过 `Phase 3` 的写入阻断规则
