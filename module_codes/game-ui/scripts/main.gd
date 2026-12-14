class_name GuiDemoShell
extends Control

var settings_store := GuiSettingsStore.new()
var _preview_values: Dictionary = {}
var _display_values: Dictionary = {}
var _interface_tone: AudioStreamWAV
var _preview_tone: AudioStreamWAV
var _last_demo_id: String = "settings"

@onready var navigation_page: GuiNavigationPage = %NavigationPage
@onready var settings_page: GuiSettingsPage = %SettingsPage
@onready var battle_page: GuiBattlePage = %BattlePage
@onready var _input_hint: GuiInputHint = %InputHint
@onready var _audio: AudioStreamPlayer = %InterfaceAudio


func _ready() -> void:
	get_tree().node_added.connect(_attach_added_button)
	get_viewport().gui_focus_changed.connect(_on_hint_focus_changed)
	_attach_button_glows(self)
	_ensure_audio_buses()
	_interface_tone = _make_tone(0.065, 660.0)
	_preview_tone = _make_tone(0.28, 440.0)
	var load_error := settings_store.load_settings()
	navigation_page.demo_requested.connect(_open_demo)
	navigation_page.quit_requested.connect(get_tree().quit)
	navigation_page.input_hint_changed.connect(_update_input_hint)
	settings_page.exit_requested.connect(_show_navigation)
	settings_page.preview_requested.connect(_preview_settings)
	settings_page.settings_applied.connect(_apply_runtime_settings)
	settings_page.sound_requested.connect(_play_sound)
	settings_page.input_hint_changed.connect(_update_input_hint)
	battle_page.exit_requested.connect(_show_navigation)
	battle_page.state_changed.connect(_update_input_hint)
	_input_hint.action_requested.connect(_on_hint_action_requested, CONNECT_DEFERRED)
	settings_page.configure(settings_store, load_error)
	_apply_runtime_settings(settings_store.values)
	navigation_page.settings_button.grab_focus()


func _attach_added_button(node: Node) -> void:
	if node is Button and is_ancestor_of(node):
		GuiButtonGlow.attach(node)


func _attach_button_glows(node: Node) -> void:
	if node is Button:
		GuiButtonGlow.attach(node)
	for child: Node in node.get_children():
		_attach_button_glows(child)


func _open_demo(demo_id: String) -> void:
	if demo_id not in ["settings", "battle_gui"]:
		return
	_last_demo_id = demo_id
	_play_sound(false)
	get_viewport().gui_release_focus()
	navigation_page.hide()
	settings_page.hide()
	battle_page.hide()
	if demo_id == "settings":
		settings_page.show()
		settings_page.begin()
	else:
		battle_page.show()
		battle_page.begin()
	_update_input_hint()


func _show_navigation() -> void:
	get_viewport().gui_release_focus()
	settings_page.hide()
	battle_page.hide()
	navigation_page.show()
	_preview_settings(settings_store.values)
	navigation_page.focus_demo(_last_demo_id)


func _preview_settings(values: Dictionary) -> void:
	_preview_values = values.duplicate(true)
	_set_volume("Master", values.master_volume, values.mute)
	_set_volume("Music", values.music_volume)
	_set_volume("Effects", values.sfx_volume)
	_update_input_hint()


func _apply_runtime_settings(values: Dictionary) -> void:
	_preview_settings(values)
	Engine.max_fps = GuiSettingsStore.FPS_LIMITS[values.fps_limit]
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	var requested := {"window_mode": values.window_mode, "resolution": values.resolution}
	if requested == _display_values:
		return
	_display_values = requested
	match int(values.window_mode):
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			var screen := DisplayServer.window_get_current_screen()
			var usable := DisplayServer.screen_get_usable_rect(screen)
			var requested_size := GuiSettingsStore.RESOLUTIONS[values.resolution]
			var fitted_size := requested_size.min(usable.size)
			DisplayServer.window_set_size(fitted_size)
			DisplayServer.window_set_position(usable.position + (usable.size - fitted_size) / 2)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


func _update_input_hint() -> void:
	if _preview_values.is_empty():
		return
	_input_hint.visible = _preview_values.show_hints
	if battle_page.visible:
		_input_hint.show_battle_hints()
		_input_hint.set_popup(null)
		for action: StringName in GuiBattlePage.DEMO_ACTIONS:
			_input_hint.set_action_enabled(action, action == &"battle_reset" or not battle_page.round_over)
		return
	if settings_page.visible:
		_input_hint.show_settings_hints(settings_page.get_cancel_hint(), settings_page.sidebar_has_focus())
	else:
		_input_hint.show_navigation_hints(navigation_page.get_cancel_hint())
	var focus := get_viewport().gui_get_focus_owner()
	var popup := settings_page.get_open_dropdown() if settings_page.visible else null
	_input_hint.set_popup(popup)
	var focused_button := focus as BaseButton
	var can_confirm := popup != null or (focused_button != null and not focused_button.disabled)
	_input_hint.set_action_enabled(&"ui_accept", can_confirm)
	_input_hint.set_action_enabled(&"ui_focus_next", focus != null and popup == null)
	_input_hint.set_action_enabled(&"ui_right", settings_page.visible and settings_page.sidebar_has_focus())
	var modal_focus := false
	var ancestor: Node = focus
	while ancestor != null:
		if ancestor is GuiModal:
			modal_focus = true
			break
		ancestor = ancestor.get_parent()
	_input_hint.set_action_enabled(&"ui_up", popup != null or (focus != null and not modal_focus))
	_input_hint.set_action_enabled(&"ui_down", popup != null or (focus != null and not modal_focus))


func _on_hint_action_requested(action: StringName) -> void:
	if not _input_hint.is_visible_in_tree():
		return
	if battle_page.visible:
		battle_page.perform_action(action)
		return
	if action in GuiBattlePage.DEMO_ACTIONS:
		return
	var popup := settings_page.get_open_dropdown() if settings_page.visible else null
	if popup != null:
		popup.grab_focus()
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event, true)


func _on_hint_focus_changed(_control: Control) -> void:
	_update_input_hint()


func _ensure_audio_buses() -> void:
	for bus_name: String in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")


func _set_volume(bus_name: String, percentage: int, muted: bool = false) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(float(percentage) / 100.0, 0.00001)))
	AudioServer.set_bus_mute(index, muted or percentage == 0)


func _play_sound(preview: bool) -> void:
	if not preview and not _preview_values.get("interface_sounds", true):
		return
	_audio.stream = _preview_tone if preview else _interface_tone
	_audio.play()


func _make_tone(duration: float, frequency: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for index: int in range(count):
		var time := float(index) / SAMPLE_RATE
		var envelope := sin(PI * float(index) / count) * exp(-time * 12.0)
		var sample := sin(TAU * frequency * time) * envelope * 0.18
		data.encode_s16(index * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	return stream
