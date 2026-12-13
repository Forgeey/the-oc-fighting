class_name GuiSettingsPage
extends Control

const CATEGORY_ICONS: Dictionary = {
	"display": preload("res://assets/ui/godot/display.png"),
	"audio": preload("res://assets/ui/godot/audio.png"),
	"controls": preload("res://assets/ui/godot/controls.png"),
	"accessibility": preload("res://assets/ui/godot/accessibility.png"),
}
const SIDEBAR_COLLAPSED_WIDTH: float = 52.0
const SIDEBAR_EXPANDED_WIDTH: float = 196.0
const SIDEBAR_DURATION: float = 0.11
const SIDEBAR_LABEL_DURATION: float = 0.08
const DESCRIPTION_WIDTH: float = 264.0

signal exit_requested
signal preview_requested(values: Dictionary)
signal settings_applied(values: Dictionary)
signal sound_requested(preview: bool)
signal input_hint_changed

var draft: Dictionary = {}
var current_category: String = "display"
var _store: GuiSettingsStore
var _category_buttons: Dictionary = {}
var _setting_rows: Dictionary = {}
var _capturing_key: String = ""
var _exit_overlay: Control
var _capture_overlay: Control
var _capture_message: Label
var _capture_cancel: Button
var _continue_button: Button
var _sidebar_expanded: bool = false
var _sidebar_tween: Tween
var _selected_setting_key: String = ""

@onready var _categories: VBoxContainer = %Categories
@onready var _rows: VBoxContainer = %Rows
@onready var _scroll: ScrollContainer = %RowsScroll
@onready var _audio_test: Button = %AudioTestButton
@onready var _apply_button: Button = %ApplyButton
@onready var _error_message: Label = %ErrorMessage
@onready var _back_button: Button = %BackButton
@onready var _reset_button: Button = %ResetButton
@onready var _description_slot: Control = %DescriptionSlot
@onready var _description_panel: PanelContainer = %DescriptionPanel
@onready var _description_title: Label = %DescriptionTitle
@onready var _description_text: Label = %DescriptionText


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	visibility_changed.connect(_on_visibility_changed)
	_back_button.pressed.connect(request_exit)
	_reset_button.pressed.connect(reset_defaults)
	_apply_button.pressed.connect(apply_settings)
	_audio_test.pressed.connect(func() -> void: sound_requested.emit(true))
	_build_modals()


func configure(store: GuiSettingsStore, load_error: Error = OK) -> void:
	_store = store
	draft = store.values.duplicate(true)
	var group := ButtonGroup.new()
	for index: int in range(GuiSettingsStore.CATEGORIES.size()):
		var category: Dictionary = GuiSettingsStore.CATEGORIES[index]
		var button := Button.new()
		button.name = category.id.to_pascal_case() + "CategoryButton"
		button.icon = CATEGORY_ICONS[category.id]
		button.tooltip_text = category.label + "\n" + category.description
		button.custom_minimum_size = Vector2(52, 52)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_contents = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.theme_type_variation = &"CategoryButton"
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(select_category.bind(category.id))
		button.gui_input.connect(_on_category_input.bind(category.id))
		_categories.add_child(button)
		var label := Label.new()
		label.name = "CategoryLabel"
		label.text = category.label
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.modulate.a = 0.0
		button.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.offset_left = 52.0
		label.offset_right = -16.0
		_category_buttons[category.id] = button
	select_category(current_category, false)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		_update_actions("配置读取失败，已使用默认设置")


func begin() -> void:
	draft = _store.values.duplicate(true)
	select_category(current_category, false)
	_category_buttons[current_category].grab_focus()


func select_category(category_id: String, play_sound: bool = true) -> void:
	if not _category_buttons.has(category_id):
		return
	current_category = category_id
	for category: Dictionary in GuiSettingsStore.CATEGORIES:
		var active: bool = category.id == category_id
		var button := _category_buttons[category.id] as Button
		button.set_pressed_no_signal(active)
		var label := button.get_node("CategoryLabel") as Label
		label.add_theme_color_override("font_color", GuiTheme.TEXT if active else GuiTheme.MUTED)
	_audio_test.visible = category_id == "audio"
	_rebuild_rows()
	_scroll.scroll_vertical = 0
	_update_actions()
	if play_sound:
		sound_requested.emit(false)


func get_setting_editor(key: String) -> Control:
	if not _setting_rows.has(key):
		return null
	return _setting_rows[key].editor


func is_dirty() -> bool:
	return _store != null and draft != _store.values


func sidebar_has_focus() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus != null and _categories.is_ancestor_of(focus)


