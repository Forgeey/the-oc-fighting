class_name GuiNavigationPage
extends Control

const SELECTED_WIDTH: float = 285.0
const OTHER_WIDTH: float = 260.0
const BUTTON_HEIGHT: float = 68.0
const SLOT_SPACING: float = 80.0
const MIN_SLOT_SPACING: float = 74.0
const MOVE_DURATION: float = 0.20
const EDGE_MARGIN: float = 24.0

@export var use_background_mask: bool = true

signal demo_requested(demo_id: String)
signal quit_requested
signal input_hint_changed

var _buttons: Array[Button] = []
var _selected_index: int = 0
var _menu_tween: Tween
var _quit_cancel: Button
var _page_transitioning: bool = false

@onready var settings_button: Button = %SettingsDemoButton
@onready var battle_button: Button = %BattleGuiButton
@onready var loading_button: Button = %LoadingUiButton
@onready var map_button: Button = %MapSelectButton
@onready var _quit_button: Button = %QuitButton
@onready var _menu: Control = %Buttons
@onready var _quit_dialog: GuiModal = %QuitDialog
@onready var transition: GuiPageTransition = %PageTransition


func _ready() -> void:
	_buttons = [settings_button, battle_button, loading_button, map_button, _quit_button]
	for index: int in range(_buttons.size()):
		var button := _buttons[index]
		var next := button.get_path_to(_buttons[(index + 1) % _buttons.size()])
		var previous := button.get_path_to(_buttons[(index + _buttons.size() - 1) % _buttons.size()])
		button.focus_next = next
		button.focus_previous = previous
		button.focus_neighbor_top = previous
		button.focus_neighbor_bottom = next
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_entered.connect(_on_button_focused.bind(index))
	settings_button.pressed.connect(func() -> void: demo_requested.emit("settings"))
	battle_button.pressed.connect(func() -> void: demo_requested.emit("battle_gui"))
	loading_button.pressed.connect(func() -> void: demo_requested.emit("loading"))
	map_button.pressed.connect(func() -> void: demo_requested.emit("map_select"))
	_quit_button.pressed.connect(request_quit)
	_quit_cancel = _quit_dialog.add_action("继续演示", "KeepPlayingButton", _quit_dialog.close)
	_quit_dialog.add_action("退出演示", "ConfirmQuitButton", _confirm_quit, true)
	_quit_dialog.cancel_requested.connect(_quit_dialog.close)
	_quit_dialog.visibility_changed.connect(func() -> void: input_hint_changed.emit())
	_menu.resized.connect(_layout_menu.bind(false))
	visibility_changed.connect(_on_visibility_changed)
	_layout_menu(false)
	transition.configure(
		[%MenuTitle, _menu], [Vector2.LEFT, Vector2.RIGHT]
	)


func request_quit() -> void:
	if is_visible_in_tree() and not _page_transitioning and not _quit_dialog.visible:
		_quit_dialog.open(_quit_cancel)


func focus_demo(demo_id: String, focus: bool = true) -> void:
	var button := settings_button
	if demo_id == "battle_gui":
		button = battle_button
	elif demo_id == "loading":
		button = loading_button
	elif demo_id == "map_select":
		button = map_button
	_selected_index = _buttons.find(button)
	_layout_menu(false)
	if focus:
		button.grab_focus()


func set_page_transitioning(active: bool) -> void:
	_page_transitioning = active
	if _menu_tween != null:
		_menu_tween.kill()
	_layout_menu(false)


func get_cancel_hint() -> String:
	return "Esc 取消" if _quit_dialog.visible else "Esc 退出"


func _confirm_quit() -> void:
	_quit_dialog.close(quit_requested.emit)


func _on_button_focused(index: int) -> void:
	_selected_index = index
	_layout_menu(true)


func _layout_menu(animated: bool) -> void:
	if not is_node_ready():
		return
	if _menu_tween != null:
		_menu_tween.kill()
	animated = animated and not _page_transitioning
	if animated:
		_menu_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var spacing := _slot_spacing()
	for index: int in range(_buttons.size()):
		var button := _buttons[index]
		var distance := index - _selected_index
		var width := SELECTED_WIDTH if distance == 0 else OTHER_WIDTH
		var position := Vector2(_menu.size.x - width, (_menu.size.y - BUTTON_HEIGHT) * 0.5 + distance * spacing)
		var opacity := 1.0 if distance == 0 else 0.72
		# 间距收紧后仍放不下的入口先收起，选中项始终留在中间。
		var top := _menu.position.y + position.y
		var fits := top >= EDGE_MARGIN and top + BUTTON_HEIGHT <= size.y - EDGE_MARGIN
		var animate := animated and button.visible
		button.visible = fits
		if animate:
			_menu_tween.tween_property(button, "position", position, MOVE_DURATION)
			_menu_tween.tween_property(button, "size", Vector2(width, BUTTON_HEIGHT), MOVE_DURATION)
			_menu_tween.tween_property(button, "modulate:a", opacity, MOVE_DURATION)
		else:
			button.position = position
			button.size = Vector2(width, BUTTON_HEIGHT)
			button.modulate.a = opacity


func _slot_spacing() -> float:
	# 选中项居中时，最远的入口也要留在页面内，所以先收紧间距。
	var farthest := maxi(_selected_index, _buttons.size() - 1 - _selected_index)
	var available := size.y * 0.5 - EDGE_MARGIN - BUTTON_HEIGHT * 0.5
	return clampf(available / maxf(farthest, 1.0), MIN_SLOT_SPACING, SLOT_SPACING)


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_layout_menu(false)
	elif _menu_tween != null:
		_menu_tween.kill()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not _page_transitioning and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		request_quit()
