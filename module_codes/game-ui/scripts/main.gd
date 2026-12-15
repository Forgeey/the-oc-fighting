class_name GuiDemoShell
extends Control

const HINT_TOP: float = -64.0
const HINT_BOTTOM: float = -24.0

var settings_store := GuiSettingsStore.new()
var _preview_values: Dictionary = {}
var _display_values: Dictionary = {}
var _last_demo_id: String = "settings"
var _transitioning: bool = false

@onready var navigation_page: GuiNavigationPage = %NavigationPage
@onready var settings_page: GuiSettingsPage = %SettingsPage
@onready var battle_page: GuiBattlePage = %BattlePage
@onready var loading_page: GuiLoadingPage = %LoadingPage
@onready var map_page: GuiMapSelectPage = %MapSelectPage
@onready var _page_mask: GuiPageMask = %PageMask
@onready var _footer: MarginContainer = $Footer
@onready var _input_hint: GuiInputHint = %InputHint
@onready var _hint_transition: GuiPageTransition = %HintTransition
@onready var _audio: GuiInterfaceAudio = %InterfaceAudio
@onready var _transition_blocker: Control = %TransitionBlocker


func _ready() -> void:
	get_tree().node_added.connect(_attach_added_button)
	get_viewport().gui_focus_changed.connect(_on_hint_focus_changed)
	_attach_button_glows(self)
	_hint_transition.configure([_footer], [Vector2.DOWN])
	navigation_page.transition.phase_changed.connect(_sync_input_hint_phase.bind(navigation_page))
	settings_page.transition.phase_changed.connect(_sync_input_hint_phase.bind(settings_page))
	loading_page.reveal_progress_changed.connect(_sync_loading_hint_phase)
	map_page.transition.phase_changed.connect(_sync_input_hint_phase.bind(map_page))
	_ensure_audio_buses()
	var load_error := settings_store.load_settings()
	navigation_page.demo_requested.connect(_open_demo)
	navigation_page.quit_requested.connect(get_tree().quit)
	navigation_page.input_hint_changed.connect(_update_input_hint)
	settings_page.exit_requested.connect(_show_navigation)
	settings_page.preview_requested.connect(_preview_settings)
	settings_page.settings_applied.connect(_apply_runtime_settings)
	settings_page.sound_requested.connect(_audio.request_sound)
	settings_page.input_hint_changed.connect(_update_input_hint)
	battle_page.exit_requested.connect(_show_navigation)
	battle_page.state_changed.connect(_update_input_hint)
	loading_page.exit_requested.connect(_show_navigation)
	map_page.exit_requested.connect(_show_navigation)
	_input_hint.action_requested.connect(_on_hint_action_requested, CONNECT_DEFERRED)
	settings_page.configure(settings_store, load_error)
	_apply_runtime_settings(settings_store.values)
	navigation_page.settings_button.grab_focus()
	_audio.observe(self)
	_page_mask.set_page_enabled(_background_mask_enabled("navigation"), false)
	_play_startup_intro()


func _play_startup_intro() -> void:
	_begin_page_transition()
	_prepare_input_hint_enter()
	navigation_page.transition.prepare_enter()
	navigation_page.transition.play_enter()
	var completed: bool = await navigation_page.transition.finished
	if not _continue_transition(completed):
		return
	navigation_page.focus_demo("settings")
	_end_page_transition()


func _attach_added_button(node: Node) -> void:
	if node is Button and is_ancestor_of(node):
		GuiButtonGlow.attach(node)


func _attach_button_glows(node: Node) -> void:
	if node is Button:
		GuiButtonGlow.attach(node)
	for child: Node in node.get_children():
		_attach_button_glows(child)


func _open_demo(demo_id: String) -> void:
	if _transitioning or demo_id not in ["settings", "battle_gui", "loading", "map_select"]:
		return
	_last_demo_id = demo_id
	# 遮罩随页面切换淡入淡出，目标页面未启用时淡出。
	_page_mask.set_page_enabled(_background_mask_enabled(demo_id))
	var animated := demo_id in ["settings", "loading", "map_select"]
	if animated:
		_begin_page_transition()
	_audio.request_sound(GuiInterfaceAudio.ENTER)
	get_viewport().gui_release_focus()
	if animated:
		navigation_page.transition.play_exit()
		var completed: bool = await navigation_page.transition.finished
		if not _continue_transition(completed):
			return
	navigation_page.hide()
	settings_page.hide()
	battle_page.hide()
	loading_page.hide()
	map_page.hide()
	if demo_id == "settings":
		settings_page.begin(false)
		settings_page.transition.prepare_enter()
		settings_page.show()
		_prepare_input_hint_enter()
		settings_page.transition.play_enter()
		var completed: bool = await settings_page.transition.finished
		if not _continue_transition(completed):
			return
		settings_page.set_page_transitioning(false)
		settings_page.focus_category()
		_end_page_transition()
	elif demo_id == "loading":
		loading_page.begin()
		loading_page.show()
		_prepare_input_hint_enter()
		loading_page.play_enter()
		var finished: bool = await loading_page.transition_finished
		if not _continue_transition(finished):
			return
		_end_page_transition()
	elif demo_id == "map_select":
		map_page.begin(false)
		map_page.transition.prepare_enter()
		map_page.show()
		_prepare_input_hint_enter()
		map_page.transition.play_enter()
		var finished: bool = await map_page.transition.finished
		if not _continue_transition(finished):
			return
		map_page.set_page_transitioning(false)
		map_page.focus_selected()
		_end_page_transition()
	else:
		battle_page.show()
		battle_page.begin()
	_update_input_hint()