func get_cancel_hint() -> String:
	if _exit_overlay.visible or _capture_overlay.visible:
		return "Esc 取消"
	for row: GuiSettingRow in _setting_rows.values():
		var choice := row.editor as OptionButton
		if choice != null and choice.get_popup().visible:
			return "Esc 取消"
	return "Esc 返回导航" if sidebar_has_focus() else "Esc 回到侧栏"


func apply_settings() -> bool:
	if not is_dirty():
		return true
	var error := _store.commit(draft)
	if error != OK:
		_update_actions("保存失败，请检查配置文件的写入权限")
		return false
	draft = _store.values.duplicate(true)
	_update_actions()
	settings_applied.emit(_store.values.duplicate(true))
	sound_requested.emit(false)
	return true


func reset_defaults() -> void:
	draft = GuiSettingsStore.defaults()
	select_category(current_category, false)
	preview_requested.emit(draft.duplicate(true))
	_update_actions()
	sound_requested.emit(false)


func request_exit() -> void:
	if not is_dirty():
		exit_requested.emit()
		return
	_exit_overlay.show()
	_continue_button.grab_focus()


func _rebuild_rows() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_setting_rows.clear()
	for definition: Dictionary in GuiSettingsStore.definitions_for(current_category):
		var row := GuiSettingRow.new()
		row.configure(definition, draft[definition.key])
		row.value_changed.connect(_on_value_changed)
		row.key_capture_requested.connect(_start_key_capture)
		row.description_requested.connect(_show_setting_description)
		_rows.add_child(row)
		_setting_rows[definition.key] = row
		var choice := row.editor as OptionButton
		if choice != null:
			choice.get_popup().visibility_changed.connect(func() -> void: input_hint_changed.emit())
	if not _setting_rows.has(_selected_setting_key):
		_selected_setting_key = "" if _setting_rows.is_empty() else str(_setting_rows.keys()[0])
	_show_setting_description(_selected_setting_key)
	_update_resolution_state()
	_update_focus_links()


func _show_setting_description(key: String) -> void:
	if not _setting_rows.has(key) or _exit_overlay.visible or _capture_overlay.visible:
		return
	var row := _setting_rows[key] as GuiSettingRow
	_selected_setting_key = key
	_description_title.text = row.setting_label
	_description_text.text = row.setting_description


func _on_value_changed(key: String, value: Variant) -> void:
	draft[key] = value
	_update_resolution_state()
	_update_actions()
	preview_requested.emit(draft.duplicate(true))
	if not key.ends_with("volume"):
		sound_requested.emit(false)


func _update_resolution_state() -> void:
	var editor := get_setting_editor("resolution") as OptionButton
	if editor != null:
		editor.disabled = int(draft.window_mode) != 0


func _update_actions(error: String = "") -> void:
	_apply_button.disabled = not is_dirty()
	_error_message.text = error
	_error_message.visible = not error.is_empty()
	_update_focus_links()
	if _apply_button.disabled and _apply_button.has_focus():
		_reset_button.grab_focus()


func _on_focus_changed(control: Control) -> void:
	if not is_visible_in_tree():
		_set_sidebar_expanded(false, false)
		return
	_set_sidebar_expanded(control != null and _categories.is_ancestor_of(control))


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_set_sidebar_expanded(false, false)


func _set_sidebar_expanded(expanded: bool, animated: bool = true) -> void:
	if animated and expanded == _sidebar_expanded:
		return
	_sidebar_expanded = expanded
	if _sidebar_tween != null:
		_sidebar_tween.kill()
	var width := SIDEBAR_EXPANDED_WIDTH if expanded else SIDEBAR_COLLAPSED_WIDTH
	var opacity := 1.0 if expanded else 0.0
	var description_visible := not expanded and is_visible_in_tree()
	var description_width := DESCRIPTION_WIDTH if description_visible else 0.0
	var description_opacity := 1.0 if description_visible else 0.0
	if description_visible:
		_description_slot.show()
	if not animated:
		_categories.custom_minimum_size.x = width
		_description_slot.custom_minimum_size.x = description_width
		_description_slot.visible = description_visible
		_description_panel.modulate.a = description_opacity
		for button: Button in _category_buttons.values():
			(button.get_node("CategoryLabel") as Label).modulate.a = opacity
		return
	_sidebar_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sidebar_tween.tween_property(_categories, "custom_minimum_size:x", width, SIDEBAR_DURATION)
	_sidebar_tween.tween_property(_description_slot, "custom_minimum_size:x", description_width, SIDEBAR_DURATION)
	_sidebar_tween.tween_property(_description_panel, "modulate:a", description_opacity, SIDEBAR_LABEL_DURATION).set_trans(Tween.TRANS_SINE)
	for button: Button in _category_buttons.values():
		var label := button.get_node("CategoryLabel") as Label
		_sidebar_tween.tween_property(label, "modulate:a", opacity, SIDEBAR_LABEL_DURATION).set_trans(Tween.TRANS_SINE)
	if not description_visible:
		_sidebar_tween.chain().tween_callback(_description_slot.hide)


