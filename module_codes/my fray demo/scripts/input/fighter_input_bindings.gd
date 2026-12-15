class_name FighterInputBindings
extends RefCounted
## 负责角色输入规则的装配及设备归属。
## 向FrayInputMap注册物理键绑定与复合输入，并维护设备→FighterInput弱引用。

## 加载战斗输入方面的基本物理按键和动作配置。
const CombatConfig = preload("res://scripts/input/combat_input_config.gd")

## device ID → FighterInput的弱引用，负责设备归属。
static var _device_bindings: Dictionary = {}


class PhysicalKeyBind:
	extends FrayInputBindKey

	func _init(physical_key: int = -1) -> void:
		super(physical_key)

	func _is_pressed_impl(_device: int = 0) -> bool:
		return Input.is_physical_key_pressed(key)


## 在角色输入配置时统一注册基础输入、相对方向和已装备招式的组合键指令。
## 多个角色共用FrayInputMap。
## 返回已装备的同时键command_id → Fray输入名（如combo_L_M）。
static func register_inputs(commands: Array[FighterCommandDefinition]) -> Dictionary[StringName, StringName]:
	# 世界方向left/right/up/down和L/M/H/guard直接绑定物理键。
	for input_name in CombatConfig.KEYS:
		if not FrayInputMap.has_input(input_name):
			var key_binds: Array[FrayInputBindSimple] = []
			for physical_key in CombatConfig.KEYS[input_name]:
				key_binds.append(PhysicalKeyBind.new(physical_key))
			FrayInputMap.add_bind_fray_action(input_name, key_binds)
	# 相对方向dir_4/6表示后/前，其余 dir_*包装上下或组合斜方向。
	# 不另注册同义的forward/backward。jump/crouch属于游戏行为层。
	for direction in [1, 2, 3, 4, 6, 7, 8, 9]:
		var name := StringName("dir_%d" % direction)
		if FrayInputMap.has_input(name):
			continue
		# 将数字方向转化为Fray输入对象，统一进行注册。
		var horizontal: int = (direction - 1) % 3 - 1
		var vertical: int = int((direction - 1) / 3.0) - 1
		var vertical_bind := &"down" if vertical < 0 else &"up"
		var composite: FrayCompositeInput
		if horizontal == 0:
			composite = FraySimpleInput.from_bind(vertical_bind)
		elif vertical == 0:
			composite = _create_front_back(horizontal > 0)
		else:
			var diagonal := FrayCombinationInput.builder().mode_async()
			diagonal.add_component(_create_front_back(horizontal > 0))
			diagonal.add_component_simple(vertical_bind)
			composite = diagonal.build()
		FrayInputMap.add_composite_input(name, composite)
	# 为已装备的COMBINATION指令注册多按钮组合输入。
	# 方向+单按钮使用SINGLE.required_directions，序列另行编译。
	# 返回command_id → combo_*，供FighterInput查询组合状态并检查帧容错。
	var combo_input_by_command: Dictionary[StringName, StringName] = {}
	for command in commands:
		if command.input_kind == FighterCommandDefinition.InputKind.COMBINATION:
			var sorted_buttons := command.buttons.duplicate()
			sorted_buttons.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
			# 相同按钮集合共用定义；各指令的帧容错由FighterInput检查。
			var combo_input_name := StringName("combo_" + "_".join(sorted_buttons))
			if not FrayInputMap.has_input(combo_input_name):
				var combo_builder := FrayCombinationInput.builder().mode_async()
				for button in sorted_buttons:
					combo_builder.add_component_simple(button)
				FrayInputMap.add_composite_input(combo_input_name, combo_builder.build())
			combo_input_by_command[command.command_id] = combo_input_name
	return combo_input_by_command


## 为角色生成Fray序列匹配树，每条输入路径对应一个指令ID。
static func compile_sequences(commands: Array[FighterCommandDefinition]) -> FraySequenceTree:
	var tree := FraySequenceTree.new()
	for command in commands:
		if command.input_kind == FighterCommandDefinition.InputKind.SEQUENCE:
			tree.add(command.command_id, command.create_branch())
	return tree


## 供相对方向输入使用的条件输入组件，斜方向也会复用。
static func _create_front_back(forward: bool) -> FrayConditionalInput:
	var conditional := FrayConditionalInput.builder()
	conditional.add_component_simple(&"right" if forward else &"left")
	conditional.add_component_simple(&"left" if forward else &"right")
	conditional.use_condition(_faces_left)
	return conditional.build()


## 将输入设备绑定到角色FighterInput，并检查活动设备占用。
static func bind_device(device: int, fighter_input: Node) -> bool:
	var current: Node = get_device_input(device)
	# 已停止采样或已禁用的角色输入可让出设备；同时采样的两个角色必须用不同 device。
	if current != null and current != fighter_input and current.is_physics_processing() and not current.controller.disabled:
		push_error("Input device %d already belongs to an active FighterInput." % device)
		return false
	_device_bindings[device] = weakref(fighter_input)
	return true


## 仅解除当前角色的设备绑定。
static func unbind_device(device: int, fighter_input: Node) -> void:
	if get_device_input(device) == fighter_input:
		_device_bindings.erase(device)


## 获取该设备当前绑定的FighterInput。
static func get_device_input(device: int) -> Node:
	var reference: WeakRef = _device_bindings.get(device)
	return reference.get_ref() if reference != null else null


## 通过设备映射查询角色朝向
static func _faces_left(device: int) -> bool:
	var fighter_input: Node = get_device_input(device)
	return fighter_input != null and fighter_input.facing_dir < 0
