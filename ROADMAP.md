# Life OS Capture 功能路线图

## 1. 目标

`life-os-capture` 的目标，不只是“把一段总结写进 Obsidian”，而是成为一个低摩擦、可控、可演进的 `Life OS` capture 能力层：

- 先稳定解析 vault 路径
- 再暴露 vault 的 taxonomy 和 policy
- 让 LLM 在规则约束下自主选择目标目录
- 只允许写入白名单目录
- 最终把一次会话、项目经验、调试结论、可复用方法，沉淀为符合 `Life OS` 规则的笔记

它应该优先服务下面几类场景：

- 已完成工作的复盘记录
- 调试过程中的经验沉淀
- 项目专属笔记的整理落盘
- 跨项目可复用知识的提炼
- 临时 capture 到 Daily，再在后续流程中提升为 Project / Knowledge

## 2. 设计原则

这份路线图主要吸收了以下项目的经验：

- `SoRobby/ObsidianStarterVault`
- `Pamela-Wang/Obsidian-Starter-Vaults`
- `seqis/ObsidianMOC`
- `KORThomasJeong/vault-mcp`
- `sakhnenkoff/obsidian-life-os`

结合这些项目，`life-os-capture` 建议坚持以下原则：

### 2.1 低摩擦入口优先

- capture 的第一目标是“先记下来”，不是“一开始就完美分类”
- 无法确定归属时，允许先落到 `02 Daily/`
- 后续再通过整理或二次命令迁移/提升为 `03 Projects/` 或 `05 Knowledge/`

### 2.2 规则先于写入

- LLM 在写任何笔记前，必须先拿到 vault 的结构和规则
- 目录选择、命名格式、模板字段、链接习惯，都应来自 vault 的显式规则，而不是模型自由发挥

### 2.3 白名单写入

- 默认只允许写入被 policy 显式允许的目录
- 不允许直接写 vault 根目录
- 不允许无规则地新增陌生目录层级
- 不允许在未授权区域批量改写已有内容

### 2.4 模板和命名要可机器执行

- 规则不能只存在 README 文字说明里
- 后续需要逐步沉淀成脚本可读取、可返回给 LLM 的结构化 policy
- 命名、frontmatter、默认模板，最终都要能被稳定复用

### 2.5 先目录归属，再知识沉淀

- 项目记录、当天记录、可复用知识，应该分阶段处理
- capture 阶段优先解决“该写到哪”
- 沉淀阶段再解决“该怎么抽象成知识”

### 2.6 链接比深层目录更重要

- 目录负责归属
- 链接负责关联
- MOC、项目页、Daily 和 Knowledge 之间应通过 `[[wikilinks]]` 建立关系
- 不靠无限加深文件夹层级来解决组织问题

## 3. 目标能力模型

建议把 `life-os-capture` 拆成 5 层能力：

### Level 1: Vault Resolution

- 解析 `LIFE_OS_PATH`
- 校验 vault 是否满足最小结构要求
- 在缺失时提示用户并持久化路径

这是当前已经部分具备的能力。

### Level 2: Taxonomy / Policy Exposure

- 读取 vault 的 `README.md` 和 `AGENTS.md`
- 提取目录树、命名规则、frontmatter 规则、默认落位规则
- 输出给 LLM 一份精简、结构化、稳定的 taxonomy / policy 结果

这是后续最关键的一层，也是整个 skill 从“文档约束”走向“程序约束”的核心。

### Level 3: Destination Decision

- 基于用户意图和当前内容，判断应该写到 `Daily / Projects / Knowledge / Resources`
- 给出目录选择理由
- 在不确定时安全回退到 `02 Daily/`

这一层应由 “LLM 决策 + policy 约束” 共同完成，而不是只靠硬编码。

### Level 4: Controlled Write

- 按规则生成标题
- 按规则选择模板/最小骨架
- 校验写入路径是否在白名单
- 创建新笔记或向已有笔记追加内容
- 自动补最基本的 `[[wikilinks]]`

### Level 5: Post-Capture Processing

- 把 Daily 中成熟的内容提升为 Knowledge
- 把项目专属内容整理到 `03 Projects/项目名/`
- 从一次会话中抽取“项目记录”和“通用经验”两类产物
- 支持后续 review / inbox processing / knowledge extraction

