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


## 战前将招式静态入口解析到本库；叶子按 state_id、组按 state_name 解析，不处理解锁或指令冲突。
## 选择方保证 ID 和引用有效，并包含根下的 idle；解析结果由状态、判定和输入系统共用。
func resolve_selection() -> Dictionary:
	var moves: Array[FighterMoveDefinition] = []
	var compound_states: Array[FighterCompoundStateDefinition] = []
	var root_states: Array[FighterStateDefinition] = []
	var states: Array[FighterStateDefinition] = []
	var root_state_ids: Array[StringName] = selected_state_ids.duplicate()
	var compound_names: Array[StringName] = []
	var group_state_ids: Array[StringName] = []

	# 选出招式，记录其根叶子或复合组入口。
	for move in move_library.moves:
		if move.move_id not in selected_move_ids:
			continue
		moves.append(move)
		if move.state is FighterStateDefinition:
			root_state_ids.append((move.state as FighterStateDefinition).state_id)
		else:
			compound_names.append((move.state as FighterCompoundStateDefinition).state_name)

	# 从库中选出组，收集组成员；成员不会因此被放到根下。
	for group in state_library.compound_states:
		if group.state_name not in compound_names:
			continue
		compound_states.append(group)
		for reference in group.states:
			group_state_ids.append(reference.state_id)

	# 按库顺序收集权威叶子，每个定义只加入一次依赖并集。
	for state in state_library.states:
		var is_root := state.state_id in root_state_ids
		if is_root:
			root_states.append(state)
		if is_root or state.state_id in group_state_ids:
			states.append(state)
	return {moves = moves, root_states = root_states, states = states, compound_states = compound_states}
