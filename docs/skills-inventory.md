# Skill 台账

> 索引用途，不是权威清单。**真实可用技能以 `skill` 工具暴露的 available_skills 为准**；
> 台账与运行时不一致时，以运行时为准，并顺手修正本文件。
> 维护规则见仓库根 `AGENTS.md` §「规则：Skill 优先调用与 Skill 台账机制」。

字段：技能名 | 来源（全局/项目/插件包） | 一句话能力 | 典型触发场景 | 前置依赖 | 备注

## 本项目高频命中（ShibaDog）

| 技能名 | 来源 | 一句话能力 | 典型触发场景 | 前置依赖 | 备注 |
|---|---|---|---|---|---|
| gsd-*（gsd-plan-phase / gsd-execute-phase / gsd-secure-phase / gsd-code-review / gsd-verify-work / gsd-progress 等） | 全局（gsd-core） | GSD 的阶段化规划—执行—验证工作流 | 本仓库所有 `.planning/` 阶段工作 | `gsd-tools.cjs` | 阶段状态只在本机 `.planning/`，不进公开仓库 |
| systematic-debugging | 全局（superpowers/ECC） | 先定位根因再改代码的调试纪律 | 渲染异常、构建失败、行为回归 | 无 | 与「严禁误回退」红线配合使用 |
| verification-before-completion | 全局 | 声称完成前必须跑验证并给出输出 | 改完渲染/物理/输入后汇报前 | 无 | 本仓无测试框架，靠 `scripts/check-*` |
| requesting-code-review / receiving-code-review | 全局 | 发起与接收代码审查 | 阶段收口、发版前 | 无 | 与 `gsd-code-review` 可叠加 |
| test-driven-development | 全局（superpowers） | 先写失败断言再实现 | 新增解析器/物理分支 | 无 | C++ 单编译单元，测试是独立 `.cpp` 程序 |
| writing-plans / executing-plans | 全局（superpowers） | 计划与执行分离 | 中大型改造 | 无 | 与 GSD 的 PLAN.md 并存，不替代 |
| docx / xlsx / pptx / pdf | 全局 | Office/PDF 读写与格式化 | 生成验收报告、发布说明 | 对应 python 库 | 与渲染无关，按需加载 |

## 已知技能包

| 技能包 | 来源 | 覆盖范围 | 备注 |
|---|---|---|---|
| superpowers | 全局 | brainstorming → 隔离工作区 → writing-plans → TDD → code review → 分支收尾 | 中大型功能与重构 |
| ECC（Everything Claude Code） | 全局 | 技能 / 子代理 / 命令集合：规划、架构、审查、安全审计、多语言规范 | 按 description 命中自动加载 |
| gsd-core | 全局 | 阶段规划、执行、验证、安全门、路线图 | 本仓 `.planning/` 的驱动方 |
| design-md（references） | 全局引用 | 84 份真实产品 DESIGN.md | 仅在需要视觉参考时读 |

## 待核实

- 本台账只列了与 ShibaDog 直接相关的条目，其余全局技能未逐条抄录（数量大且易漂）。
  当下任务若在表中无匹配，先看 `skill` 工具返回的 available_skills，命中后补进上表。
- 核对日期：2026-11-29
