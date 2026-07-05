# Phase 1 SOP：Taxonomy 与 Policy MVP

## 目标

把 `Life OS` vault 的目录规则、命名规则、frontmatter 规则和写入边界，提炼成结构化、可供 LLM 消费的 `taxonomy` 和 `policy`。

## 适用时机

- 准备让 LLM 自动判断目录前
- 需要把 vault 规则从“人读文档”升级为“程序可读取”时
- `Phase 0` 已经把术语、当前能力边界、以及“有效性校验目录 / 写入白名单目录”的差异说清时

## 前置条件

- 已完成 `Phase 0`
- 已能稳定解析 `LIFE_OS_PATH`
- 已确认 vault 的主规则来源是：
  - `README.md`
  - `AGENTS.md`
- 已有 `GLOSSARY.md`，并可作为术语定义参照

## 输入

- vault 根目录路径
- `README.md`
- `AGENTS.md`
- `GLOSSARY.md`
- `ROADMAP.md` 中定义的首批目录范围
- 当前脚本中的 vault 有效性校验行为

## 标准步骤

### Step 1: 定义 taxonomy 输出结构

建议至少包含：

- vault 根路径
- vault 有效性校验目录
- 目录白名单
- 各目录用途说明
- 默认目录优先级
- 是否允许自动创建子目录
- 当前目录是否必须存在

本步骤必须显式区分两类集合：

- `validation_required_items`
  用于判断一个路径是否像合法的 `Life OS` vault。
- `writable_roots`
  用于约束后续可写入的目录白名单。

这里要正面处理一个当前已知问题：

- 当前脚本的有效性校验目录包含 `README.md`、`AGENTS.md`、`02 Daily`、`05 Knowledge`
- 路线图里的首批写入目录包含 `02 Daily`、`03 Projects`、`05 Knowledge`

Phase 1 不一定要立刻修改脚本，但必须在 taxonomy 结构里把这两组集合分开表达，并记录后续应如何处理 `03 Projects` 的缺失。

建议输出字段示例：

```json
{
  "vault_path": "",
  "validation_required_items": [],
  "writable_roots": [],
  "directory_roles": {},
  "default_fallback_directory": "",
  "allow_auto_create_project_subdirs": false,
  "missing_write_targets_policy": ""
}
```

建议至少为每个目录角色说明回答：

- 它的职责是什么
- 它是否允许写入
- 如果目录不存在，后续阶段应该“拒绝写入 / 提示创建 / 允许自动创建”

### Step 2: 定义 policy 输出结构

建议至少包含：

- 规则来源优先级
- 命名规则
- 标题策略
- frontmatter 最小字段
- 链接规则
- 模板最小骨架
- 禁止行为
- 不确定时的默认回退规则

建议输出字段示例：

```json
{
  "rule_sources": [],
  "title_rules": {},
  "frontmatter_rules": {},
  "linking_rules": {},
  "template_rules": {},
  "default_fallbacks": {},
  "forbidden_actions": []
}
```

本步骤建议明确：

- `README.md` 与 `AGENTS.md` 如果规则冲突，谁优先
- `GLOSSARY.md` 只负责术语定义，还是也参与行为约束
- 哪些规则属于“必须校验”，哪些规则属于“建议遵守”

### Step 3: 明确首批目录白名单

第一版建议限制为：

- `02 Daily/`
- `03 Projects/`
- `05 Knowledge/`

同时明确：

- 是否允许写 vault 根目录
- 是否允许写 `01 Inbox/`
- 是否允许写 `06 Resources/`
- 如果 `03 Projects/` 不存在，是将其视为：
  - 非法 vault
  - 合法 vault，但当前不可写入该目录
  - 合法 vault，且允许后续阶段自动创建

### Step 4: 写出结构化脚本契约

在真正实现脚本前，先写清：

- 预期脚本名或脚本职责边界
- 输入参数
- 输出格式
- 错误码或错误场景
- 缺省值
- 字段稳定性要求

建议至少拆成两份契约：

- `get-life-os-taxonomy`
- `get-life-os-policy`

每份契约都建议补一段最小示例：

- 输入示例
- 成功输出示例
- 失败输出示例

这样后续实现时，脚本不会只剩“口头结构”，而是有可落地的返回格式参照。

### Step 5: 定义失败回退策略

需要提前明确：

- 如果 `README.md` 缺失怎么办
- 如果 `AGENTS.md` 缺失怎么办
- 如果文件存在但不可读怎么办
- 如果文件可读但内容不完整怎么办
- 如果 policy 解析不完整怎么办
- 如果目录存在但规则冲突怎么办

建议第一版原则：

- 能回退时回退
- 不能安全回退时拒绝写入

建议至少把失败场景分成三类：

- `cannot_validate_vault`
- `cannot_build_complete_taxonomy`
- `cannot_build_safe_policy`

并说明：

- 哪些错误允许返回部分结果
- 哪些错误必须阻止进入下一阶段

## 产出物

- `taxonomy` 输出结构定义
- `policy` 输出结构定义
- 白名单目录列表
- 相关脚本设计契约
- `validation_required_items` 与 `writable_roots` 的差异说明
- 最小成功 / 失败 JSON 示例

## 验收标准

- LLM 不读完整 vault README，也能拿到足够稳定的决策上下文
- 输出结果可以稳定区分 `Daily / Projects / Knowledge`
- 输出结果足以支撑后续目录选择和写入校验
- `taxonomy` 明确区分“有效性校验集合”和“写入白名单集合”
- `policy` 明确说明规则来源优先级与默认回退规则
- 对 `03 Projects/` 与当前脚本校验集合的关系有明确结论，而不是留到实现时再猜

## 风险与注意事项

- 不要把 README 全量原封不动塞给 LLM
- 不要把字段设计得过细，导致后续难维护
- 不要过早支持所有目录
- 不要在本阶段直接变成 Phase 2 的目录分类逻辑设计
- 不要在本阶段直接实现写入脚本；本阶段重点是“结构定义与契约”

## 交接到下一阶段的条件

满足以下条件后，进入 `Phase 2`：

- taxonomy 字段已确定
- policy 字段已确定
- 白名单目录已确定
- 失败回退策略已明确
- `validation_required_items` 与 `writable_roots` 的关系已明确
- 至少已有一版可供后续实现参考的成功 / 失败输出示例
