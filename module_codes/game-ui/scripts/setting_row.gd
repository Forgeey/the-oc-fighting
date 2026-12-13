class_name GuiSettingRow
extends PanelContainer

signal value_changed(key: String, value: Variant)
signal key_capture_requested(key: String)
signal description_requested(key: String)

var setting_key: String
var setting_label: String
var setting_description: String
var editor: Control
var _value_label: Label
var _popup_anchor: Vector2
var _popup_origin: Vector2
var _popup_pending: bool = false


func configure(definition: Dictionary, value: Variant) -> void:
	set_process(false)
	setting_key = definition.key
	setting_label = definition.label
	setting_description = definition.get("description", definition.hint)
	name = setting_key.to_pascal_case() + "Row"
	theme_type_variation = &"SettingRowPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 64.0
	gui_input.connect(_on_description_input)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 24)
	add_child(layout)
	var title := Label.new()
	title.text = definition.label
	title.add_theme_font_size_override("font_size", 17)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layout.add_child(title)
	var field := HBoxContainer.new()
	field.custom_minimum_size.x = 280.0
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(field)
	match definition.kind:
		"choice":
			var choice := OptionButton.new()
			for option: String in definition.options:
				choice.add_item(option)
			choice.select(int(value))
			choice.item_selected.connect(func(index: int) -> void: value_changed.emit(setting_key, index))
			choice.get_popup().about_to_popup.connect(_follow_popup.bind(choice))
			editor = choice
		"toggle":
			var toggle := GuiSettingSwitch.new()
			toggle.button_pressed = bool(value)
			toggle.toggled.connect(func(enabled: bool) -> void:
				value_changed.emit(setting_key, enabled)
			)
			editor = toggle
		"slider":
			var slider := HSlider.new()
			slider.min_value = definition.min
			slider.max_value = definition.max
			slider.step = 1.0
			slider.value = float(value)
			slider.custom_minimum_size = Vector2(196.0, 42.0)
			slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_value_label = Label.new()
			_value_label.custom_minimum_size.x = 64.0
			_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_value_label.text = "%d%%" % int(value)
			_value_label.add_theme_color_override("font_color", GuiTheme.TEXT)
			slider.value_changed.connect(func(amount: float) -> void:
				_value_label.text = "%d%%" % int(amount)
				value_changed.emit(setting_key, int(amount))
			)
			editor = slider
		"key":
			var key_button := Button.new()
			key_button.text = OS.get_keycode_string(int(value))
			key_button.pressed.connect(func() -> void: key_capture_requested.emit(setting_key))
			editor = key_button
	editor.name = "Editor"
	editor.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	editor.size_flags_horizontal = Control.SIZE_SHRINK_END if definition.kind == "toggle" else Control.SIZE_EXPAND_FILL
	field.alignment = BoxContainer.ALIGNMENT_END
	editor.custom_minimum_size.y = 42.0
	editor.tooltip_text = definition.hint
	editor.focus_entered.connect(func() -> void: description_requested.emit(setting_key))
	editor.gui_input.connect(_on_description_input)
	field.add_child(editor)
	if _value_label != null:
		field.add_child(_value_label)


func _on_description_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		description_requested.emit(setting_key)


func _follow_popup(choice: OptionButton) -> void:
	_popup_anchor = choice.get_screen_position()
	_popup_pending = true
	set_process(true)


func _process(_delta: float) -> void:
	var choice := editor as OptionButton
	if choice == null or not choice.get_popup().visible:
		set_process(false)
		return
	if _popup_pending:
		_popup_origin = Vector2(choice.get_popup().position)
		_popup_pending = false
	choice.get_popup().position = Vector2i(_popup_origin + choice.get_screen_position() - _popup_anchor)
