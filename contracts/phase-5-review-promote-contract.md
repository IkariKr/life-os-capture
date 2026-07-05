# Phase 5 Contract：`review / promote`

## 目标

在不破坏原始 `Daily` 记录的前提下，给出轻量 review 建议，并在条件稳定时把 `Daily` 内容提升到 `03 Projects` 或 `05 Knowledge`。

## 建议脚本

- `scripts/get-life-os-review-candidates.ps1`
- `scripts/invoke-life-os-promote.ps1`

## A. `get-life-os-review-candidates.ps1`

### 输入

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `-SourceRelativePath` | 否 | 仅 review 指定的 `02 Daily/...` 笔记。 |
| `-Days` | 否 | review 最近多少天内的 `Daily` 笔记。默认 `14`。 |
| `-Limit` | 否 | 最多返回多少条候选。默认 `20`。 |
| `-Path` | 否 | 显式指定 vault 路径。 |
| `-AsObject` | 否 | 返回 PowerShell 对象。 |

### 成功输出

```json
{
  "status": "success",
  "review": {
    "generated_at": "2026-07-05T14:20:00.0000000+08:00",
    "review_scope": {
      "source_relative_path": "02 Daily/2026-07-05.md",
      "days": 14,
      "limit": 20,
      "daily_root": "02 Daily"
    },
    "candidates": [
      {
        "source_relative_path": "02 Daily/2026-07-05.md",
        "source_title": "2026-07-05",
        "review_status": "promote_to_knowledge",
        "recommended_promote_kind": "promote-daily-to-knowledge",
        "recommended_target_directory": "05 Knowledge",
        "suggested_title": "重庆 / 成都非全项目摸排",
        "related_project_note": "",
        "missing_links": [],
        "missing_information": [],
        "can_promote_directly": true,
        "rationale_summary": "Reusable method or lesson signals are strong enough for a standalone Knowledge note."
      }
    ]
  }
}
```

### `review_status` 枚举

- `keep_in_daily`
- `promote_to_project`
- `promote_to_knowledge`
- `needs_manual_review`

### 关键约束

- 只 review `02 Daily` 下的笔记。
- 第一版只给轻量建议，不执行批量 promote。
- 对项目提升，必须有稳定项目目标或项目笔记线索。

## B. `invoke-life-os-promote.ps1`

### 输入

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `-SourceRelativePath` | 是 | 待提升的 `02 Daily/...` 笔记。 |
| `-PromoteTo` | 否 | `Auto` / `Project` / `Knowledge`。默认 `Auto`。 |
| `-ProjectName` | 否 | 项目提升时可显式指定项目目标。 |
| `-Topic` | 否 | 可显式指定主题。 |
| `-Title` | 否 | 直接指定目标标题。 |
| `-Path` | 否 | 显式指定 vault 路径。 |
| `-AsObject` | 否 | 返回 PowerShell 对象。 |

### 成功输出

```json
{
  "status": "success",
  "promote_result": {
    "outcome": "success",
    "promote_kind": "promote-daily-to-project",
    "source_relative_path": "02 Daily/Phase 5 Review Promote Project Test.md",
    "target_relative_path": "03 Projects/活跃项目 - 修复步骤沉淀.md",
    "source_preserved": true,
    "review_status": "promote_to_project",
    "created_target": true,
    "source_link": "[[Phase 5 Review Promote Project Test]]",
    "reason": "Created promoted note and preserved the source Daily note."
  }
}
```

### 阻断输出

```json
{
  "status": "blocked",
  "promote_result": {
    "outcome": "blocked",
    "failure_category": "promote_not_allowed",
    "source_relative_path": "02 Daily/Quick Capture.md",
    "source_preserved": true,
    "reason": "Review status keep_in_daily is not directly promotable."
  }
}
```

### 失败输出

```json
{
  "status": "failed",
  "promote_result": {
    "outcome": "failed",
    "failure_category": "controlled_write_failed",
    "source_relative_path": "02 Daily/Phase 5 Review Promote Knowledge Test.md",
    "source_preserved": true,
    "reason": "Access to the path was denied."
  }
}
```

### promote 失败分类

- `review_contract_failed`
- `promote_not_allowed`
- `missing_required_promote_input`
- `controlled_write_blocked`
- `controlled_write_failed`
- `promote_execution_failed`

### 关键约束

- 只允许从 `02 Daily` 提升。
- 第一版默认只新建目标笔记，不删除来源 `Daily`。
- promote 必须经过 review 判断；信息不足时停在建议层。
- 仍受 `Phase 3` 的白名单和写入阻断约束。
