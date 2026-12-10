class_name FighterHitStateBuilder
extends RefCounted
## 只按已解析的状态集合离树装配判定子树，不读取装备、招式或转换库。

## 使用选择的状态机状态构建判定系统，返回Manager节点和hit_states判定状态。
func build(states: Array[FighterStateDefinition]) -> Dictionary:
	# 构建判定状态字典和FrayHitStateManager节点。
	var hit_states: Dictionary[FighterHitStateDefinition, FrayHitState2D] = {}
	var manager := FrayHitStateManager2D.new()
	manager.name = &"FrayHitStateManager2D"
	# 根据所选择的状态定义，获取状态定义对应的判定场景实例。
	for state in states:
		# idle、fwalk、bwalk等状态存在共享同一判定框的可能，要避免重复。
		var definition := state.hit_state_definition
		if hit_states.has(definition):	continue
		var hit_state := definition.hit_state_scene.instantiate() as FrayHitState2D
		hit_state.name = "%s_%d" % [hit_state.name, hit_states.size()]
		# 碰撞形状初始化，然后添加到判定管理器。
		hit_state.active_hitboxes = 0
		hit_state.deactivate()
		manager.add_child(hit_state)
		hit_states[definition] = hit_state
	return {
		"manager": manager,
		"hit_states": hit_states,
	}
