# Phase 2 Contract：`get-life-os-destination-decision`

## 目标

基于 `taxonomy + policy + 输入内容` 生成可解释的目录决策结果。

## 建议脚本

- `scripts/get-life-os-destination-decision.ps1`

## 输入

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `-Text` | 是 | 待 capture 的正文内容。 |
| `-ProjectName` | 否 | 明确的项目名提示。 |
| `-AsObject` | 否 | 返回 PowerShell 对象而不是 JSON 文本。 |

## 成功输出

```json
{
  "status": "success",
  "decision": {
    "generated_at": "2026-07-05T13:40:00.0000000+08:00",
    "decision_status": "confident",
    "classification": "knowledge_note",
    "recommended_directory": "05 Knowledge",
    "recommended_title_strategy": "clear_topic_name",
    "reasoning_summary": "Knowledge signals are stronger than daily or project signals, and the content looks reusable across projects.",
    "confidence": "high",
    "fallback_directory": "02 Daily",
    "candidate_directories": [
      "05 Knowledge",
      "02 Daily"
    ],
    "applied_rules": [
      "prefer_knowledge_for_reusable_methods",
      "fallback_directory_is_02_Daily"
    ],
    "missing_information": []
  }
}
```

## fallback 示例

```json
{
  "status": "success",
  "decision": {
    "decision_status": "fallback",
    "classification": "project_note",
    "recommended_directory": "02 Daily",
    "recommended_title_strategy": "YYYY-MM-DD",
    "confidence": "low",
    "fallback_directory": "02 Daily",
    "candidate_directories": [
      "03 Projects",
      "02 Daily"
    ],
    "applied_rules": [
      "unknown_project_name_falls_back_to_02_Daily"
    ],
    "missing_information": [
      "project_name"
    ]
  }
}
```

## needs_user_input 示例

```json
{
  "status": "success",
  "decision": {
    "decision_status": "needs_user_input",
    "classification": "daily_capture",
    "recommended_directory": "",
    "recommended_title_strategy": "",
    "confidence": "low",
    "fallback_directory": "02 Daily",
    "candidate_directories": [],
    "applied_rules": [
      "empty_input_requires_more_information"
    ],
    "missing_information": [
      "capture_text"
    ]
  }
}
```

## 失败输出

```json
{
  "status": "error",
  "error_code": "decision_upstream_contract_failed",
  "message": "Could not load taxonomy or policy."
}
```

## 字段说明

- `decision_status`
  至少区分：
  - `confident`
  - `fallback`
  - `needs_user_input`
- `classification`
  首批支持：
  - `daily_capture`
  - `project_note`
  - `knowledge_note`
  - `resource_note`
- `candidate_directories`
  排序后的候选目录，用于表达主次选择。
- `applied_rules`
  本次决策命中的规则摘要。
- `missing_information`
  当前结果为什么不能更精确，或为什么需要补充信息。

## 失败场景

- `decision_upstream_contract_failed`
  taxonomy 或 policy 无法加载。
- `decision_invalid_input`
  输入参数非法。
