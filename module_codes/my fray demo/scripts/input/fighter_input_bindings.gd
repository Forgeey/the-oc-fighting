class_name FighterInputBindings
extends RefCounted
## 输入方案与设备归属的静态注册表。
## 向 FrayInputMap 注册动作绑定/复合输入/组合输入，并维护设备→FighterInput弱引用。

## 列出需要接入Fray的Godot InputMap基础动作。
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"crouch", &"light_attack", &"medium_attack", &"heavy_attack", &"guard",
]
## 为相对角色朝向的移动提供可读名称。
const FORWARD := &"dir_6"
const BACKWARD := &"dir_4"
## device ID → FighterInput 的弱引用；负责设备归属，不保存序列历史或组合技进度。
static var _device_bindings: Dictionary = {}


## 将Godot项目已配置的基础动作绑定到Fray，并注册八个相对方向。
## 斜向由前后条件组件与上下组件组成。
static func register_base_inputs() -> void:
	# 为FrayInputMap绑定Godot动作。
	for action in ACTIONS:
		if not FrayInputMap.has_input(action):
			FrayInputMap.add_bind_action(action, action)
	# 为8个方向绑定动作（前、后、前下等）。
	for direction in [1, 2, 3, 4, 6, 7, 8, 9]:
		var name := StringName("dir_%d" % direction)
		if FrayInputMap.has_input(name):
			continue
		# 将数字方向转化为Fray输入对象，统一进行注册。
		var horizontal: int = (direction - 1) % 3 - 1
		var vertical: int = int((direction - 1) / 3.0) - 1
		var vertical_bind := &"move_down" if vertical < 0 else &"move_up"
		var composite: FrayCompositeInput
		if horizontal == 0:
			composite = FraySimpleInput.from_bind(vertical_bind)
		elif vertical == 0:
			composite = _create_horizontal(horizontal > 0)
		else:
			var diagonal := FrayCombinationInput.builder().mode_async()
			diagonal.add_component(_create_horizontal(horizontal > 0))
			diagonal.add_component_simple(vertical_bind)
			composite = diagonal.build()
		FrayInputMap.add_composite_input(name, composite)


## 每次创建独立组件，避免将已注册的复合名称误当 bind 或共享组件所有权。
static func _create_horizontal(forward: bool) -> FrayConditionalInput:
	var conditional := FrayConditionalInput.builder()
	conditional.add_component_simple(&"move_right" if forward else &"move_left")
	conditional.add_component_simple(&"move_left" if forward else &"move_right")
	conditional.use_condition(_faces_left)
	return conditional.build()


## 基础输入可重复确保；仅多按钮组合定义依赖当前装备的指令。
static func register_inputs(commands: Array[FighterCommandDefinition]) -> Dictionary:
	register_base_inputs()
	# 注册指令组合输入，未来可能设计多攻击键组合输入的招式
	var combinations := {}
	for command in commands:
		if command.input_kind != FighterCommandDefinition.InputKind.COMBINATION:
			continue
		var buttons := command.buttons.duplicate()
		buttons.sort()
		# ASYNC 定义仅由按钮决定；帧容错仍由各 command 在游戏薄层检查。
		var name := StringName("game_combo_" + "_".join(buttons))
		if not FrayInputMap.has_input(name):
			var combination := FrayCombinationInput.builder().mode_async()
			for button in buttons:
				combination.add_component_simple(button)
			FrayInputMap.add_composite_input(name, combination.build())
		combinations[command.command_id] = name
	return combinations

## 将输入设备绑定到角色 FighterInput，并检查活动设备占用。
static func bind_device(device: int, fighter_input: Node) -> bool:
	var current: Node = get_device_input(device)
	# 已停止采样或已禁用的角色输入可让出设备；同时采样的两个角色必须用不同 device。
	if current != null and current != fighter_input and current.is_physics_processing() and not current.controller.disabled:
		push_error("Input device %d already belongs to an active FighterInput." % device)
		return false
	_device_bindings[device] = weakref(fighter_input)
	return true


## 仅解除当前角色仍然拥有的设备绑定。
static func unbind_device(device: int, fighter_input: Node) -> void:
	if get_device_input(device) == fighter_input:
		_device_bindings.erase(device)


## 获取该设备当前绑定的 FighterInput。
static func get_device_input(device: int) -> Node:
	var reference: WeakRef = _device_bindings.get(device)
	return reference.get_ref() if reference != null else null


## 通过设备映射查询角色朝向
static func _faces_left(device: int) -> bool:
	var fighter_input: Node = get_device_input(device)
	return fighter_input != null and fighter_input.facing_dir < 0
