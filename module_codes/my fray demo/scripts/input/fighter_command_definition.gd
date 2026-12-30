class_name FighterCommandDefinition
extends Resource
## 保存单个招式的固定输入指令。

enum InputKind { SINGLE, COMBINATION, SEQUENCE }
enum Trigger { PRESS, RELEASE }

const BUTTON_INPUTS: Array[StringName] = [
	&"L", &"M", &"H", &"G",
]

## 独立逻辑命令名，须显式填写：单键攻击用 l／m／h，方向序列如 46L／236L。
## ID 不解析输入，也不是 move_id；序列须另配 input_kind 和 steps。
@export var command_id: StringName = &""

## 选择单键、组合键或序列指令。
@export var input_kind: InputKind = InputKind.SINGLE
## 指定单键由按下还是松开发动。
@export var trigger: Trigger = Trigger.PRESS

## 指定单键或组合键使用的Fray缩写名：L／M／H／G。
@export var buttons: Array[StringName] = [&"L"]
## 按钮触发时允许的相对方向（1～9）；空数组不限。仅用于单键和同时键。
## 下攻击用[1, 2, 3]，前后攻击用 [6, 4],同键招式应配置互斥方向集合。
@export var required_directions: Array[int] = []
## 设置组合键允许的按下间隔帧数。
@export_range(0, 10) var combination_window_frames: int = 2

## 按顺序保存序列指令的方向和按钮。
@export var steps: Array[StringName] = []
## 设置序列相邻步骤的最大间隔毫秒数。
@export_range(1, 2000) var max_step_delay_ms: int = 200
## 设置序列首步的最短蓄力毫秒数。
@export_range(0, 2000) var min_charge_ms: int = 0
## 决定序列是否启用松键识别。
@export var negative_edge := false

## 单键默认在本次采样中识别。与同时键共用按钮时，可等待指定物理帧数让组合优先判定。
@export_range(0, 10) var resolve_delay_frames: int = 0


## 将相对步骤构建为原生分支；方向由输入注册层解释，转向不重新编译。
## 不注册 InputMap，不创建 Matcher，每条指令仅需一条相对路径。
func create_branch() -> FraySequenceBranch:
	var branch := FraySequenceBranch.builder()
	for index in steps.size():
		branch.then(steps[index], max_step_delay_ms, min_charge_ms if index == 0 else 0)
	# 判断是否启用负边沿
	if negative_edge:
		branch.enable_negative_edge()
	return branch.build()
