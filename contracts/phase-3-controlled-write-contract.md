# Phase 3 Contract：`invoke-life-os-controlled-write`

## 目标

在 `taxonomy`、`policy` 和 `decision` 约束下，安全地创建新笔记或向已有笔记追加内容。

## 建议脚本

- `scripts/invoke-life-os-controlled-write.ps1`

## 输入

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `-DecisionJsonPath` | 否 | Phase 2 目录决策 JSON 文件路径。 |
| `-DecisionJson` | 否 | Phase 2 目录决策 JSON 字符串。 |
| `-Text` | 是 | 要写入或追加的正文内容。 |
| `-Mode` | 否 | `Auto` / `Create` / `Append`。默认 `Auto`。 |
| `-ProjectName` | 否 | 当目标为项目笔记时用于生成标题。 |
| `-Topic` | 否 | 用于生成标题。 |
| `-Title` | 否 | 直接指定标题，优先级高于自动生成。 |
| `-TargetRelativePath` | 否 | 显式指定相对 vault 的目标路径。 |
| `-Path` | 否 | 显式指定 vault 路径。缺省时从 `get-life-os-path.ps1` 解析。 |
| `-AsObject` | 否 | 返回 PowerShell 对象。 |

## 成功输出

```json
{
  "status": "success",
  "write_result": {
    "outcome": "success",
    "mode": "create",
    "title": "CodeX Skill - Phase 3 Write Test",
    "title_rule": "project_name - topic",
    "target_relative_path": "03 Projects/CodeX Skill - Phase 3 Write Test.md",
    "target_path": "D:/Vault/Life-OS/03 Projects/CodeX Skill - Phase 3 Write Test.md",
    "reason": "Path and decision passed validation checks."
  }
}
```

## 阻断输出

```json
{
  "status": "blocked",
  "write_result": {
    "outcome": "blocked",
    "failure_category": "decision_not_write_ready",
    "reason": "Decision status fallback cannot enter controlled write."
  }
}
```

## 失败输出

```json
{
  "status": "failed",
  "write_result": {
    "outcome": "failed",
    "failure_category": "filesystem_write_failed",
    "reason": "Access to the path was denied."
  }
}
```

## 失败分类

- `decision_not_write_ready`
- `path_security_failed`
- `missing_required_title_input`
- `missing_target_directory`
- `target_file_state_unsafe`
- `filesystem_write_failed`
- `invalid_mode`
- `decision_contract_failed`

## 关键约束

- 只允许写入 `taxonomy.writable_roots`
- 不允许写 vault 根目录
- 不允许路径逃逸
- `fallback` 和 `needs_user_input` 决策不得进入写入
- 第一版不默认自动创建深层项目目录
