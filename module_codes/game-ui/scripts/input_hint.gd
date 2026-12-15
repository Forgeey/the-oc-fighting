class_name GuiInputHint
extends PanelContainer

const ICONS: Dictionary = {
	"left": preload("res://assets/ui/godot/arrow_left.png"),
	"up": preload("res://assets/ui/godot/arrow_up.png"),
	"down": preload("res://assets/ui/godot/arrow_down.png"),
	"right": preload("res://assets/ui/godot/arrow_right.png"),
	"keyboard": preload("res://assets/ui/godot/controls.png"),
	"back": preload("res://assets/ui/godot/back.png"),
	"mouse": preload("res://assets/ui/godot/mouse.png"),
}
const ACTION_TOOLTIPS: Dictionary = {
	&"ui_up": "向上选择",
	&"ui_down": "向下选择",
	&"ui_right": "进入当前分类的配置",
	&"ui_focus_next": "切换到下一个控件；Shift 点击反向切换",
	&"ui_accept": "确认当前选项",
	&"ui_cancel": "返回或取消",
	&"battle_hit_1p": "A：1P 受击",
	&"battle_hit_2p": "D：2P 受击",
	&"battle_super_1p": "F：1P 大招",
	&"battle_super_2p": "G：2P 大招",
	&"battle_reset": "R：重置战斗 GUI 演示",
}

signal action_requested(action: StringName)

var _items: HBoxContainer
var _mode: String = ""
var _back_label: Button
var _selection_label: Button
var _action_buttons: Dictionary = {}
var _popup: PopupMenu
var _protected_popup: PopupMenu
var _protected_popup_flag: bool = false

@onready var _window: Window = get_window()


func _ready() -> void:
	theme_type_variation = &"InputHintPanel"
	mouse_filter = Control.MOUSE_FILTER_PASS
	_items = HBoxContainer.new()
	_items.name = "Items"
	_items.mouse_filter = Control.MOUSE_FILTER_PASS
	_items.add_theme_constant_override("separation", 28)
	add_child(_items)
	_window.focus_entered.connect(_on_window_focus_entered)
	show_navigation_hints()


func show_navigation_hints(cancel_text: String = "Esc 退出") -> void:
	if _mode != "navigation":
		_clear_items()
		_mode = "navigation"
		_selection_label = _add_hint("SelectHint", ["up", "down"], [&"ui_up", &"ui_down"], "选择")
		_add_hint("ConfirmHint", ["keyboard"], [&"ui_accept"], "Enter 确认")
		_add_hint("MouseHint", ["mouse"], [&"ui_accept"], "鼠标选择")
		_back_label = _add_hint("BackHint", ["back"], [&"ui_cancel"], cancel_text)
	_back_label.text = cancel_text
	_back_label.tooltip_text = cancel_text


func show_settings_hints(cancel_text: String, sidebar_focus: bool = true) -> void:
	if _mode != "settings":
		_clear_items()
		_mode = "settings"
		_selection_label = _add_hint("CategoryHint", ["up", "down"], [&"ui_up", &"ui_down"], "切换分类")
		_add_hint("EnterListHint", ["right"], [&"ui_right"], "进入配置")
		_add_hint("TabHint", ["keyboard"], [&"ui_focus_next"], "Tab 切换")
		_add_hint("ConfirmHint", ["keyboard"], [&"ui_accept"], "Enter 确认")
		_back_label = _add_hint("BackHint", ["back"], [&"ui_cancel"], cancel_text)
	_selection_label.text = "切换分类" if sidebar_focus else "选择"
	_back_label.text = cancel_text
	_back_label.tooltip_text = cancel_text


func set_action_enabled(action: StringName, enabled: bool) -> void:
	for button: Button in _action_buttons.get(action, []):
		button.disabled = not enabled


func show_battle_hints() -> void:
	if _mode == "battle":
		return
	_clear_items()
	_mode = "battle"
	_add_hint("Hit1PHint", ["keyboard"], [&"battle_hit_1p"], "A 1P 受击")
	_add_hint("Hit2PHint", ["keyboard"], [&"battle_hit_2p"], "D 2P 受击")
	_add_hint("Super1PHint", ["keyboard"], [&"battle_super_1p"], "F 1P 大招")
	_add_hint("Super2PHint", ["keyboard"], [&"battle_super_2p"], "G 2P 大招")
	_add_hint("ResetHint", ["keyboard"], [&"battle_reset"], "R 重置")
	_back_label = _add_hint("BackHint", ["back"], [&"ui_cancel"], "Esc 返回导航")