func _on_category_input(event: InputEvent, category_id: String) -> void:
	var button := _category_buttons[category_id] as Button
	if event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true):
		button.accept_event()
		var index := 0
		for position: int in range(GuiSettingsStore.CATEGORIES.size()):
			if GuiSettingsStore.CATEGORIES[position].id == category_id:
				index = position
				break
		var direction := -1 if event.is_action_pressed("ui_up", true) else 1
		var next_index := wrapi(index + direction, 0, GuiSettingsStore.CATEGORIES.size())
		var next_id: String = GuiSettingsStore.CATEGORIES[next_index].id
		select_category(next_id)
		_category_buttons[next_id].grab_focus()
	elif event.is_action_pressed("ui_right"):
		button.accept_event()
		var editors := _focusable_editors()
		if editors.is_empty():
			_reset_button.grab_focus()
		else:
			editors[0].grab_focus()
			_scroll.ensure_control_visible(editors[0])
	elif event.is_action_pressed("ui_left"):
		button.accept_event()
		_back_button.grab_focus()


func _focusable_editors() -> Array[Control]:
	var editors: Array[Control] = []
	for definition: Dictionary in GuiSettingsStore.definitions_for(current_category):
		var editor := get_setting_editor(definition.key)
		var button := editor as BaseButton
		if button != null and button.disabled:
			continue
		if editor != null:
			editors.append(editor)
	return editors


func _update_focus_links() -> void:
	if _category_buttons.is_empty():
		return
	var active := _category_buttons[current_category] as Button
	var editors := _focusable_editors()
	var chain: Array[Control] = [_back_button, active]
	chain.append_array(editors)
	if _audio_test.visible:
		chain.append(_audio_test)
	chain.append(_reset_button)
	if not _apply_button.disabled:
		chain.append(_apply_button)
	for index: int in range(chain.size()):
		var control := chain[index]
		control.focus_next = control.get_path_to(chain[(index + 1) % chain.size()])
		control.focus_previous = control.get_path_to(chain[(index + chain.size() - 1) % chain.size()])
	for index: int in range(GuiSettingsStore.CATEGORIES.size()):
		var button := _category_buttons[GuiSettingsStore.CATEGORIES[index].id] as Button
		var previous_id: String = GuiSettingsStore.CATEGORIES[wrapi(index - 1, 0, GuiSettingsStore.CATEGORIES.size())].id
		var next_id: String = GuiSettingsStore.CATEGORIES[(index + 1) % GuiSettingsStore.CATEGORIES.size()].id
		button.focus_neighbor_top = button.get_path_to(_category_buttons[previous_id])
		button.focus_neighbor_bottom = button.get_path_to(_category_buttons[next_id])
		button.focus_neighbor_left = button.get_path_to(_back_button)
		button.focus_neighbor_right = button.get_path_to(editors[0] if not editors.is_empty() else _reset_button)
	var after_fields: Control = _audio_test if _audio_test.visible else _reset_button
	for index: int in range(editors.size()):
		var editor := editors[index]
		editor.focus_neighbor_top = editor.get_path_to(editors[index - 1] if index > 0 else active)
		editor.focus_neighbor_bottom = editor.get_path_to(editors[index + 1] if index + 1 < editors.size() else after_fields)
		editor.focus_neighbor_left = editor.get_path_to(active)
	var last_field: Control = editors[-1] if not editors.is_empty() else active
	_back_button.focus_neighbor_bottom = _back_button.get_path_to(active)
	_back_button.focus_neighbor_right = _back_button.get_path_to(active)
	_reset_button.focus_neighbor_top = _reset_button.get_path_to(last_field)
	_reset_button.focus_neighbor_left = _reset_button.get_path_to(after_fields if after_fields != _reset_button else last_field)
	_reset_button.focus_neighbor_right = _reset_button.get_path_to(_apply_button if not _apply_button.disabled else _back_button)
	_apply_button.focus_neighbor_left = _apply_button.get_path_to(_reset_button)
	_apply_button.focus_neighbor_top = _apply_button.get_path_to(last_field)
	_apply_button.focus_neighbor_right = _apply_button.get_path_to(_back_button)
	_audio_test.focus_neighbor_left = _audio_test.get_path_to(last_field)
	_audio_test.focus_neighbor_right = _audio_test.get_path_to(_reset_button)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _capturing_key.is_empty():
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		_cancel_capture()
		return
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	_try_capture_key(code)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _exit_overlay.visible:
		_cancel_exit()
	elif not sidebar_has_focus():
		_category_buttons[current_category].grab_focus()
	else:
		request_exit()