## 4. 功能阶段路线

### Phase 0: 基础收口

目标：先把当前 skill 的边界收清楚，让后续能力有稳定起点。

交付物：

- 明确当前 skill 的支持范围、输入输出和限制
- 补充路线图与设计文档
- 统一现有脚本、README、SKILL 的措辞
- 明确当前最小有效目录集合

完成标准：

- 新接手的人能在 5 分钟内理解 skill 目前能做什么、不能做什么
- 仓库中有清晰的后续开发方向，而不是只有使用说明

### Phase 1: Taxonomy / Policy MVP

目标：把 vault 规则结构化暴露出来。

建议新增能力：

- `get-life-os-taxonomy.ps1`
  - 返回 vault 目录树的最小有效视图
  - 返回允许写入的目录白名单
  - 返回目录用途说明
- `get-life-os-policy.ps1`
  - 返回命名规则
  - 返回 frontmatter 最小字段规则
  - 返回默认目录选择规则
  - 返回链接和模板约束

建议输出格式：

- JSON 优先
- 字段稳定、可供 LLM 直接消费
- 同时保留简要的人类可读说明

完成标准：

- LLM 不必全文阅读整个 vault README，也能获得足够稳定的决策上下文
- policy 输出可明确区分 `02 Daily`、`03 Projects`、`05 Knowledge` 等目录职责

### Phase 2: 目录决策 MVP

目标：让 skill 具备“先判断，再写入”的最小智能。

建议能力：

- 根据输入内容分类为：
  - `daily_capture`
  - `project_note`
  - `knowledge_note`
  - `resource_note`
- 返回：
  - 推荐目录
  - 推荐标题格式
  - 选择理由
  - 置信度
  - 不确定时的回退目录

建议策略：

- 只要不确定，就回退到 `02 Daily/`
- 若内容明确强绑定项目目标或交付，进入 `03 Projects/项目名/`
- 若内容已可脱离原项目复用，进入 `05 Knowledge/`

完成标准：

- skill 在正式写笔记前，能够先给出可解释的目录决策
- 目录决策与 `Life-OS/README.md`、`Life-OS/AGENTS.md` 不冲突

### Phase 3: Controlled Write MVP

目标：安全地真正写入笔记。

建议新增能力：

- `new-life-os-note.ps1`
  - 校验目标路径是否在白名单
  - 根据目录类型生成默认标题
  - 套用最小模板
  - 写入 frontmatter 和正文骨架
- `append-life-os-note.ps1`
  - 向当日日记或指定项目笔记追加内容
  - 避免重复 frontmatter

建议首批支持的目录：

- `02 Daily/`
- `03 Projects/`
- `05 Knowledge/`

建议暂缓支持：

- `04 Areas/`
- `06 Resources/`
- `07 Archive/`
- `90 Templates/`
- `99 Assets/`

完成标准：

- skill 能在不破坏 vault 结构的前提下真正创建新笔记
- 每次写入都可追踪“为什么写到这里”

### Phase 4: Capture 工作流增强

目标：从“能写”升级到“写得对、写得轻、写得方便”。

建议能力：

- `dry-run` 模式
  - 先展示推荐路径、标题、模板预览，不立即落盘
- 双产物 capture
  - 一次会话同时产出：
    - `Daily / Project` 记录
    - `Knowledge` 经验提炼
- `source trace`
  - 记录来源项目、会话、日期
- 基本链接补全
  - 自动链接到项目页、相关 Knowledge、当日日记

完成标准：

- 用户可以先看预览再确认落盘
- skill 能把“项目上下文”和“通用经验”区分开来

### Phase 5: Process / Review / Promote

目标：让 capture 不止停留在“记下来”，而能进入 Life OS 的整理闭环。

建议能力：

- `promote-daily-to-knowledge`
  - 从 Daily 中抽取稳定知识
- `promote-daily-to-project`
  - 把临时记录提升到项目目录
- `review-captures`
  - 列出最近一段时间新增 capture，供用户整理
- `process-inbox-like`
  - 如果未来引入 `01 Inbox/` capture，也能进行整理分流