func show_loading_hints() -> void:
	if _mode == "loading":
		return
	_clear_items()
	_mode = "loading"
	_back_label = _add_hint("BackHint", ["back"], [&"ui_cancel"], "Esc 返回导航")


func show_map_select_hints() -> void:
	if _mode == "map_select":
		return
	_clear_items()
	_mode = "map_select"
	_add_hint("MapHint", ["left", "right"], [&"ui_left", &"ui_right"], "选择地图", ["选择左边的地图", "选择右边的地图"])
	_back_label = _add_hint("BackHint", ["back"], [&"ui_cancel"], "Esc 返回导航")


func set_popup(popup: PopupMenu) -> void:
	_popup = popup


func _on_window_focus_entered() -> void:
	if not is_visible_in_tree() or not is_instance_valid(_popup) or not _popup.visible or not _popup.popup_window:
		return
	var hovered := get_viewport().gui_get_hovered_control() as Button
	if hovered == null or hovered.disabled or not is_ancestor_of(hovered):
		return
	# Parent-window focus changes happen before _input and normally dismiss a popup.
	_protected_popup = _popup
	_protected_popup_flag = _popup.popup_window
	_popup.popup_window = false
	_restore_popup_flag.call_deferred()


func _input(_event: InputEvent) -> void:
	_restore_popup_flag()


func _restore_popup_flag() -> void:
	if is_instance_valid(_protected_popup):
		_protected_popup.popup_window = _protected_popup_flag
	_protected_popup = null


func _exit_tree() -> void:
	_restore_popup_flag()
	if is_instance_valid(_window) and _window.focus_entered.is_connected(_on_window_focus_entered):
		_window.focus_entered.disconnect(_on_window_focus_entered)


func _clear_items() -> void:
	_restore_popup_flag()
	_popup = null
	for child: Node in _items.get_children():
		_items.remove_child(child)
		child.queue_free()
	_action_buttons.clear()
	_back_label = null
	_selection_label = null


func _add_hint(node_name: String, icon_names: Array[String], actions: Array[StringName], text: String, tooltips: Array[String] = []) -> Button:
	var group := HBoxContainer.new()
	group.name = node_name
	group.mouse_filter = Control.MOUSE_FILTER_PASS
	group.add_theme_constant_override("separation", 4)
	_items.add_child(group)
	var icons := HBoxContainer.new()
	icons.name = "Icons"
	icons.mouse_filter = Control.MOUSE_FILTER_PASS
	icons.add_theme_constant_override("separation", 4)
	group.add_child(icons)
	for index: int in range(icon_names.size()):
		var icon := _make_button(icon_names[index].to_pascal_case() + "Button", actions[index], tooltips[index] if index < tooltips.size() else "")
		icon.icon = ICONS[icon_names[index]]
		icons.add_child(icon)
	var label := _make_button("Text", actions[-1], tooltips[-1] if not tooltips.is_empty() else "")
	label.text = text
	group.add_child(label)
	return label


func _make_button(node_name: String, action: StringName, tooltip: String = "") -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(24, 24)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.theme_type_variation = &"InputHintButton"
	button.tooltip_text = tooltip if not tooltip.is_empty() else ACTION_TOOLTIPS[action]
	button.gui_input.connect(_on_button_input.bind(button))
	button.pressed.connect(_request_action.bind(button, action))
	if not _action_buttons.has(action):
		_action_buttons[action] = []
	_action_buttons[action].append(button)
	GuiButtonGlow.attach(button)
	return button


func _on_button_input(event: InputEvent, button: Button) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		button.set_meta("reverse_focus", event.shift_pressed)


func _request_action(button: Button, action: StringName) -> void:
	var requested := action
	if action == &"ui_focus_next" and button.get_meta("reverse_focus", false):
		requested = &"ui_focus_prev"
	action_requested.emit(requested)
