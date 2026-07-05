# Phase 1 Contract：`get-life-os-policy`

## 目标

输出一个结构化的写入约束 policy，供后续目录决策与受控写入阶段消费。

## 建议脚本

- `scripts/get-life-os-policy.ps1`

## 输入

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `-Path` | 否 | 目标 vault 绝对路径。缺省时调用 `get-life-os-path.ps1` 解析。 |
| `-AsObject` | 否 | 返回 PowerShell 对象而不是 JSON 文本。 |

## 成功输出

```json
{
  "status": "success",
  "policy": {
    "generated_at": "2026-07-05T12:34:56.0000000+08:00",
    "rule_sources": [
      {
        "name": "README.md",
        "priority": 1,
        "scope": [
          "structure",
          "naming",
          "templates",
          "frontmatter",
          "linking"
            ]
      }
    ],
    "title_rules": {
      "02 Daily": "YYYY-MM-DD",
      "03 Projects": "project_name - topic",
      "05 Knowledge": "clear_topic_name"
    },
    "frontmatter_rules": {
      "core_allowed_fields": [
        "title",
        "tags",
        "aliases",
        "status",
        "source",
        "date"
      ]
    },
    "linking_rules": {
      "prefer_wikilinks": true
    },
    "template_rules": {
      "02 Daily": {
        "minimum_sections": [
          "today_focus",
          "notes",
          "todo",
          "generated_links"
        ]
      }
    },
    "default_fallbacks": {
      "uncertain_destination": "02 Daily",
      "missing_03_projects_directory": "block_project_writes",
      "unknown_project_name": "fallback_to_02_Daily"
    },
    "forbidden_actions": [
      "write_to_vault_root",
      "invent_new_directory_system",
      "delete_user_content_without_request"
    ]
  }
}
```

## 失败输出

```json
{
  "status": "error",
  "error_code": "policy_rule_source_missing",
  "message": "README.md or AGENTS.md is missing from the target vault."
}
```

## 字段说明

### 顶层字段

- `status`
  `success` 或 `error`。
- `policy`
  仅在成功时存在。
- `error_code`
  仅在失败时存在。
- `message`
  对错误或结果的简短描述。

### policy 字段

- `rule_sources`
  规则来源及优先级。当前约定：
  - `README.md` 优先于 `AGENTS.md`
  - `AGENTS.md` 用于补充 agent 行为边界
  - `GLOSSARY.md` 用于术语解释，不直接作为写入约束来源
- `title_rules`
  每个首批写入根目录对应的标题策略。
- `frontmatter_rules`
  允许或推荐的最小字段集合。
- `linking_rules`
  链接行为约束。
- `template_rules`
  最小骨架规则。
- `default_fallbacks`
  常见不确定场景的默认回退行为。
- `forbidden_actions`
  不允许进行的动作。

## 失败场景

- `policy_path_resolution_failed`
  未能解析 vault 路径。
- `policy_rule_source_missing`
  `README.md` 或 `AGENTS.md` 缺失。
- `policy_rule_source_unreadable`
  规则源存在但无法读取。
- `policy_incomplete_rules`
  无法构建最小安全 policy。
