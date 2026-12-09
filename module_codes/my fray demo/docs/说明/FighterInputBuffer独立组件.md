# FighterInputBuffer 独立组件

2026-12-08。`scripts/input/fighter_input_buffer.gd` 定义可实例化的 Node 类，继承 `FrayInputBuffer`。现已作为 FighterInputBuffer 子节点挂到 Fighter 场景，替代 FighterState 内的待执行指令记录；每个角色各持有一个实例。

父类的按键缓冲和窗口接口继续使用原有毫秒语义。新增接口接收已识别且对应当前状态取消边的 command_id，使用调用方传入的动作帧数；不自动监听 Matcher，不设置设备，不自建时钟或登记转换边。grounded 等执行条件由 Fray 在提交帧统一检查。

2026-12-09 接线与命名说明：持续识别输入，窗口内按序保存取消候选；提交帧由原生推进器依次尝试，失败继续下一条，首次成功后结束本次取消。`FighterInput.command_recognized` 是识别完成信号，不表示缓冲成功；它连接到 `Fighter._route_command_to_buffer()`。该函数先调用当前状态的 `buffer_cancel_command()`，由状态筛选取消边并写入 `Fighter.input_buffer`；其余命令交给 `FrayBufferedInputAdvancer.buffer_sequence()`。`FighterInput` 不直接访问 `FighterInputBuffer`，但仍持有原生推进器引用，用于配置时限和清理队列。`buffer_cancel_command()` 返回 true 表示接管该取消命令，包括拒绝窗口外的命令；组件的 `buffer_command()` 返回 true 才表示实际存入成功。

| 接口 | 行为 |
| --- | --- |
| start_command_window(Vector2i(x, y)) | 开始本次接收区间 `[x,y)`，清除上次记录；空区间不接收 |
| buffer_command(command, action_frame) | 区间内将非空候选追加到列表，成功返回 true；保持接收顺序 |
| consume_buffered_commands(action_frame) | 第 y 帧返回候选数组并关闭窗口；提前调用返回空数组但保留记录，超过 y 则丢弃并关闭窗口 |
| clear_command_window() | 关闭指令窗口并丢弃记录，供动作退出、中断、失焦、换设备时调用 |
| clear_buffer() | 执行父类的按键缓冲清理，同时清除本组件的指令窗口 |

接口示例（实际帧数由当前状态传入）：

```gdscript
buffer.start_command_window(Vector2i(1, 15))
buffer.buffer_command(&"m", 5)       # true，追加 m
buffer.buffer_command(&"46L", 6)     # true，追加 46L
buffer.consume_buffered_commands(14)          # []，继续等待
var commands := buffer.consume_buffered_commands(15)  # [m, 46L]，且已清除记录
```

当前接线由输入层按顺序提交指令，状态筛选取消边后交给组件，动作层在推进器处理前按动作帧调用 consume_buffered_commands，将候选逐条交给原生 FrayBufferedInputAdvancer。推进器检查转换条件，失败出队后继续下一条，不回填重试。源状态在提交帧退出时清空原生队列的剩余条目，防止候选进入下一动作。单个组件只服务一个角色当前动作，窗口直接取已有状态配置。提交前按动作帧等待，不使用原生队列的真实时间过期机制；不新增 paused 控制。

本组件不负责判断 m 或 46L 是否为当前状态的合法后续，也不负责自动检测状态退出或设备变化。状态退出调用 clear_command_window；输入历史清除则由 Fighter 重设当前动作窗口并清除记录，使恢复输入后仍能在剩余接收区间内输入新指令。

当前替换与丢弃规则：窗口内取消候选按输入顺序累积，接收时不检查执行条件；窗口外的取消输入丢弃；到提交帧统一消费，取首条能够转换的候选，其余不延续到下一状态；全部失败则本次取消结束，不跨帧重试。错过提交帧、动作退出或新动作开始均清除旧记录。这是本项目选定的规则，不作为真人快打内部实现的断言。候选只竞争当前这一次转换，不支持提前输入多段路线。
