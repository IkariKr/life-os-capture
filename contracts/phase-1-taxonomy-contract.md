# Phase 1 Contract：`get-life-os-taxonomy`

## 目标

输出一个结构化的 vault taxonomy，供后续目录决策与写入阶段消费。

## 建议脚本

- `scripts/get-life-os-taxonomy.ps1`

## 输入

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `-Path` | 否 | 目标 vault 绝对路径。缺省时调用 `get-life-os-path.ps1` 解析。 |
| `-AsObject` | 否 | 返回 PowerShell 对象而不是 JSON 文本。 |

## 成功输出

```json
{
  "status": "success",
  "taxonomy": {
    "generated_at": "2026-07-05T12:34:56.0000000+08:00",
    "vault_path": "D:/Vault/Life-OS",
    "validation_required_items": [
      "README.md",
      "AGENTS.md",
      "02 Daily",
      "05 Knowledge"
    ],
    "writable_roots": [
      "02 Daily",
      "03 Projects",
      "05 Knowledge"
    ],
    "directory_roles": {
      "02 Daily": {
        "role": "daily_capture",
        "purpose": "same-day notes, temporary summaries, not-yet-distilled content",
        "writable": true,
        "must_exist_for_validation": true,
        "exists_in_current_vault": true,
        "if_missing_policy": "block_vault_validation"
      }
    },
    "default_fallback_directory": "02 Daily",
    "allow_auto_create_project_subdirs": false,
    "missing_write_targets_policy": "Valid vault; do not write to missing writable roots."
  }
}
```

## 失败输出

```json
{
  "status": "error",
  "error_code": "taxonomy_path_resolution_failed",
  "message": "Could not resolve a valid Life OS vault path."
}
```

## 字段说明

### 顶层字段

- `status`
  `success` 或 `error`。
- `taxonomy`
  仅在成功时存在。
- `error_code`
  仅在失败时存在。
- `message`
  对错误或结果的简短描述。

### taxonomy 字段

- `generated_at`
  生成时间，ISO 8601。
- `vault_path`
  解析后的绝对路径。
- `validation_required_items`
  用于判断路径是否像合法 vault 的最小集合。
- `writable_roots`
  后续阶段允许写入的根目录白名单。
- `directory_roles`
  Directory role metadata, intended for later destination-decision logic.
- `default_fallback_directory`
  无法精确归类时的默认回退目录。
- `allow_auto_create_project_subdirs`
  是否允许后续阶段自动创建 `03 Projects/<项目名>/`。
- `missing_write_targets_policy`
  某个白名单写入目录不存在时，后续阶段应如何处理。

## 失败场景

- `taxonomy_path_resolution_failed`
  未能解析出合法 vault 路径。
- `taxonomy_invalid_path`
  指定路径不存在或不是目录。
- `taxonomy_unreadable_vault`
  vault 可定位，但读取关键目录状态时发生异常。
