# Life OS Capture 术语表

本文件用于统一 `life-os-capture` 中的核心术语含义，避免 `README.md`、`SKILL.md`、`ROADMAP.md`、`SOPs/` 和后续脚本命名出现语义漂移。

## 术语

- **capture**
  把一次会话、项目、调试或复盘中的信息写入 `Life OS` vault 的动作。`capture` 强调“先记下来”，不要求第一次就完成最终归档或知识抽象。

- **vault**
  指目标 `Life OS` Obsidian 笔记库本体，而不是 `life-os-capture` 这个 skill 仓库。默认由 `LIFE_OS_PATH` 指向。

- **taxonomy**
  vault 的目录结构与目录职责说明，回答“有哪些可用目录、它们分别负责什么”。

- **policy**
  写入前必须遵守的约束规则集合，通常包括白名单目录、命名规则、frontmatter 规则、链接规则和禁止行为。

- **destination**
  一次 capture 最终选择写入的目标目录或目标笔记位置。

- **controlled write**
  在 `taxonomy` 和 `policy` 约束下执行的受控写入行为。它要求路径安全、目录在白名单内、命名和模板符合规则。

- **promote**
  把较原始、较临时的记录提升为更稳定归属的内容，例如从 `02 Daily/` 提升到 `03 Projects/` 或 `05 Knowledge/`。

- **review**
  对近期 capture 结果进行整理、检查、补链接、判断是否需要提升或归档的动作。

## 使用要求

- 以上定义应视为当前仓库的默认参照。
- 若后续文档或脚本中需要扩展术语，应优先更新本文件。
- 若用户即时指令与术语默认含义冲突，以用户指令为准，但不应静默改写术语定义。