完成标准：

- `life-os-capture` 不再只是单次写入工具，而是轻量的 capture workflow

## 5. 推荐的最小实现顺序

如果按投入产出比排序，建议这样推进：

1. 路线图与术语统一
2. `taxonomy / policy` 结构化输出
3. 目录白名单机制
4. 目录决策 preview
5. 新建笔记 MVP
6. 追加写入 MVP
7. `dry-run` 与双产物 capture
8. Daily 提升为 Project / Knowledge 的后处理

这样做的原因是：

- 先解决“规则怎么给模型看”
- 再解决“模型怎么安全写”
- 最后再解决“写完以后怎么整理得更好”

## 6. 首批建议明确支持的规则

为了让实现尽快落地，建议第一版把规则收窄到下面这组：

- 只读取 vault 的：
  - `README.md`
  - `AGENTS.md`
- 只支持写入：
  - `02 Daily/`
  - `03 Projects/`
  - `05 Knowledge/`
- 只支持 3 种标题策略：
  - `Daily`: `YYYY-MM-DD`
  - `Project`: `项目名 - 主题`
  - `Knowledge`: `清晰主题名`
- 只支持最小 frontmatter：
  - `tags`
  - `date`
  - `status`
  - `aliases`
  - `source`
- 只做最小链接：
  - 指向项目页
  - 指向相关知识页
  - 指向当天记录

## 7. 暂不建议优先做的事情

下面这些方向有价值，但不建议放在前两阶段：

- 自动读取整个 vault 并做深度语义分类
- 自动生成复杂 MOC
- 自动批量迁移旧笔记
- 自动重写用户已有笔记结构
- 过早引入太多 frontmatter 字段
- 一开始就支持所有目录和所有模板
- 强依赖 Dataview、Templater 等插件的复杂自动化

原因很简单：

- 当前最重要的是“稳定、安全、可解释”
- 不是“功能多”

## 8. 里程碑定义

### Milestone A: Safe Capture Foundation

具备：

- 路径解析
- taxonomy/policy 输出
- 白名单写入规则
- 目录决策预览

这时 `life-os-capture` 已经从“说明文档”升级为“有规则引擎雏形的 skill”。

### Milestone B: Practical Writing

具备：

- 新建笔记
- 追加写入
- 标题规则
- 最小模板
- `dry-run`

这时它已经可以日常使用。

### Milestone C: Knowledge Workflow

具备：

- Daily 到 Project / Knowledge 的提升
- 双产物 capture
- review / process 能力

这时它才真正接近一个 `Life OS capture workflow`，而不只是写文件脚本。

## 9. 建议的下一步

如果按这份路线图继续推进，下一步最值得做的不是直接写“创建笔记”脚本，而是：

1. 定义 `taxonomy` 输出结构
2. 定义 `policy` 输出结构
3. 明确白名单目录
4. 明确目录决策输入输出

因为只要这四件事定义清楚，后面的写入能力就会自然很多，也更不容易和 vault 规则脱节。

## 10. 配套 SOP

本路线图对应的分阶段 SOP 已拆分到 [SOPs README](D:\App\01_Ai\CodeX\skills\life-os-capture\SOPs\README.md)：

- [Phase 0 - 基础收口](D:\App\01_Ai\CodeX\skills\life-os-capture\SOPs\phase-0-foundation.md)
- [Phase 1 - Taxonomy 与 Policy MVP](D:\App\01_Ai\CodeX\skills\life-os-capture\SOPs\phase-1-taxonomy-policy.md)
- [Phase 2 - 目录决策 MVP](D:\App\01_Ai\CodeX\skills\life-os-capture\SOPs\phase-2-destination-decision.md)
- [Phase 3 - Controlled Write MVP](D:\App\01_Ai\CodeX\skills\life-os-capture\SOPs\phase-3-controlled-write.md)
- [Phase 4 - Capture 工作流增强](D:\App\01_Ai\CodeX\skills\life-os-capture\SOPs\phase-4-capture-enhancement.md)
- [Phase 5 - Process / Review / Promote](D:\App\01_Ai\CodeX\skills\life-os-capture\SOPs\phase-5-review-promote.md)