func _show_navigation() -> void:
	if _transitioning:
		return
	_page_mask.set_page_enabled(_background_mask_enabled("navigation"))
	var animate := settings_page.visible or loading_page.visible or map_page.visible
	if animate:
		_begin_page_transition()
	_preview_settings(settings_store.values)
	_audio.request_sound(GuiInterfaceAudio.BACK)
	get_viewport().gui_release_focus()
	if settings_page.visible:
		settings_page.transition.play_exit()
		var completed: bool = await settings_page.transition.finished
		if not _continue_transition(completed):
			return
	if loading_page.visible:
		loading_page.play_exit()
		var finished: bool = await loading_page.transition_finished
		if not _continue_transition(finished):
			return
	if map_page.visible:
		map_page.transition.play_exit()
		var finished: bool = await map_page.transition.finished
		if not _continue_transition(finished):
			return
	settings_page.hide()
	battle_page.hide()
	loading_page.hide()
	map_page.hide()
	if animate:
		navigation_page.focus_demo(_last_demo_id, false)
		navigation_page.transition.prepare_enter()
	navigation_page.show()
	if animate:
		_prepare_input_hint_enter()
		navigation_page.transition.play_enter()
		var completed: bool = await navigation_page.transition.finished
		if not _continue_transition(completed):
			return
	navigation_page.focus_demo(_last_demo_id)
	if animate:
		_end_page_transition()


func is_transitioning() -> bool:
	return _transitioning


func _background_mask_enabled(demo_id: String) -> bool:
	match demo_id:
		"settings":
			return settings_page.use_background_mask
		"battle_gui":
			return battle_page.use_background_mask
		"loading":
			return loading_page.use_background_mask
		"map_select":
			return map_page.use_background_mask
	return navigation_page.use_background_mask


func _begin_page_transition() -> void:
	_transitioning = true
	_audio.interaction_locked = true
	navigation_page.set_page_transitioning(true)
	settings_page.set_page_transitioning(true)
	loading_page.set_page_transitioning(true)
	map_page.set_page_transitioning(true)
	_transition_blocker.show()
	_hint_transition.prepare_exit()
	get_viewport().gui_release_focus()


func _end_page_transition() -> void:
	_hint_transition.reset()
	_transitioning = false
	navigation_page.set_page_transitioning(false)
	settings_page.set_page_transitioning(false)
	loading_page.set_page_transitioning(false)
	map_page.set_page_transitioning(false)
	_audio.interaction_locked = false
	_transition_blocker.hide()
	_update_input_hint()


func _prepare_input_hint_enter() -> void:
	_hint_transition.reset()
	_update_input_hint(true)
	_hint_transition.prepare_enter()


func _sync_input_hint_phase(phase: float, page: Control) -> void:
	if _transitioning and page.is_visible_in_tree():
		_hint_transition.phase = phase


func _sync_loading_hint_phase(progress: float, fading_out: bool) -> void:
	_sync_input_hint_phase(progress if fading_out else 1.0 - progress, loading_page)


func _continue_transition(completed: bool) -> bool:
	if not is_inside_tree() or is_queued_for_deletion():
		return false
	if not completed:
		settings_page.hide()
		loading_page.hide()
		map_page.hide()
		_page_mask.set_page_enabled(_background_mask_enabled("navigation"), false)
		navigation_page.transition.reset()
		map_page.transition.reset()
		navigation_page.show()
		navigation_page.focus_demo(_last_demo_id)
		_end_page_transition()
	return completed


func _input(_event: InputEvent) -> void:
	if _transitioning:
		get_viewport().set_input_as_handled()


func _preview_settings(values: Dictionary) -> void:
	_preview_values = values.duplicate(true)
	_set_volume("Master", values.master_volume, values.mute)
	_set_volume("Music", values.music_volume)
	_set_volume("Effects", values.sfx_volume)
	_audio.set_feedback_enabled(values.interface_sounds)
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


func _update_input_hint(refresh_during_transition: bool = false) -> void:
	if _transitioning and not refresh_during_transition:
		return
	# 加载UI 的返回提示留在底栏上方，不压住底栏。
	var lift := loading_page.hint_lift() if loading_page.visible else 0.0
	_footer.offset_top = HINT_TOP - lift
	_footer.offset_bottom = HINT_BOTTOM - lift
	if _preview_values.is_empty():
		return
	_input_hint.visible = _preview_values.show_hints
	if battle_page.visible:
		_input_hint.show_battle_hints()
		_input_hint.set_popup(null)
		for action: StringName in GuiBattlePage.DEMO_ACTIONS:
			_input_hint.set_action_enabled(action, action == &"battle_reset" or not battle_page.round_over)
		return
	if loading_page.visible:
		_input_hint.show_loading_hints()
		_input_hint.set_popup(null)
		return
	if map_page.visible:
		_input_hint.show_map_select_hints()
		_input_hint.set_popup(null)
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
	if _transitioning or not _input_hint.is_visible_in_tree():
		return
	if battle_page.visible:
		_audio.request_sound(GuiInterfaceAudio.CONFIRM)
		battle_page.perform_action(action)
		return
	if action in GuiBattlePage.DEMO_ACTIONS:
		return
	if loading_page.visible:
		if action == &"ui_cancel":
			_show_navigation()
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
