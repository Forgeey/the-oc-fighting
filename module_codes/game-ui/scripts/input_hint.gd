class_name GuiInputHint
extends PanelContainer

const ICONS: Dictionary = {
	"up": preload("res://assets/ui/godot/arrow_up.png"),
	"down": preload("res://assets/ui/godot/arrow_down.png"),
	"right": preload("res://assets/ui/godot/arrow_right.png"),
	"keyboard": preload("res://assets/ui/godot/controls.png"),
	"back": preload("res://assets/ui/godot/back.png"),
	"mouse": preload("res://assets/ui/godot/mouse.png"),
}

var _items: HBoxContainer
var _mode: String = ""
var _back_label: Label


func _ready() -> void:
	theme_type_variation = &"InputHintPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items = HBoxContainer.new()
	_items.name = "Items"
	_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items.add_theme_constant_override("separation", 28)
	add_child(_items)
	show_navigation_hints()


func show_navigation_hints() -> void:
	if _mode == "navigation":
		return
	_clear_items()
	_mode = "navigation"
	_add_hint("SelectHint", ["up", "down"], "选择")
	_add_hint("ConfirmHint", ["keyboard"], "Enter 确认")
	_add_hint("MouseHint", ["mouse"], "鼠标选择")


func show_settings_hints(cancel_text: String) -> void:
	if _mode != "settings":
		_clear_items()
		_mode = "settings"
		_add_hint("CategoryHint", ["up", "down"], "切换分类")
		_add_hint("EnterListHint", ["right"], "进入配置")
		_add_hint("TabHint", ["keyboard"], "Tab 切换")
		_add_hint("ConfirmHint", ["keyboard"], "Enter 确认")
		_back_label = _add_hint("BackHint", ["back"], cancel_text)
	_back_label.text = cancel_text


func _clear_items() -> void:
	for child: Node in _items.get_children():
		_items.remove_child(child)
		child.queue_free()
	_back_label = null


func _add_hint(node_name: String, icon_names: Array[String], text: String) -> Label:
	var group := HBoxContainer.new()
	group.name = node_name
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 8)
	_items.add_child(group)
	var icons := HBoxContainer.new()
	icons.name = "Icons"
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.add_theme_constant_override("separation", 4)
	group.add_child(icons)
	for icon_name: String in icon_names:
		var icon := TextureRect.new()
		icon.texture = ICONS[icon_name]
		icon.custom_minimum_size = Vector2(16, 16)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icons.add_child(icon)
	var label := Label.new()
	label.name = "Text"
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	group.add_child(label)
	return label
