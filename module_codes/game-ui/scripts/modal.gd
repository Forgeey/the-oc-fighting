class_name GuiModal
extends Control

const OPEN_DURATION: float = 0.24
const CLOSE_DURATION: float = 0.18

signal cancel_requested
signal opened
signal closed

@export var title_text: String = "提示":
	set(value):
		title_text = value
		if is_node_ready():
			_title.text = value
@export_multiline var description_text: String = "":
	set(value):
		description_text = value
		if is_node_ready():
			_description.text = value

var _buttons: Array[Button] = []
var _transition: Tween
var _progress: float = 0.0
var _closing: bool = false
var _default_focus: Control
var _return_focus: Control
var _after_close: Callable

@onready var _dim: ColorRect = %Dim
@onready var _center: CenterContainer = $Center
@onready var _panel: PanelContainer = %Panel
@onready var _title: Label = %Title
@onready var _description: Label = %Description
@onready var _actions: HBoxContainer = %Actions


func _ready() -> void:
	_title.text = title_text
	_description.text = description_text
	_dim.color = get_theme_color("mask_color", "GuiModal")
	resized.connect(_update_visuals)
	_panel.resized.connect(_update_visuals)
	visibility_changed.connect(_on_visibility_changed)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	_set_progress(0.0)


func add_action(text: String, node_name: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size.y = 44.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	button.pressed.connect(_activate_action.bind(action))
	_actions.add_child(button)
	GuiButtonGlow.attach(button)
	_buttons.append(button)
	_update_focus_loop()
	return button


func open(default_focus: Control = null) -> void:
	if is_visible_in_tree() and not _closing:
		return
	if not visible:
		_return_focus = get_viewport().gui_get_focus_owner()
	_stop_transition()
	_closing = false
	_after_close = Callable()
	_default_focus = default_focus if default_focus != null else (_buttons[0] if not _buttons.is_empty() else self)
	show()
	if not is_visible_in_tree():
		hide()
		return
	_update_visuals()
	_focus_default()
	_transition = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transition.tween_method(_set_progress, _progress, 1.0, OPEN_DURATION * (1.0 - _progress))
	_transition.tween_callback(_finish_open)


func close(after_close: Callable = Callable()) -> void:
	if not visible or _closing:
		return
	_stop_transition()
	_closing = true
	_after_close = after_close
	_transition = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_transition.tween_method(_set_progress, _progress, 0.0, CLOSE_DURATION * _progress)
	_transition.tween_callback(_finish_close)


func is_closing() -> bool:
	return _closing


func is_transitioning() -> bool:
	return _transition != null and _transition.is_running()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _closing:
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel_requested.emit()
		if visible and not _closing:
			close()


func _activate_action(action: Callable) -> void:
	if is_visible_in_tree() and not _closing:
		action.call()


func _set_progress(value: float) -> void:
	_progress = value
	_update_visuals()


func _update_visuals() -> void:
	if not is_node_ready():
		return
	modulate.a = _progress
	_center.size = size
	# The centered panel's top reaches the viewport's bottom at zero progress.
	_center.position = Vector2(0, (size.y + _panel.size.y) * 0.5 * (1.0 - _progress))


func _finish_open() -> void:
	_transition = null
	_set_progress(1.0)
	opened.emit()


func _finish_close() -> void:
	var action := _after_close
	var return_focus := _return_focus
	_release_owned_focus()
	hide()
	if is_instance_valid(return_focus) and return_focus.is_visible_in_tree() and return_focus.focus_mode != Control.FOCUS_NONE:
		var button := return_focus as BaseButton
		if button == null or not button.disabled:
			return_focus.grab_focus()
	closed.emit()
	if action.is_valid():
		action.call()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		return
	_stop_transition()
	_closing = false
	_after_close = Callable()
	_default_focus = null
	_return_focus = null
	_set_progress(0.0)
	_release_owned_focus()
	if visible:
		hide()


func _on_focus_changed(control: Control) -> void:
	if is_visible_in_tree() and control != self and (control == null or not is_ancestor_of(control)):
		_focus_default.call_deferred()


func _focus_default() -> void:
	if not is_visible_in_tree():
		return
	if is_instance_valid(_default_focus) and _default_focus.is_visible_in_tree():
		_default_focus.grab_focus()
	else:
		grab_focus()


func _release_owned_focus() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == self or (focus != null and is_ancestor_of(focus)):
		get_viewport().gui_release_focus()


func _update_focus_loop() -> void:
	for index: int in range(_buttons.size()):
		var button := _buttons[index]
		var next := button.get_path_to(_buttons[(index + 1) % _buttons.size()])
		var previous := button.get_path_to(_buttons[(index + _buttons.size() - 1) % _buttons.size()])
		button.focus_next = next
		button.focus_previous = previous
		button.focus_neighbor_left = previous
		button.focus_neighbor_right = next
		button.focus_neighbor_top = button.get_path_to(button)
		button.focus_neighbor_bottom = button.get_path_to(button)


func _stop_transition() -> void:
	if _transition != null:
		_transition.kill()
		_transition = null


func _exit_tree() -> void:
	_stop_transition()
