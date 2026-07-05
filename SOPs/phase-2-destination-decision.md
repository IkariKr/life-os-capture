# Phase 2 SOP：目录决策 MVP

## 目标

在真正写入前，先基于 `taxonomy + policy + 输入内容`，生成可解释的目录决策结果。

## 适用时机

- 已经有结构化规则输出
- 准备把“该写到哪里”从人工判断过渡到系统化判断时
- `Phase 1` 已经明确了 `taxonomy / policy` 的字段、规则来源优先级和默认回退规则时

## 前置条件

- 已完成 `Phase 1`
- taxonomy 和 policy 输出已经稳定
- 白名单目录已经明确
- 已明确 `validation_required_items` 与 `writable_roots` 的关系

## 输入

- 用户原始请求
- 会话内容或待 capture 内容
- taxonomy 输出
- policy 输出
- 可选的项目上下文、日期上下文、来源上下文

## 标准步骤

### Step 1: 定义决策类型

首批建议支持：

- `daily_capture`
- `project_note`
- `knowledge_note`
- `resource_note`

其中第一版建议：

- 真正落地：`daily_capture`、`project_note`、`knowledge_note`
- 仅保留扩展位：`resource_note`

这样可以避免 Phase 2 过早把目录决策范围扩展到尚未进入首批白名单的目录。

### Step 2: 定义决策输出结构

建议输出包含：

- `decision_status`
- `classification`
- `recommended_directory`
- `recommended_title_strategy`
- `reasoning_summary`
- `confidence`
- `fallback_directory`
- `candidate_directories`
- `applied_rules`
- `missing_information`

建议约定：

- `decision_status` 至少区分：
  - `confident`
  - `fallback`
  - `needs_user_input`
- `confidence` 不要只给模糊描述，建议明确成固定枚举或固定分档
- `missing_information` 用于承载“项目名不明确”“内容粒度过粗”“来源上下文不足”等情况

这样后续进入 `Phase 3` 时，写入层能明确知道当前结果是“可直接写入”“只能安全回退”“仍应等待补充信息”。

### Step 3: 定义分类判断规则

当前 MVP 建议采用“规则优先、可解释优先”的方式：

- `Phase 2` 验收前提不是必须接入 LLM
- 如果后续引入 LLM，也应只作为补充信号，而不是替代可审查的基础规则

- 当天记录、临时总结、尚未抽象成熟的内容，优先 `02 Daily/`
- 强绑定某项目目标、交付、决策、排错内容，优先 `03 Projects/`
- 可脱离项目复用的方法、原则、清单、结论，优先 `05 Knowledge/`

建议本步骤额外覆盖几类容易混淆的输入：

- 同时包含“项目上下文”和“通用经验”的混合内容
- 只有结论，没有来源项目名的内容
- 偏外部材料整理、但尚未进入首批写入目录范围的内容

要求：

- 对混合内容，先给主推荐目录，再给次选目录
- 不要因为内容“看起来专业”就直接推到 `05 Knowledge/`
- 不要因为提到项目名就直接推到 `03 Projects/`，仍要判断是否强绑定项目交付
- 至少准备 1 组“项目上下文 + 可复用经验”混合输入，用于验证 mixed-content fallback 是否稳定

### Step 4: 明确回退策略

只要出现以下情况，就回退到 `02 Daily/`：

- 置信度不足
- 同时命中多个目录但无法排序
- 无法确认项目名
- 输入内容本身非常零散

同时应区分两类情况：

- `安全回退到 Daily`
  适用于“内容可以先记下来，但尚不适合精确归类”的场景
- `不应进入目录决策`
  适用于 `taxonomy / policy` 本身无效、白名单不明确、或上游结构输出异常的场景

第二类不是 `Phase 2` 的普通 fallback，而是应终止进入 `Phase 3`。

### Step 5: 定义解释文本标准

每次目录决策都应能回答：

- 为什么选这个目录
- 主要候选目录之间是如何排序的
- 如果不确定，为什么回退到 `02 Daily/`

额外要求：

- 解释文本应简洁、可审查
- 不输出冗长思维过程转储
- `applied_rules`、`candidate_directories` 与自然语言解释之间应能相互对应
- 不要求逐目录长篇比较，但至少要让 `Phase 3` 能看懂“主推荐 / 次选 / fallback”依据

## 产出物

- 目录决策输入输出契约
- 分类规则清单
- 回退策略
- 决策解释模板
- 至少 1 组高置信度示例
- 至少 1 组 fallback 示例
- 至少 1 组 `needs_user_input` 或等效阻断示例
- 至少 1 组 mixed-content 示例

## 验收标准

- 系统在写入前能先输出一个可检查的目录建议
- 同样类型的输入，目录建议大体稳定
- 决策结果和 vault 规则不冲突
- 当输入不足时，不会硬推到 `Projects` 或 `Knowledge`
- 能明确区分“安全回退到 Daily”和“当前不应进入写入阶段”
- 决策输出足以被 `Phase 3` 直接消费，而无需再次猜测状态
- mixed-content 输入的候选目录排序和 fallback 行为已被验证

## 风险与注意事项

- MVP 可以先用显式规则实现，但不要让规则散落成不可审查、不可解释的硬编码分支
- 不要在置信度低时强行落到 `Projects` 或 `Knowledge`
- 不要让解释文本变成冗长推理转储
- 不要在本阶段直接引入模板写入、文件创建、内容追加等 `Phase 3` 工作
- 不要把所有模糊情况都一律问用户；优先使用安全回退

## 交接到下一阶段的条件

满足以下条件后，进入 `Phase 3`：

- 目录决策输出结构已稳定
- 回退逻辑已稳定
- 可解释的推荐结果已能稳定生成
- 已有可供写入层直接消费的状态字段约定
- 已明确哪些情况允许写入、哪些情况只能 fallback、哪些情况必须阻断
