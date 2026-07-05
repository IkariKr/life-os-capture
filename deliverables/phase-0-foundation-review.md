# Phase 0 执行与复核

## 1. 当前能力盘点

| 能力 | 状态 | 依据 |
| --- | --- | --- |
| vault 路径解析 | 已实现 | `scripts/get-life-os-path.ps1` |
| vault 路径持久化 | 已实现 | `scripts/set-life-os-path.ps1` |
| vault 最小结构校验 | 已实现 | 两个现有脚本中的 `$requiredItems` |
| 读取 `README.md` / `AGENTS.md` | 仅规则说明 | `SKILL.md` Workflow Step 2 |
| 目录白名单约束 | 仅规则说明 | `ROADMAP.md`、`SOPs/phase-1-taxonomy-policy.md` |
| 目录决策（taxonomy / policy） | 仅规则说明 | `ROADMAP.md`、`SOPs/phase-1-taxonomy-policy.md` |
| 模板套用 | 仅规则说明 | `ROADMAP.md`、`SOPs/phase-3-controlled-write.md` |
| 写入能力（新建 / 追加） | 仅规则说明 | `ROADMAP.md`、`SOPs/phase-3-controlled-write.md` |
| `promote / review` | 仅规则说明 | `ROADMAP.md`、`SOPs/phase-5-review-promote.md` |

## 2. 当前支持范围

| 问题 | 当前答案 | 依据 |
| --- | --- | --- |
| 当前能写入 vault 吗？ | 不能 | 只有路径脚本，无新建/追加脚本 |
| 当前支持目录判断吗？ | 不能 | 尚无 `taxonomy / policy / decision` 脚本 |
| 当前支持模板吗？ | 不能 | 只有规则文档，没有模板执行逻辑 |
| 当前有白名单约束吗？ | 文档层 | `ROADMAP.md` 与各阶段 SOP 已定义，脚本未实现 |
| 当前能追加写入已有笔记吗？ | 不能 | 尚无 `append` 实现 |
| 当前能做 `promote / review` 吗？ | 不能 | 尚无相关实现 |

## 3. 目录集合基线

| 分类 | 当前集合 | 来源 | 备注 |
| --- | --- | --- | --- |
| vault 有效性校验目录 | `README.md`、`AGENTS.md`、`02 Daily`、`05 Knowledge` | `scripts/get-life-os-path.ps1`、`scripts/set-life-os-path.ps1` | 当前实现 |
| 首批写入白名单目录 | `02 Daily`、`03 Projects`、`05 Knowledge` | `ROADMAP.md`、`SOPs/phase-1-taxonomy-policy.md` | 当前规划 |

### 差异说明

- 当前脚本只保证 vault 看起来像一个最小可用的 `Life OS`。
- 首批写入白名单比当前校验集合多出 `03 Projects`，因为后续项目专属笔记需要该目录。
- 这意味着：
  - 当前阶段不能假设 `03 Projects` 一定存在。
  - `Phase 1` 必须把 `validation_required_items` 和 `writable_roots` 明确区分。
  - `Phase 3` 之前，不能对缺失的 `03 Projects` 直接做写入。

## 4. 文档入口检查

- `README.md` 已包含：
  - `GLOSSARY.md`
  - `ROADMAP.md`
  - `SOPs/`
- `GLOSSARY.md` 已存在，并作为统一术语入口。
- 当前阶段新增：
  - `deliverables/`
  - `contracts/`

## 5. Phase 0 验收复核

| 验收项 | 结果 | 证据 |
| --- | --- | --- |
| 5 分钟内可说清当前状态 | 通过 | 本文档第 1-3 节 |
| 不会把规划误读为已实现 | 通过 | 能力盘点明确区分 `已实现 / 仅规则说明` |
| 文档之间没有明显自相矛盾说法 | 基本通过 | `README.md`、`GLOSSARY.md`、`ROADMAP.md`、`SOPs/` 已对齐 |
| 关键术语有统一定义参照 | 通过 | `GLOSSARY.md` |
| 校验目录与写入白名单差异已明确区分 | 通过 | 本文档第 3 节 |

## 6. 结论

`Phase 0` 已按 SOP 要求完成，并具备进入 `Phase 1` 的条件。

下一阶段直接输入：

- `GLOSSARY.md`
- 当前脚本中的有效性校验行为
- `Life-OS/README.md`
- `Life-OS/AGENTS.md`
- `ROADMAP.md`
- `SOPs/phase-1-taxonomy-policy.md`