func _start_key_capture(key: String) -> void:
	_capturing_key = key
	_capture_message.text = "按下新按键；Esc 取消。\nTab、Enter 保留用于界面导航。"
	for definition: Dictionary in GuiSettingsStore.definitions_for("controls"):
		if definition.key == key:
			_capture_overlay.get_node("Center/Panel/Margin/Content/Title").text = "设置「%s」按键" % definition.label
	_capture_overlay.show()
	_capture_cancel.grab_focus()


func _try_capture_key(code: int) -> void:
	if code <= 0 or code >= KEY_UNKNOWN or code in GuiSettingsStore.RESERVED_KEYS or OS.get_keycode_string(code).is_empty():
		_capture_message.text = "此按键不可绑定，请选择其他按键。\nEsc 取消。"
		return
	for definition: Dictionary in GuiSettingsStore.definitions_for("controls"):
		if definition.key != _capturing_key and int(draft[definition.key]) == code:
			_capture_message.text = "%s 已用于「%s」，请选择其他按键。\nEsc 取消。" % [OS.get_keycode_string(code), definition.label]
			return
	var key := _capturing_key
	draft[key] = code
	_capturing_key = ""
	_capture_overlay.hide()
	_rebuild_rows()
	get_setting_editor(key).grab_focus()
	_update_actions()
	preview_requested.emit(draft.duplicate(true))
	sound_requested.emit(false)


func _cancel_capture() -> void:
	var key := _capturing_key
	_capturing_key = ""
	_capture_overlay.hide()
	if get_setting_editor(key) != null:
		get_setting_editor(key).grab_focus()


func _cancel_exit() -> void:
	_exit_overlay.hide()
	_back_button.grab_focus()


func _discard_and_exit() -> void:
	draft = _store.values.duplicate(true)
	_exit_overlay.hide()
	preview_requested.emit(draft.duplicate(true))
	exit_requested.emit()


func _apply_and_exit() -> void:
	if apply_settings():
		_exit_overlay.hide()
		exit_requested.emit()
	else:
		_exit_overlay.hide()
		_back_button.grab_focus()


func _build_modals() -> void:
	_exit_overlay = _make_modal("ExitOverlay", "尚有未应用的更改", "可以应用并返回，或放弃本次更改。")
	var exit_actions := _exit_overlay.get_node("Center/Panel/Margin/Content/Actions") as HBoxContainer
	var discard := _modal_button("放弃更改", "DiscardButton", _discard_and_exit)
	_continue_button = _modal_button("继续编辑", "ContinueButton", _cancel_exit)
	var apply := _modal_button("应用并返回", "SaveAndExitButton", _apply_and_exit)
	apply.theme_type_variation = &"PrimaryButton"
	for button: Button in [discard, _continue_button, apply]:
		exit_actions.add_child(button)
	_set_modal_focus_loop([discard, _continue_button, apply])
	_capture_overlay = _make_modal("CaptureOverlay", "设置按键", "按下新按键；Esc 取消。")
	_capture_message = _capture_overlay.get_node("Center/Panel/Margin/Content/Description")
	var capture_actions := _capture_overlay.get_node("Center/Panel/Margin/Content/Actions") as HBoxContainer
	_capture_cancel = _modal_button("取消", "CancelCaptureButton", _cancel_capture)
	capture_actions.add_child(_capture_cancel)
	_set_modal_focus_loop([_capture_cancel])


func _make_modal(node_name: String, title_text: String, description_text: String) -> Control:
	var overlay := Control.new()
	overlay.name = node_name
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.64)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(540, 0)
	panel.theme_type_variation = &"ModalPanel"
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.name = "Margin"
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 22)
	margin.add_child(content)
	var title := Label.new()
	title.name = "Title"
	title.text = title_text
	title.add_theme_font_size_override("font_size", 24)
	content.add_child(title)
	var description := Label.new()
	description.name = "Description"
	description.text = description_text
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", GuiTheme.MUTED)
	content.add_child(description)
	var actions := HBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	overlay.hide()
	return overlay


func _modal_button(text: String, node_name: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size.y = 44.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	return button


func _set_modal_focus_loop(buttons: Array[Button]) -> void:
	for index: int in range(buttons.size()):
		var button := buttons[index]
		var next := button.get_path_to(buttons[(index + 1) % buttons.size()])
		var previous := button.get_path_to(buttons[(index + buttons.size() - 1) % buttons.size()])
		button.focus_next = next
		button.focus_previous = previous
		button.focus_neighbor_left = previous
		button.focus_neighbor_right = next
		button.focus_neighbor_top = button.get_path_to(button)
		button.focus_neighbor_bottom = button.get_path_to(button)
