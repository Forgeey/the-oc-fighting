class_name FighterLoadout
extends Resource
## 从公共库选择角色的基础状态和招式。

## 提供全游戏招式定义。
@export var move_library: FighterMoveLibrary
## 提供全游戏状态定义。
@export var state_library: FighterStateLibrary
## 提供全游戏转换规则。
@export var transition_library: FighterTransitionLibrary

## 选择本角色装备的招式 ID。
@export var selected_move_ids: Array[StringName] = []
## 按稳定 ID 选择直接装配到根的基础叶子状态，保留前导零。
@export var selected_state_ids: Array[StringName] = []


## 按 ID 选择基础状态和招式，直接收集招式与复合状态持有的共享资源引用。
## 基础状态与招式状态互不重叠；各招式独占执行状态，复合状态成员不被其他招式单独引用。
## 选择方保证引用为库中同一份资源且包含根下的 idle；不处理解锁或指令冲突。
func resolve_selection() -> Dictionary:
	var moves: Array[FighterMoveDefinition] = []
	var compound_states: Array[FighterCompoundStateDefinition] = []
	var states: Array[FighterStateDefinition] = []

	# 从状态库取得基础状态。
	for state in state_library.states:
		if state.state_id in selected_state_ids:
			states.append(state)

	# 直接收集已选招式的执行状态；复合状态同时收集全部成员。
	for move in move_library.moves:
		if move.move_id in selected_move_ids:
			moves.append(move)
			# 根据招式添加状态
			if move.state is FighterStateDefinition:
				states.append(move.state)
			else:
				compound_states.append(move.state)
				states.append_array(move.state.states)
	return {moves = moves, states = states, compound_states = compound_states}
