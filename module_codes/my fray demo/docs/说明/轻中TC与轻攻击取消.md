# 轻中 TC 与轻攻击取消

2026-12-08。默认角色装备轻攻击、46L 能量波和 `03010001` 轻中组合技。

## 操作与时序

- 轻中 TC：按 J（轻），随后按 K（中）。单独 K 不发动第二击。
- 轻攻击取消能量波：先 J 起手，再输入后→前→J；面朝右是 A→D→J，面朝左是 D→A→J。46L 仍由现有单一 Matcher 识别，相邻步骤最多 200 ms。
- 两种后续都在轻攻击动作帧 `[1,15)` 接收，即第 1～14 帧接收，第 15 帧提交一次。第 0 帧及第 15 帧起的新输入不作为本次取消；按输入提交给当前状态时的动作帧判断。
- 第一击仍执行原来的 `[10,14)` 攻击窗口；无可执行后续就完整执行 24 帧。两种取消均允许挥空，但提交时要求 grounded；接收时不检查执行条件。
- 按序记录取消候选：先 M 后 46L 就先尝试 M，M 失败才尝试 46L；反向输入则反向尝试。首次转换成功后丢弃其余候选，不排队到下一段。转换 priority 仍用于原生边的裁决，不改变候选顺序。

## 资源配置

```text
root
├─ light_attack                         原有第一击 A
├─ fireball                             原有能量波
└─ combo_lm                             原生 FrayCompoundState
   └─ combo_lm_followup                  第二击 B，start_state
```

第二击使用 `BasicAttackState`、轻攻击动画和同一份判定姿态，只新增独立状态定义 `0301000100`。每次进入从第 0 帧计数，24 帧完成；共享姿态在 A 退出时关闭，B 进入时重新启用，不复制图片或判定场景。

`resource/state_machine/transition_library.tres` 配置 A→combo_lm、A→fireball 两条 IMMEDIATE 命令边，advance_conditions 都写 `can_cancel`；combo_lm→idle 使用 AT_END。组不指定 end_state，不添加 done。

| 配置位置 | 含义 |
| --- | --- |
| light_attack_state.tres 的 cancel_window | 唯一接收区间 `[1,15)`；上界 15 同时表示提交帧 |
| 转换的 advance_conditions | 使用已有条件数组中的 can_cancel，查询活动状态是否到达提交帧 |

窗口只保存在 `FighterStateDefinition.cancel_window`，不在每条连接上重复保存接收窗口或提交帧。作者设置 `0 ≤ x < y ≤ total_frames`，空区间禁止取消；仅在 `[x,y)` 内按序记录取消候选，第 y 帧统一提交。`FighterState.can_cancel()` 只在有效区间的上界帧返回 true，不改变 is_done_processing()；整招仍等待 total_frames 完成。例如改为 `[8,20)`，两种后续就都从第 8 帧开始接收，第 20 帧执行。

选择 TC Move 只装配组和注册单键 `m`；起手 A 仍通过轻攻击 Move 明确选装。Builder 根据当前容器已装配的起点和终点筛选转换，不另外配置招式授权；本次没有新增长路线依赖或前缀闭包系统。

## 命令接收与执行

场景恢复原生 `FrayBufferedInputAdvancer`，删除 `FighterInputAdvancer`。`FighterInput` 保持同源消费、序列优先识别和单键裁决；同一采样批次的已识别命令按终结按键的来源顺序发出 command_recognized。批次列表当次清空，不跨帧保存失败输入；特殊指令仍独占其终结按键，不额外生成普通轻攻击。

Fighter 将已识别命令交给当前叶子的 buffer_cancel_command()。状态通过直接父容器 get_next_transitions() 查询已有输入边；IMMEDIATE 且 advance_conditions 包含 can_cancel 的边属于取消输入。接收时只筛选取消边，不检查 prereqs 或 advance_conditions；候选交给 fighter.input_buffer.buffer_command()，组件在接收区间内按序保存。状态本身不保存候选列表。属于取消的窗口外输入直接丢弃，其他命令交给原生推进器。没有第二张连接表，也不保存目标状态或转换资源引用。

Builder 仍注册原生 FrayInputTransitionSequence，不生成每条边专用的取消条件，也不向 Fighter 登记连接。can_cancel 条件直接调用 `fighter.get_active_leaf().can_cancel()`，没有 Fighter.can_cancel 转发函数或 condition_methods 映射。

状态每次推进动作帧后调用 input_buffer.consume_buffered_commands(elapsed_frames)，仅在区间上界取出候选数组并关闭窗口，再逐条调用原生推进器 buffer_sequence()；记录从组件转交队列，不重复保存。物理顺序为输入采样 -50 → 状态计时 0 → 原生推进器 25 → 普通推进 50，因此第 15 帧提交就在第 15 帧转换。执行时原生状态机统一检查所有条件；失败即出队并继续下一条，成功则源状态退出时清空剩余队列，全部失败也不跨帧重试。起手和后续在同批输入、起手尚未发动时，不视为接收区间内的后续。

源动作进入时以已有状态配置开启组件窗口，退出时关闭并丢弃记录；失焦、设备变更、禁用控制器及清输入历史通过 history_cleared 重设当前动作的接收区间并丢弃旧指令，不重置动作帧。恢复输入后若仍在原区间内可接收新指令。共享状态定义不共享组件运行记录。自然出口仍等动作完成，不需要额外父组退出条件。

## 验证

`tests/movement/run_headless.py --suite cancel` 覆盖真实按键输入、接收起止边界、FIFO 候选、动态条件与失败后继续尝试、成功后的剩余候选清理、同批来源顺序、B 的独立判定与完整收招、双向 46L、投射物时点、中断／输入清理、失败不重试、角色隔离、未装备招式的连接筛选及第 15 帧真实物理调度。`resources` 验证编辑器保存与新进程重载后的接收区间。

目前实现两段 TC 和当前一次取消的多个候选；不含多后缀拨入、B→C、伤害结算或命中确认条件。候选在一次取消结束后清除，不是完整路线会话。
