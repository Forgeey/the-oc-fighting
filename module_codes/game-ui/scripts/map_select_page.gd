class_name GuiMapSelectPage
extends Control

const UNSELECTED_ALPHA: float = 0.4
const CENTER_WIDTH_RATIO: float = 0.5
const SIDE_SCALE: float = 0.6
const MOVE_DURATION: float = 0.20
const ENTER_SCALE: float = 0.86
const EXIT_SCALE: float = 1.25

@export var use_background_mask: bool = true

signal exit_requested

var selected_index: int = 0
var _map_buttons: Array[Button] = []
var _rest_buttons: Array[Dictionary] = []
var _tween: Tween
var _page_transitioning: bool = false

@onready var _maps: Control = %Maps
@onready var transition: GuiPageTransition = %PageTransition


func _ready() -> void:
	for child: Node in _maps.get_children():
		var button := child as Button
		if button == null:
			continue
		button.focus_entered.connect(_select_map.bind(_map_buttons.size()))
		_map_buttons.append(button)
	_maps.resized.connect(_on_maps_resized)
	_layout_maps(false)
	transition.configure([%Title], [Vector2.UP])
	transition.phase_changed.connect(_on_transition_phase_changed)


func begin(focus: bool = true) -> void:
	_select_map(0, false)
	if focus:
		_map_buttons[0].grab_focus()


func focus_selected() -> void:
	_map_buttons[selected_index].grab_focus()


func set_page_transitioning(active: bool) -> void:
	_page_transitioning = active
	if active:
		if _tween != null:
			_tween.kill()
			_tween = null
		_layout_maps(false)


func _focus_map(index: int) -> void:
	# 先展开目标缩略图再抓焦点，折叠起来的按钮不能直接获得焦点。
	_select_map(index)
	_map_buttons[index].grab_focus()


func _select_map(index: int, animated: bool = true) -> void:
	selected_index = index
	_layout_maps(animated)


func _layout_maps(animated: bool) -> void:
	var count := _map_buttons.size()
	var area := _maps.size
	var center_size := Vector2(area.x * CENTER_WIDTH_RATIO, area.y)
	var side_size := center_size * SIDE_SCALE
	var middle := area * 0.5
	var previous := wrapi(selected_index - 1, 0, count)
	var next := wrapi(selected_index + 1, 0, count)
	if _tween != null:
		_tween.kill()
		_tween = null
	if animated:
		_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for index: int in range(count):
		var button := _map_buttons[index]
		var preview := button.get_node("Preview") as ColorRect
		preview.modulate.a = 1.0 if index == selected_index else UNSELECTED_ALPHA
		# 选中的地图居中放大，左右相邻的地图缩小并埋一半在它后面，其余折叠收起。
		var target := Rect2(middle - center_size * 0.5, center_size)
		if index != selected_index:
			var direction := -1.0 if index == previous else 1.0
			target = Rect2(Vector2(middle.x + direction * center_size.x * 0.5, middle.y) - side_size * 0.5, side_size)
		button.z_index = 1 if index == selected_index else 0
		if index != selected_index and index != previous and index != next:
			if animated:
				_tween.tween_property(button, "modulate:a", 0.0, MOVE_DURATION)
			else:
				button.visible = false
				button.modulate.a = 0.0
			continue
		if not button.visible:
			# 刚展开的地图直接落在目标位置，再淡入。
			button.position = target.position
			button.size = target.size
			button.modulate.a = 0.0
			button.visible = true
		if animated:
			_tween.tween_property(button, "position", target.position, MOVE_DURATION)
			_tween.tween_property(button, "size", target.size, MOVE_DURATION)
			_tween.tween_property(button, "modulate:a", 1.0, MOVE_DURATION)
		else:
			button.position = target.position
			button.size = target.size
			button.modulate.a = 1.0
	if animated:
		_tween.chain().tween_callback(_hide_folded_maps)
	else:
		_capture_transition_rest()


func _hide_folded_maps() -> void:
	for button: Button in _map_buttons:
		if is_zero_approx(button.modulate.a):
			button.visible = false
	_capture_transition_rest()


func _capture_transition_rest() -> void:
	_rest_buttons.clear()
	for button: Button in _map_buttons:
		_rest_buttons.append({
			"position": button.position,
			"size": button.size,
			"modulate": button.modulate,
			"visible": button.visible,
		})


func _on_maps_resized() -> void:
	_layout_maps(false)
	if transition != null and transition.phase > 0.0:
		_apply_transition_pose(transition.phase, transition.entering)


func _on_transition_phase_changed(phase: float) -> void:
	_apply_transition_pose(phase, transition.entering)


func _restore_transition_rest() -> void:
	_maps.pivot_offset = _maps.size * 0.5
	_maps.scale = Vector2.ONE
	_maps.modulate = Color.WHITE


func _apply_transition_pose(phase: float, entering: bool) -> void:
	if not is_node_ready():
		return
	_restore_transition_rest()
	# 整个地图选择组统一放大淡入淡出。
	var scale_value := lerpf(1.0, ENTER_SCALE, phase) if entering else lerpf(1.0, EXIT_SCALE, phase)
	_maps.scale = Vector2(scale_value, scale_value)
	_maps.modulate.a = 1.0 - phase


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _page_transitioning:
		return
	if event.is_action_pressed(&"ui_left", true):
		get_viewport().set_input_as_handled()
		_focus_map(wrapi(selected_index - 1, 0, _map_buttons.size()))
	elif event.is_action_pressed(&"ui_right", true):
		get_viewport().set_input_as_handled()
		_focus_map(wrapi(selected_index + 1, 0, _map_buttons.size()))


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not _page_transitioning and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		exit_requested.emit()
