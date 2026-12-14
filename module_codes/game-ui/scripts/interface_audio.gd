class_name GuiInterfaceAudio
extends AudioStreamPlayer

const SELECT: StringName = &"select"
const CONFIRM: StringName = &"confirm"
const ENTER: StringName = &"enter"
const BACK: StringName = &"back"
const PREVIEW: StringName = &"preview"
const SELECT_COOLDOWN_MS: int = 45
const STREAMS: Dictionary = {
	SELECT: preload("res://assets/audio/ui_select.wav"),
	CONFIRM: preload("res://assets/audio/ui_confirm.wav"),
	ENTER: preload("res://assets/audio/ui_enter.wav"),
	BACK: preload("res://assets/audio/ui_back.wav"),
	PREVIEW: preload("res://assets/audio/ui_preview.wav"),
}
const PRIORITIES: Dictionary = {SELECT: 1, CONFIRM: 2, ENTER: 3, BACK: 3, PREVIEW: 4}

signal sound_played(kind: StringName)

var feedback_enabled: bool = true
var interaction_locked: bool = false
var _host: Control
var _pending_sound: StringName = &""
var _flush_scheduled: bool = false
var _last_selection_ms: int = -SELECT_COOLDOWN_MS


func observe(host: Control) -> void:
	_host = host
	bus = &"Effects"
	get_tree().node_added.connect(_on_node_added)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	_watch_tree(host)


func set_feedback_enabled(enabled: bool) -> void:
	feedback_enabled = enabled
	if not enabled or _buses_muted():
		_pending_sound = &""
		stop()


func request_sound(kind: StringName) -> void:
	if not STREAMS.has(kind) or not _can_play(kind):
		return
	if _pending_sound == &"" or PRIORITIES[kind] >= PRIORITIES[_pending_sound]:
		_pending_sound = kind
	if not _flush_scheduled:
		_flush_scheduled = true
		_flush_sound.call_deferred()


func _flush_sound() -> void:
	_flush_scheduled = false
	var kind := _pending_sound
	_pending_sound = &""
	if kind == &"" or not _can_play(kind):
		return
	var now := Time.get_ticks_msec()
	if kind == SELECT:
		if now - _last_selection_ms < SELECT_COOLDOWN_MS:
			return
		_last_selection_ms = now
	stream = STREAMS[kind]
	play()
	sound_played.emit(kind)


func _can_play(kind: StringName) -> bool:
	return is_inside_tree() and (feedback_enabled or kind == PREVIEW) and not _buses_muted() and (
		not interaction_locked or kind not in [SELECT, CONFIRM]
	)


func _buses_muted() -> bool:
	var effects := AudioServer.get_bus_index("Effects")
	return AudioServer.is_bus_mute(0) or (effects >= 0 and AudioServer.is_bus_mute(effects))


func _watch_tree(node: Node) -> void:
	_watch_node(node)
	for child: Node in node.get_children():
		_watch_tree(child)


func _on_node_added(node: Node) -> void:
	if is_instance_valid(_host) and _host.is_ancestor_of(node):
		_watch_node(node)


func _watch_node(node: Node) -> void:
	if node is PopupMenu:
		_watch_popup(node)
		return
	var control := node as Control
	if control == null or control.has_meta("ui_audio_observed"):
		return
	if not control is BaseButton and not control is Slider:
		return
	control.set_meta("ui_audio_observed", true)
	control.mouse_entered.connect(_on_selected.bind(control))
	if control is BaseButton and control.theme_type_variation != &"InputHintButton":
		control.button_down.connect(_on_button_down.bind(control))
		control.pressed.connect(_on_button_pressed.bind(control))
	if control is OptionButton:
		_watch_popup(control.get_popup())
	if control is Slider:
		control.value_changed.connect(_on_slider_changed.bind(control))
		control.drag_ended.connect(_on_slider_finished.bind(control))


func _watch_popup(popup: PopupMenu) -> void:
	if popup.has_meta("ui_audio_observed"):
		return
	popup.set_meta("ui_audio_observed", true)
	popup.id_focused.connect(_on_popup_selected.bind(popup))
	popup.id_pressed.connect(_on_popup_confirmed.bind(popup))


func _on_focus_changed(control: Control) -> void:
	if control != null and is_instance_valid(_host) and _host.is_ancestor_of(control):
		_on_selected(control)


func _on_selected(control: Control) -> void:
	if _is_interactive(control):
		request_sound(SELECT)


func _is_interactive(control: Control) -> bool:
	return control.is_visible_in_tree() and (not control is BaseButton or not control.disabled)


func _on_button_down(button: BaseButton) -> void:
	button.set_meta("ui_audio_press_armed", _is_interactive(button))


func _on_button_pressed(button: BaseButton) -> void:
	var armed: bool = button.get_meta("ui_audio_press_armed", false)
	button.set_meta("ui_audio_press_armed", false)
	if armed or _is_interactive(button):
		request_sound(CONFIRM)


func _on_slider_changed(_value: float, slider: Slider) -> void:
	_on_selected(slider)


func _on_slider_finished(changed: bool, slider: Slider) -> void:
	if changed and _is_interactive(slider):
		request_sound(CONFIRM)


func _on_popup_selected(id: int, popup: PopupMenu) -> void:
	var index := popup.get_item_index(id)
	if popup.visible and index >= 0 and not popup.is_item_disabled(index) and not popup.is_item_separator(index):
		request_sound(SELECT)


func _on_popup_confirmed(id: int, popup: PopupMenu) -> void:
	var index := popup.get_item_index(id)
	if index >= 0 and not popup.is_item_disabled(index):
		request_sound(CONFIRM)


func _input(event: InputEvent) -> void:
	if interaction_locked or not is_instance_valid(_host) or not _host.is_visible_in_tree():
		return
	if event is InputEventKey and (event.echo or event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
		return
	if event.is_action_pressed("ui_cancel"):
		request_sound(BACK)


func _exit_tree() -> void:
	_pending_sound = &""
	_flush_scheduled = false
	stop()
	stream = null
	_host = null
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	if get_viewport().gui_focus_changed.is_connected(_on_focus_changed):
		get_viewport().gui_focus_changed.disconnect(_on_focus_changed)
