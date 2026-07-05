# Phase 4 Contract：`invoke-life-os-capture-preview`

## 目标

在不真正写入的前提下，返回受控写入预览、双产物预览、来源追踪建议和最小链接补全建议。

## 建议脚本

- `scripts/invoke-life-os-capture-preview.ps1`

## 输入

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `-Text` | 是 | capture 正文内容。 |
| `-ProjectName` | 否 | 项目名提示。 |
| `-Topic` | 否 | 主题名提示。 |
| `-Title` | 否 | 显式标题。 |
| `-DualArtifact` | 否 | 是否尝试生成双产物预览。 |
| `-Path` | 否 | 显式指定 vault 路径。 |
| `-AsObject` | 否 | 返回 PowerShell 对象。 |

## 成功输出

```json
{
  "status": "success",
  "preview": {
    "preview_status": "write_ready",
    "primary": {
      "recommended_directory": "03 Projects",
      "predicted_write_mode": "create",
      "predicted_target_path": "D:/Vault/Life-OS/03 Projects/CodeX Skill - Phase 4 Preview Test.md",
      "recommended_title": "CodeX Skill - Phase 4 Preview Test"
    },
    "secondary": null,
    "source_trace": {
      "frontmatter_fields": [
        "date"
      ],
      "body_fields": [
        "source_context"
      ],
      "omitted_fields": [
        "vault_path"
      ]
    },
    "link_plan": {
      "suggested_links": [
        "[[CodeX Skill - Phase 4 Preview Test]]"
      ]
    }
  }
}
```

## 双产物输出

```json
{
  "status": "success",
  "preview": {
    "preview_status": "write_ready",
    "primary": {},
    "secondary": {
      "classification": "knowledge_note",
      "recommended_directory": "05 Knowledge"
    }
  }
}
```

## 失败输出

```json
{
  "status": "failed",
  "error_code": "preview_contract_failed",
  "message": "Could not load decision or upstream contracts."
}
```
