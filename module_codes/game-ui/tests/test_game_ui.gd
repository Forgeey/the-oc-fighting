extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const MODAL_SCENE := preload("res://scenes/components/modal.tscn")

var _failures: int = 0
var _checks: int = 0
var _temporary_directory: String
var _config_path: String
var _capture_prefix: String = ""
var _main: GuiDemoShell


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			_capture_prefix = argument.trim_prefix("--capture=")
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_temporary_directory = "/tmp/tof-game-ui-test-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(_temporary_directory)
	_config_path = _temporary_directory.path_join("settings.cfg")
	_test_validation()
	_main = MAIN_SCENE.instantiate()
	_main.settings_store.save_path = _config_path
	root.add_child(_main)
	await _settle()
	await _wait_for_modals()
	_check(_main.navigation_page.visible and not _main.settings_page.visible and not _main.battle_page.visible and not _main.loading_page.visible and not _main.map_page.visible, "startup opens navigation")
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/main.tscn", "main scene is configured")
	_test_theme()
	_test_page_masks()
	_test_input_hints(false)
	await _test_page_transitions()
	await _test_interface_audio()
	await _test_navigation()
	await _test_modal_component()
	await _test_selection_glow()
	await _test_clickable_hints()
	await _test_battle_gui()
	await _test_loading_ui()
	await _test_map_select()
	await _capture("navigation")
	_check(root.gui_get_focus_owner() == _main.navigation_page.settings_button, "navigation starts with keyboard focus")
	await _key(KEY_ENTER)
	_check(_main.settings_page.visible, "Enter opens settings from navigation")
	await _key(KEY_ESCAPE)
	_check(_main.navigation_page.visible, "Escape returns to navigation using the keyboard")
	await _click(_main.navigation_page.settings_button)
	var page := _main.settings_page
	_check(page.visible and not _main.navigation_page.visible, "mouse enters settings demo")
	_check(page.current_category == "display", "display category is selected initially")
	_check(page.get_node("%Categories").global_position.x < page.get_node("%RowsScroll").global_position.x, "categories are left of configuration list")
	_check(page.get_node("%Categories").get_child_count() == 4, "four categories are available")
	_check(page.get_node("%Rows").get_child_count() == 4, "display configuration rows are present")
	_check(page.get_node("%ApplyButton").disabled, "unchanged settings cannot be applied")
	await _test_sidebar(true)
	_test_header_and_actions()
	_test_layout()
	_test_input_hints(true)
	await _key(KEY_DOWN)
	_check(page.current_category == "audio", "Down selects the next category")
	await _test_sidebar(true)
	var expanded_list_x: float = page.get_node("%OptionsPanel").global_position.x
	await _key(KEY_RIGHT, false, false)
	_check(root.gui_get_focus_owner() == page.get_setting_editor("master_volume"), "Right enters the configuration list")
	var start_width: float = page.get_node("%Categories").custom_minimum_size.x
	await create_timer(0.04).timeout
	var middle_width: float = page.get_node("%Categories").custom_minimum_size.x
	await create_timer(0.04).timeout
	var end_width: float = page.get_node("%Categories").custom_minimum_size.x
	_check(start_width > middle_width and middle_width >= end_width and start_width - middle_width > middle_width - end_width, "sidebar movement uses nonlinear easing")
	await _test_sidebar(false)
	_check(is_equal_approx(expanded_list_x - page.get_node("%OptionsPanel").global_position.x, 144.0), "configuration list occupies the space freed by the sidebar")
	_test_description("master_volume")
	_test_layout()
	_check(_main.get_node("%InputHint/Items/BackHint/Text").text == "Esc 回到侧栏", "footer explains Escape from settings")
	var audio_category := page.get_node("%Categories/AudioCategoryButton") as Button
	_check(audio_category.button_pressed and not (audio_category.get_node("SelectionGlow") as GuiButtonGlow)._active, "active category has no selection animation after focus enters settings")
	await _capture("sidebar-collapsed")
	await _key(KEY_RIGHT)
	_check(page.draft.master_volume == 81, "Right adjusts a focused slider")
	await _key(KEY_LEFT)
	_check(page.draft.master_volume == 80 and not page.is_dirty(), "Left restores the slider value")
	await _key(KEY_ESCAPE)
	_check(page.visible and root.gui_get_focus_owner() == audio_category and page.current_category == "audio", "Escape returns to the current category before leaving the page")
	await _test_sidebar(true)
	_check(_main.get_node("%InputHint/Items/BackHint/Text").text == "Esc 返回导航", "footer explains Escape from the sidebar")
	await _key(KEY_RIGHT)
	await _test_sidebar(false)
	await _key(KEY_TAB)
	_check(root.gui_get_focus_owner() == page.get_setting_editor("music_volume"), "Tab moves to the next setting")
	_test_description("music_volume")
	await _key(KEY_TAB, true)
	await _key(KEY_TAB, true)
	_check(root.gui_get_focus_owner() == page.get_node("%Categories/AudioCategoryButton"), "Shift Tab returns to the sidebar")
	await _key(KEY_UP)
	_check(page.current_category == "display", "Up selects the previous category")
	await _test_sidebar(true)
	await _capture("settings")
	await _test_switch()
	var mode := page.get_setting_editor("window_mode") as OptionButton
	await _click(mode)
	_check(mode.get_popup().visible, "mouse opens the dropdown")
	await _test_sidebar(false)
	_check(mode.get_popup().visible, "dropdown stays open while the list moves")
	_check(_main.get_node("%InputHint/Items/BackHint/Text").text == "Esc 取消", "footer explains cancellation for an open dropdown")
	if DisplayServer.get_name() != "headless":
		_check(absf(mode.get_popup().position.x - mode.get_screen_position().x) <= 2.0, "dropdown follows its moving control")
	var popup_style := mode.get_popup().get_theme_stylebox("panel") as StyleBoxFlat
	_check(popup_style != null and popup_style.get_border_width(SIDE_LEFT) == 0 and popup_style.get_border_width(SIDE_TOP) == 0 and popup_style.get_border_width(SIDE_RIGHT) == 0 and popup_style.get_border_width(SIDE_BOTTOM) == 0, "dropdown inherits the borderless theme")
	await _capture("dropdown")
	await _key(KEY_ESCAPE)
	_check(not mode.get_popup().visible and page.visible and not page.sidebar_has_focus(), "Escape closes the dropdown before returning to the sidebar")
	_check(_main.get_node("%InputHint/Items/BackHint/Text").text == "Esc 回到侧栏", "closing the dropdown restores the sidebar return hint")
	await _key(KEY_ESCAPE)
	_check(page.sidebar_has_focus(), "Escape returns to the sidebar after closing a dropdown")
	await _test_sidebar(true)
	mode.select(1)
	mode.item_selected.emit(1)
	_check((page.get_setting_editor("resolution") as OptionButton).disabled, "fullscreen disables window resolution")
	mode.grab_focus()
	await _key(KEY_TAB)
	_check(root.gui_get_focus_owner() == page.get_setting_editor("vsync"), "keyboard skips the disabled resolution control")
	_test_description("vsync")
	await _hover(page.get_node("%Rows/ResolutionRow"))
	_test_description("resolution")
	mode.select(0)
	mode.item_selected.emit(0)
	_check(not page.is_dirty(), "returning a choice to its saved value clears dirty state")
	await _category("audio")
	var mute := page.get_setting_editor("mute") as GuiSettingSwitch
	_check(mute != null and not mute.button_pressed and mute.text == "关闭", "audio mute is an initially disabled switch")
	await _click(mute)
	_check(page.draft.mute and mute.button_pressed and mute.text == "开启" and AudioServer.is_bus_mute(0), "mouse enables the mute switch and previews audio")
	_test_description("mute")
	await _click(mute)
	_check(not page.draft.mute and not AudioServer.is_bus_mute(0) and not page.is_dirty(), "turning mute off restores audio and the saved value")
	var master := page.get_setting_editor("master_volume") as HSlider
	master.value = 37
	_check(page.is_dirty() and _main.settings_store.values.master_volume == 80, "slider changes are staged")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.37)), "audio volume previews immediately")
	master.grab_focus()
	await _key(KEY_ESCAPE)
	_check(page.visible and not page.get_node("ExitOverlay").visible and root.gui_get_focus_owner() == audio_category and page.draft.master_volume == 37, "Escape restores sidebar focus without discarding staged values")
	await _category("display")
	await _category("audio")
	_check((page.get_setting_editor("master_volume") as HSlider).value == 37, "category changes retain staged values")
	page.get_setting_editor("master_volume").grab_focus()
	await _test_sidebar(false)
	_test_description("master_volume")
	await _capture("audio")
	await _click(page.get_node("%ApplyButton"))
	_check(not page.is_dirty() and _main.settings_store.values.master_volume == 37, "apply commits the staged values")
	var reloaded := GuiSettingsStore.new()
	reloaded.save_path = _config_path
	_check(reloaded.load_settings() == OK and reloaded.values.master_volume == 37, "settings survive a new store instance")
	(page.get_setting_editor("master_volume") as HSlider).value = 44
	_main.settings_store.save_path = _temporary_directory.path_join("missing/settings.cfg")
	await _click(page.get_node("%ApplyButton"))
	_check(page.is_dirty() and _main.settings_store.values.master_volume == 37, "failed save preserves saved and staged data")
	_check(page.get_node("%ErrorMessage").visible and "保存失败" in page.get_node("%ErrorMessage").text, "failed save is visible to the user")
	await _request_settings_exit()
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/SaveAndExitButton"))
	_check(page.visible and page.is_dirty() and not page.get_node("ExitOverlay").visible and page.get_node("%ErrorMessage").visible, "failed apply and return finishes the dialog animation and retains the draft with feedback")
	_main.settings_store.save_path = _config_path
	(page.get_setting_editor("master_volume") as HSlider).value = 37
	page.get_setting_editor("master_volume").grab_focus()
	await _key(KEY_RIGHT)
	for index: int in range(6):
		await _key(KEY_TAB)
	_check(root.gui_get_focus_owner() == page.get_node("%ApplyButton"), "keyboard reaches the adjacent apply button")
	await _key(KEY_ENTER)
	_check(_main.settings_store.values.master_volume == 38 and not page.is_dirty(), "Enter applies settings without a mouse")
	await _category("controls")
	await _test_sidebar(true)
	await _click(page.get_setting_editor("light_attack"))
	_check(page.get_node("CaptureOverlay").visible, "mouse starts key rebinding")
	_check(_main.get_node("%InputHint/Items/BackHint/Text").text == "Esc 取消", "footer gives cancellation priority during rebinding")
	await _key(KEY_K)
	_check(page.get_node("CaptureOverlay").visible and page.draft.light_attack == KEY_J, "conflicting key is rejected")
	await _key(KEY_TAB)
	_check(page.get_node("CaptureOverlay").visible and page.draft.light_attack == KEY_J, "UI navigation key is reserved")
	await _key(KEY_T)
	_check(not page.get_node("CaptureOverlay").visible and page.draft.light_attack == KEY_T, "unique key is accepted")
	_check(_main.settings_store.values.light_attack == KEY_J, "rebinding does not change saved values before apply")
	await _click(page.get_setting_editor("heavy_attack"))
	await _key(KEY_ESCAPE)
	_check(not page.get_node("CaptureOverlay").visible and page.draft.heavy_attack == KEY_K, "Escape cancels rebinding")
	await _capture("controls")
	await _click(page.get_node("%ApplyButton"))
	_check(_main.settings_store.values.light_attack == KEY_T, "binding is saved on apply")
	await _category("accessibility")
	await _test_sidebar(true)
	_check(page.get_setting_editor("show_hints") is GuiSettingSwitch and page.get_setting_editor("interface_sounds") is GuiSettingSwitch, "all accessibility toggles use switches")
	await _click(page.get_setting_editor("show_hints"))
	await _click(page.get_setting_editor("interface_sounds"))
	_check(not _main.get_node("%InputHint").visible, "hints setting previews immediately")
	_check(not _main._preview_values.interface_sounds, "interface sound preference previews immediately")
	_test_description("interface_sounds")
	await _test_sidebar(false)
	await _capture("accessibility")
	await _request_settings_exit()
	_check(page.get_node("ExitOverlay").visible and page.visible, "pending changes open a return dialog")
	_test_description("interface_sounds")
	await _key(KEY_ESCAPE)
	_check(not page.get_node("ExitOverlay").visible and page.visible and page.is_dirty(), "Escape cancels the exit dialog before changing page focus")
	_check(page.sidebar_has_focus() and page.current_category == "accessibility" and page.is_dirty(), "cancelling the return dialog restores the current sidebar focus")
	await _request_settings_exit()
	await _key(KEY_TAB)
	_check(page.get_node("ExitOverlay").is_ancestor_of(root.gui_get_focus_owner()), "modal retains keyboard focus")
	await _capture("pending-changes")
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/ContinueButton"))
	_check(not page.get_node("ExitOverlay").visible and page.is_dirty(), "continue editing retains the draft")
	await _request_settings_exit()
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/DiscardButton"))
	_check(_main.navigation_page.visible and not page.visible, "discard returns to navigation")
	_check(_main.get_node("%InputHint").visible and _main._preview_values.interface_sounds, "discard restores live previews")
	_check(_main.settings_store.values.light_attack == KEY_T, "discard preserves earlier applied bindings")
	await _click(_main.navigation_page.settings_button)
	await _category("audio")
	await _click(page.get_node("%ResetButton"))
	_check(page.draft == GuiSettingsStore.defaults() and page.is_dirty(), "reset stages defaults for every category")
	_check(_main.settings_store.values.master_volume == 38, "reset does not save automatically")
	await _request_settings_exit()
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/SaveAndExitButton"))
	_check(_main.navigation_page.visible and _main.settings_store.values == GuiSettingsStore.defaults(), "apply and return saves defaults")
	_check(reloaded.load_settings() == OK and reloaded.values == GuiSettingsStore.defaults(), "default values persist")
	await _click(_main.navigation_page.settings_button)
	await _category("display")
	await _test_sidebar(true)
	root.size = Vector2i(960, 540)
	await _settle()
	_test_navigation_layout()
	_test_layout()
	_test_input_hints(true)
	await _capture("settings-960")
	var narrow_mode := page.get_setting_editor("window_mode") as OptionButton
	await _click(narrow_mode)
	await _test_sidebar(false)
	_check(narrow_mode.get_popup().visible, "narrow window retains an open dropdown during sidebar collapse")
	if DisplayServer.get_name() != "headless":
		_check(absf(narrow_mode.get_popup().position.x - narrow_mode.get_screen_position().x) <= 2.0, "narrow dropdown follows its moving control")
	await _capture("dropdown-960")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check(page.sidebar_has_focus() and page.visible, "narrow dropdown closes before Escape returns to the sidebar")
	await _test_sidebar(true)
	await _key(KEY_RIGHT)
	await _test_sidebar(false)
	_test_layout()
	_test_description("window_mode")
	await _capture("sidebar-collapsed-960")
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	_check(root.gui_get_focus_owner() == page.get_setting_editor("vsync"), "narrow window retains the switch keyboard path")
	_test_description("vsync")
	await _capture("switch-960")
	await _key(KEY_ESCAPE)
	_check(page.visible and page.sidebar_has_focus() and page.current_category == "display", "first Escape returns to the sidebar in a narrow window")
	await _test_sidebar(true)
	var narrow_hint := _main.get_node("%InputHint") as GuiInputHint
	await _click(narrow_hint.get_node("Items/EnterListHint/Icons/RightButton"))
	_check(root.gui_get_focus_owner() == page.get_setting_editor("window_mode"), "narrow window can enter configuration through the hint icon")
	await _click(narrow_hint.get_node("Items/TabHint/Text"))
	_check(root.gui_get_focus_owner() == page.get_setting_editor("resolution"), "narrow window can advance focus through hint text")
	await _click(narrow_hint.get_node("Items/TabHint/Icons/KeyboardButton"), true)
	_check(root.gui_get_focus_owner() == page.get_setting_editor("window_mode"), "narrow window supports Shift clicking a hint icon")
	await _click(narrow_hint.get_node("Items/BackHint/Icons/BackButton"))
	await _test_sidebar(true)
	await _capture("clickable-hints-960")
	await _key(KEY_ESCAPE)
	_check(_main.navigation_page.visible, "Escape returns when there are no pending changes")
	_check(not (page.get_node("%Categories/DisplayCategoryButton/SelectionGlow") as GuiButtonGlow)._active and not (page.get_setting_editor("vsync").get_node("SelectionGlow") as GuiButtonGlow)._active, "hidden settings stop selection glows for active controls")
	_main.queue_free()
	await _settle()
	# Let the audio mixing thread release stopped WAV playback before quitting.
	await create_timer(0.10).timeout
	DirAccess.remove_absolute(_config_path)
	DirAccess.remove_absolute(_temporary_directory)
	print("GAME UI CHECKS: %d passed, %d failed" % [_checks - _failures, _failures])
	quit(0 if _failures == 0 else 1)


func _test_validation() -> void:
	var invalid := {"master_volume": 180, "music_volume": -5, "sfx_volume": "bad", "window_mode": 50, "mute": "yes", "move_left": KEY_D, "move_right": KEY_D}
	var values := GuiSettingsStore.sanitize(invalid)
	_check(values.master_volume == 100 and values.music_volume == 0, "out of range sliders are clamped")
	_check(values.sfx_volume == 85 and values.window_mode == 0 and values.mute == false, "invalid types and choices use defaults")
	var keys: Array[int] = []
	for definition: Dictionary in GuiSettingsStore.definitions_for("controls"):
		keys.append(values[definition.key])
	_check(keys.size() == 7 and keys.count(KEY_D) == 1, "invalid saved bindings recover without conflicts")
	var swapped := GuiSettingsStore.sanitize({"move_left": KEY_D, "move_right": KEY_A})
	_check(swapped.move_left == KEY_D and swapped.move_right == KEY_A, "valid swapped bindings are preserved")
	var config := ConfigFile.new()
	config.set_value("display", "window_mode", "invalid")
	config.set_value("audio", "master_volume", -2)
	var path := _temporary_directory.path_join("invalid-values.cfg")
	_check(config.save(path) == OK, "validation fixture can be written")
	var store := GuiSettingsStore.new()
	store.save_path = path
	_check(store.load_settings() == OK and store.values.window_mode == 0 and store.values.master_volume == 0, "stored invalid values are sanitized on load")
	DirAccess.remove_absolute(path)


func _test_page_transitions() -> void:
	var navigation := _main.navigation_page
	var page := _main.settings_page
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var footer := _main.get_node("Footer") as MarginContainer
	var hint_origin := footer.position
	var logo := navigation.get_node("%MenuTitle") as TextureRect
	_check(logo != null and logo.texture.resource_path == "res://assets/ui/title_2x.png" and logo.texture.get_size() == Vector2(494, 289) and logo.size.is_equal_approx(Vector2(494, 289)) and logo.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "navigation uses the supplied pixel logo at its original size")
	var logo_origin := logo.position
	var menu := navigation._menu
	var menu_origin := menu.position
	var menu_anchor := Vector2(menu.anchor_left, menu.anchor_top)
	var menu_anchor_offset := menu.position - navigation.size * menu_anchor
	var button_positions: Array[Vector2] = []
	for button: Button in navigation._buttons:
		button_positions.append(button.position)
	await _key(KEY_ENTER, false, false)
	_check(_main.is_transitioning() and navigation.visible and not page.visible and _main.get_node("%TransitionBlocker").visible and root.gui_get_focus_owner() == null, "opening settings starts the navigation exit and blocks input before swapping pages")
	navigation.transition._player.pause()
	navigation.transition._player.seek(0.06, true)
	_check(logo.position.x < logo_origin.x and menu.position.x > menu_origin.x, "logo exits left while the complete menu moves right")
	_check(hint.visible and footer.position.y > hint_origin.y and is_equal_approx(footer.position.x, hint_origin.x) and is_equal_approx(footer.modulate.a, 0.75), "outgoing input hints slide down and fade with the page instead of disappearing")
	await _capture("navigation-exit-start", false)
	navigation.transition._player.seek(0.12, true)
	var nav_middle: Array[Vector2] = [logo.position, menu.position]
	var hint_middle := footer.position
	_check(hint.get_node("Items").get_child_count() == 4 and is_equal_approx(footer.modulate.a, 0.5), "exit preserves the outgoing page's hint groups and animation progress")
	for index: int in range(navigation._buttons.size()):
		var button := navigation._buttons[index]
		_check(button.position == button_positions[index], "menu transition preserves every button's position within the complete list")
	_check(logo.modulate.a > 0 and logo.modulate.a < 1, "logo slides and fades during exit")
	await _capture("navigation-exit-middle", false)
	await _key(KEY_DOWN, false, false)
	await _key(KEY_ESCAPE, false, false)
	_main._open_demo("battle_gui")
	_check(_main._last_demo_id == "settings" and navigation._selected_index == 0 and not _main.battle_page.visible, "navigation input and repeated routes cannot interrupt a page transition")
	root.size = Vector2i(960, 540)
	await _settle()
	_check(_main.is_transitioning() and logo.position.x < logo_origin.x and menu.position.x > (navigation.size * menu_anchor + menu_anchor_offset).x, "resizing preserves the active transition directions")
	_check(footer.position.y > root.size.y + GuiDemoShell.HINT_TOP and is_equal_approx(footer.position.x, hint_origin.x) and is_equal_approx(footer.modulate.a, 0.5), "resizing keeps the hints sliding below their anchored position without changing opacity")
	await _capture("navigation-exit-960", false)
	root.size = Vector2i(1280, 720)
	await _settle()
	navigation.transition._player.play(&"slide")
	navigation.transition._player.seek(navigation.transition.duration - 0.02, true)
	while not page.transition.is_transitioning():
		await process_frame
	page.transition._player.pause()
	page.transition._player.seek(0.12, true)
	_check(hint.visible and hint.get_node("Items").get_child_count() == 5 and footer.position.is_equal_approx(hint_middle) and is_equal_approx(footer.modulate.a, 0.5), "incoming settings hints reverse the downward slide with the new page's groups")
	var heading := page.get_node("%Heading") as HBoxContainer
	var categories := page.get_node("%Categories") as VBoxContainer
	var options := page.get_node("%OptionsPanel") as PanelContainer
	var actions := page.get_node("%Actions") as HBoxContainer
	var settings_middle: Array[Vector2] = [heading.position, categories.position, options.position, actions.position]
	_check(not navigation.visible and page.visible and heading.position.y < 0 and categories.position.x < 0 and options.position.x > 0 and actions.position.x > 0, "settings enters from above, left and right using its exit directions backwards")
	_check(is_equal_approx(heading.modulate.a, 0.5) and is_equal_approx(categories.modulate.a, 0.5) and is_equal_approx(options.modulate.a, 0.5), "settings regions fade together without changing sidebar text opacity")
	var draft := page.draft.duplicate(true)
	await _key(KEY_DOWN, false, false)
	await _key(KEY_ENTER, false, false)
	await _key(KEY_ESCAPE, false, false)
	_check(page.current_category == "display" and page.draft == draft and root.gui_get_focus_owner() == null, "incoming settings cannot change values or take focus during entry")
	_check(footer.position.is_equal_approx(hint_middle), "focus and input updates do not interrupt the hint slide")
	await _capture("settings-entry-middle", false)
	page.transition._player.play_backwards(&"slide")
	page.transition._player.seek(0.02, true)
	await _wait_for_modals()
	await _settle()
	_check(not _main.is_transitioning() and page.sidebar_has_focus() and not _main.get_node("%TransitionBlocker").visible and _main.get_node("%InputHint").visible, "entry restores the selected category and input hints after animation finishes")
	_check(heading.position == Vector2.ZERO and categories.position == Vector2.ZERO and options.position == Vector2.ZERO and actions.position == Vector2.ZERO, "settings regions return exactly to their layout slots")
	_check(footer.position.is_equal_approx(hint_origin) and is_equal_approx(footer.modulate.a, 1.0), "completed entry restores the hints' original position and opacity")
	await _key(KEY_ESCAPE, false, false)
	page.transition._player.pause()
	page.transition._player.seek(0.12, true)
	_check(heading.position.is_equal_approx(settings_middle[0]) and categories.position.is_equal_approx(settings_middle[1]) and options.position.is_equal_approx(settings_middle[2]) and actions.position.is_equal_approx(settings_middle[3]), "settings exit reuses the same animation poses as reverse entry")
	_check(footer.position.is_equal_approx(hint_middle) and hint.get_node("Items").get_child_count() == 5, "settings hints slide out before their groups are replaced")
	await _capture("settings-exit-middle", false)
	page.transition._player.play(&"slide")
	page.transition._player.seek(page.transition.duration - 0.02, true)
	while not navigation.transition.is_transitioning():
		await process_frame
	navigation.transition._player.pause()
	navigation.transition._player.seek(0.12, true)
	_check(logo.position.is_equal_approx(nav_middle[0]), "navigation logo returns by reversing the same slide animation")
	_check(footer.position.is_equal_approx(hint_middle) and hint.get_node("Items").get_child_count() == 4, "navigation hints slide upward with the returning menu")
	_check(menu.position.is_equal_approx(nav_middle[1]), "the complete navigation menu returns by reversing the same slide animation")
	for index: int in range(navigation._buttons.size()):
		_check(navigation._buttons[index].position.is_equal_approx(button_positions[index]), "menu entry positions stay fixed during the complete list's reverse animation")
	await _capture("navigation-entry-middle", false)
	navigation.transition._player.play_backwards(&"slide")
	navigation.transition._player.seek(0.02, true)
	await _wait_for_modals()
	await _settle()
	_check(navigation.visible and not page.visible and logo.position.is_equal_approx(logo_origin) and root.gui_get_focus_owner() == navigation.settings_button, "return completes at the original logo position and restores its navigation entry")
	_check(footer.position.is_equal_approx(hint_origin) and is_equal_approx(footer.modulate.a, 1.0), "repeated page switches leave no hint position or opacity offset")
	_test_navigation_layout()
	var preview_values := _main._preview_values.duplicate(true)
	var hidden_hints := preview_values.duplicate(true)
	hidden_hints.show_hints = false
	_main._preview_settings(hidden_hints)
	_main._open_demo("settings")
	navigation.transition._player.pause()
	navigation.transition._player.seek(0.12, true)
	_check(not hint.visible, "page animations respect the hidden input hint preference")
	navigation.transition.cancel()
	_check(not _main.is_transitioning() and navigation.visible and not page.visible and footer.position.is_equal_approx(hint_origin) and is_equal_approx(footer.modulate.a, 1.0) and not hint.visible, "cancelling a page switch resets hint motion while preserving its visibility preference")
	_main._preview_settings(preview_values)
	var probe := (load("res://scenes/navigation_page.tscn") as PackedScene).instantiate() as GuiNavigationPage
	probe.theme = _main.theme
	root.add_child(probe)
	var cancelled: Array[bool] = []
	probe.transition.finished.connect(func(completed: bool) -> void: cancelled.append(not completed))
	probe.transition.play_exit()
	probe.hide()
	_check(cancelled == [true] and not probe.transition.is_transitioning() and not probe.transition._player.is_playing() and probe._menu.position.is_equal_approx(Vector2(probe.size.x - 360, probe.size.y * 0.5 - 160)), "hiding a page cancels animation and clears its offsets")
	probe.queue_free()
	await _settle()


func _test_interface_audio() -> void:
	var audio := _main._audio
	var navigation := _main.navigation_page
	var original_values := _main.settings_store.values.duplicate(true)
	var played: Array[StringName] = []
	var record := func(kind: StringName) -> void: played.append(kind)
	audio.sound_played.connect(record)
	for kind: StringName in GuiInterfaceAudio.STREAMS:
		var sound := GuiInterfaceAudio.STREAMS[kind] as AudioStreamWAV
		_check(sound != null and sound.resource_path == "res://assets/audio/ui_%s.wav" % kind and sound.get_length() > 0.04 and sound.mix_rate == 44100, "%s sound loads a rendered WAV file" % kind)
	await _key(KEY_DOWN)
	_check(played == [GuiInterfaceAudio.SELECT] and root.gui_get_focus_owner() == navigation.battle_button, "keyboard navigation plays the selection sound once")
	played.clear()
	await _key(KEY_ENTER)
	_check(played == [GuiInterfaceAudio.ENTER] and _main.battle_page.visible, "entering a page plays its dedicated sound once instead of ordinary confirmation")
	played.clear()
	await _key(KEY_ESCAPE)
	_check(played == [GuiInterfaceAudio.BACK] and navigation.visible and audio.stream != GuiInterfaceAudio.STREAMS[GuiInterfaceAudio.ENTER], "returning by Escape plays a distinct back sound once")
	await _key(KEY_UP)
	await create_timer(0.06).timeout
	played.clear()
	await _hover(navigation.battle_button)
	_check(played == [GuiInterfaceAudio.SELECT] and root.gui_get_focus_owner() == navigation.settings_button, "mouse hover plays selection without moving keyboard focus")
	await _hover(navigation.battle_button)
	_check(played.size() == 1, "remaining over the same button does not repeat selection audio")
	played.clear()
	audio.request_sound(GuiInterfaceAudio.SELECT)
	audio.request_sound(GuiInterfaceAudio.CONFIRM)
	audio.request_sound(GuiInterfaceAudio.CONFIRM)
	await _settle()
	_check(played == [GuiInterfaceAudio.CONFIRM] and audio.stream == GuiInterfaceAudio.STREAMS[GuiInterfaceAudio.CONFIRM], "one interaction merges duplicate feedback and gives confirmation priority")
	var probe := Button.new()
	probe.name = "AudioProbe"
	probe.disabled = true
	_main.add_child(probe)
	played.clear()
	probe.mouse_entered.emit()
	probe.pressed.emit()
	await _settle()
	_check(played.is_empty(), "disabled dynamic buttons stay silent")
	probe.disabled = false
	probe.hide()
	probe.mouse_entered.emit()
	probe.pressed.emit()
	await _settle()
	_check(played.is_empty(), "hidden dynamic buttons stay silent")
	_main.remove_child(probe)
	probe.queue_free()
	await _key(KEY_ENTER)
	var page := _main.settings_page
	_check(audio.stream == GuiInterfaceAudio.STREAMS[GuiInterfaceAudio.ENTER], "settings entry shares the dedicated page entry sound")
	await _category("audio")
	var choice := page.get_setting_editor("mute") as GuiSettingSwitch
	await _hover(choice)
	played.clear()
	await _click(choice)
	_check(not played.has(GuiInterfaceAudio.CONFIRM) and AudioServer.is_bus_mute(0), "muting suppresses confirmation as soon as the switch changes")
	await _click(choice)
	_check(played.has(GuiInterfaceAudio.CONFIRM) and not AudioServer.is_bus_mute(0), "dynamic switches play confirmation when audio is unmuted")
	await _category("accessibility")
	var preference := page.get_setting_editor("interface_sounds") as GuiSettingSwitch
	await _hover(preference)
	played.clear()
	await _click(preference)
	_check(not audio.feedback_enabled and not played.has(GuiInterfaceAudio.CONFIRM), "turning off interface sounds previews immediately and suppresses confirmation")
	played.clear()
	audio.request_sound(GuiInterfaceAudio.SELECT)
	audio.request_sound(GuiInterfaceAudio.CONFIRM)
	await _settle()
	_check(played.is_empty(), "disabled interface feedback suppresses both selection and confirmation")
	await _category("audio")
	played.clear()
	await _click(page.get_node("%AudioTestButton"))
	_check(played == [GuiInterfaceAudio.PREVIEW] and audio.stream == GuiInterfaceAudio.STREAMS[GuiInterfaceAudio.PREVIEW], "the rendered preview sound remains available with interface feedback disabled")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/DiscardButton"))
	_check(navigation.visible and audio.feedback_enabled and _main._preview_values == original_values and audio.stream == GuiInterfaceAudio.STREAMS[GuiInterfaceAudio.BACK], "discarding restores saved audio preferences and plays the page return sound")
	var muted_values := original_values.duplicate(true)
	muted_values.sfx_volume = 0
	_main._preview_settings(muted_values)
	played.clear()
	for kind: StringName in GuiInterfaceAudio.STREAMS:
		audio.request_sound(kind)
	await _settle()
	_check(played.is_empty() and not audio.playing, "zero effects volume silences all rendered UI sounds including preview")
	_main._preview_settings(original_values)
	await create_timer(0.06).timeout
	played.clear()
	var hint := _main.get_node("%InputHint") as GuiInputHint
	await _hover(hint.get_node("Items/SelectHint/Icons/DownButton"))
	played.clear()
	await _click(hint.get_node("Items/SelectHint/Icons/DownButton"))
	_check(not played.has(GuiInterfaceAudio.CONFIRM) and root.gui_get_focus_owner() == navigation.battle_button, "navigation hints reuse selection feedback instead of adding a confirmation sound")
	await _key(KEY_UP)
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	page.select_category("display", false)
	audio.sound_played.disconnect(record)


func _test_navigation() -> void:
	var navigation := _main.navigation_page
	var quit_button := navigation.get_node("%QuitButton") as Button
	var dialog := navigation.get_node("%QuitDialog") as GuiModal
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_test_navigation_layout()
	_check(navigation.settings_button.size.x > quit_button.size.x, "focused navigation entry is wider like the game menu")
	_check(is_equal_approx(navigation.settings_button.get_global_rect().get_center().y, navigation.get_global_rect().get_center().y), "selected menu entry occupies the center slot")
	_check(navigation.get_node_or_null("Center/NavigationPanel") == null, "navigation entries have no enclosing card")
	for button: Button in [navigation.settings_button, navigation.battle_button, navigation.loading_button, navigation.map_button, quit_button]:
		_check(button.icon == null and button.get_theme_stylebox("normal") is StyleBoxFlat, "%s uses the settings color blocks without game button textures" % button.name)
	await _key(KEY_DOWN)
	_check(root.gui_get_focus_owner() == navigation.battle_button, "Down selects the implemented battle GUI demo")
	await _key(KEY_DOWN)
	_check(root.gui_get_focus_owner() == navigation.loading_button, "Down selects the implemented loading UI demo")
	await _key(KEY_DOWN)
	_check(root.gui_get_focus_owner() == navigation.map_button, "Down selects the implemented map selection demo")
	await _key(KEY_DOWN)
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_check(root.gui_get_focus_owner() == quit_button and quit_button.size.x > navigation.settings_button.size.x, "Down moves selection to the larger exit entry")
	_check(is_equal_approx(quit_button.get_global_rect().get_center().y, navigation.get_global_rect().get_center().y), "menu moves the new selection to the center")
	await _capture("navigation-exit-selected")
	await _key(KEY_ENTER)
	_check(dialog.visible and dialog.scene_file_path == MODAL_SCENE.resource_path, "Enter on exit opens the shared modal")
	_check(root.gui_get_focus_owner().name == "KeepPlayingButton", "exit dialog starts on the cancel action")
	_check(_main.get_node("%InputHint/Items/BackHint/Text").text == "Esc 取消", "navigation hint gives the modal cancellation priority")
	await _key(KEY_TAB)
	_check(dialog.is_ancestor_of(root.gui_get_focus_owner()) and root.gui_get_focus_owner().name == "ConfirmQuitButton", "exit dialog keeps Tab within its actions")
	await _capture("quit-dialog")
	await _key(KEY_ESCAPE)
	_check(not dialog.visible and navigation.visible and root.gui_get_focus_owner() == quit_button, "Escape fades out the exit dialog and restores the selected entry")
	_check(_main.get_node("%InputHint/Items/BackHint/Text").text == "Esc 退出", "closing the exit modal restores the navigation hint")
	await _key(KEY_ESCAPE)
	_check(dialog.visible, "Escape from navigation opens the exit confirmation")
	await _click(dialog.get_node("Center/Panel/Margin/Content/Actions/KeepPlayingButton"))
	_check(not dialog.visible and navigation.visible, "mouse cancels exit through the shared modal")
	await _click(quit_button)
	_check(dialog.visible, "mouse opens the exit confirmation")
	await _key(KEY_ESCAPE)
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_UP)
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_check(root.gui_get_focus_owner() == navigation.settings_button, "Up restores focus to the settings entry")


func _test_navigation_layout() -> void:
	var navigation := _main.navigation_page
	var settings := navigation.settings_button
	var quit_button := navigation.get_node("%QuitButton") as Button
	_check(navigation.get_node("%MenuTitle").global_position.x < navigation.size.x * 0.5, "navigation title remains at the game's upper-left position")
	_check(settings.global_position.x > navigation.size.x * 0.6 and quit_button.global_position.x > navigation.size.x * 0.6, "navigation entries are on the right like the game menu")
	_check(is_equal_approx(settings.get_global_rect().end.x, quit_button.get_global_rect().end.x) and settings.get_global_rect().end.x < navigation.get_global_rect().end.x, "navigation entries align inside the right viewport edge")
	var page_rect := navigation.get_global_rect()
	var visible_buttons := navigation._buttons.filter(func(button: Button) -> bool: return button.visible)
	for index: int in range(visible_buttons.size()):
		var rect: Rect2 = visible_buttons[index].get_global_rect()
		_check(rect.position.y >= page_rect.position.y + GuiNavigationPage.EDGE_MARGIN - 0.01 and rect.end.y <= page_rect.end.y - GuiNavigationPage.EDGE_MARGIN + 0.01, "visible navigation entries fit inside the page")
		if index > 0:
			_check(visible_buttons[index - 1].get_global_rect().end.y <= rect.position.y, "navigation color blocks fit without overlapping")


func _test_modal_component() -> void:
	var host := Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var modal := MODAL_SCENE.instantiate() as GuiModal
	host.add_child(modal)
	modal.title_text = "公共弹窗"
	modal.description_text = "独立场景使用相同的遮罩、动画和键盘焦点。"
	var close_button := modal.add_action("关闭", "CloseButton", modal.close)
	modal.add_action("确认", "ConfirmButton", modal.close, true)
	var notices: Array[int] = [0, 0]
	modal.opened.connect(func() -> void: notices[0] += 1)
	modal.closed.connect(func() -> void: notices[1] += 1)
	await _settle()
	var panel := modal.get_node("%Panel") as PanelContainer
	var mask := modal.get_node("%Dim") as ColorRect
	_check(_main.settings_page.get_node("%ExitOverlay") is GuiModal and _main.settings_page.get_node("%CaptureOverlay") is GuiModal, "settings return and rebinding use the public modal component")
	_check(mask.color.r == 0 and mask.color.g == 0 and mask.color.b == 0 and mask.color.a > 0 and mask.color.a < 0.64, "shared modal mask is lighter than the original mask")
	modal.open(close_button)
	_check(modal.visible and is_zero_approx(modal.modulate.a) and panel.global_position.y >= root.get_visible_rect().end.y - 1, "modal starts transparent below the viewport")
	_check(root.gui_get_focus_owner() == close_button and modal.get_node("%Title").text == "公共弹窗", "standalone modal accepts content and initial focus")
	await create_timer(0.07).timeout
	_check(modal.modulate.a > 0 and modal.modulate.a < 1 and panel.global_position.y < root.get_visible_rect().end.y, "modal flies upward while fading in")
	await _capture("modal-entering", false)
	await create_timer(GuiModal.OPEN_DURATION).timeout
	_check(is_equal_approx(modal.modulate.a, 1) and panel.get_global_rect().get_center().is_equal_approx(root.get_visible_rect().get_center()) and notices[0] == 1, "modal settles at the viewport center and opens once")
	_check(mask.get_global_rect() == _main.get_global_rect(), "modal mask covers the entire viewport")
	await _key(KEY_TAB)
	await _key(KEY_DOWN)
	_check(modal.is_ancestor_of(root.gui_get_focus_owner()), "modal traps Tab and directional focus")
	_main.navigation_page.settings_button.grab_focus()
	await _settle()
	_check(modal.is_ancestor_of(root.gui_get_focus_owner()), "modal recovers focus moved to the background")
	await _click(_main.navigation_page.settings_button)
	_check(modal.visible and _main.navigation_page.visible, "modal mask blocks clicks on the page below")
	var completion: Array[int] = [0]
	var centered_y := panel.global_position.y
	modal.close(func() -> void: completion[0] += 1)
	_check(modal.visible and modal.is_closing() and completion[0] == 0, "closing keeps the mask active and defers the action")
	await _key(KEY_ESCAPE, false, false)
	await _key(KEY_ENTER, false, false)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = _main.navigation_page.settings_button.get_global_rect().get_center()
		event.global_position = event.position
		root.push_input(event, true)
	await create_timer(GuiModal.CLOSE_DURATION * 0.5).timeout
	_check(modal.visible and modal.modulate.a > 0 and modal.modulate.a < 1 and panel.global_position.y > centered_y, "modal flies downward while fading out")
	_check(_main.navigation_page.visible and completion[0] == 0, "closing animation blocks repeated keys and background clicks")
	await _capture("modal-exiting", false)
	await create_timer(GuiModal.CLOSE_DURATION).timeout
	_check(not modal.visible and completion[0] == 1 and notices[1] == 1 and root.gui_get_focus_owner() == _main.navigation_page.settings_button, "modal hides and restores focus before completing its action once")
	modal.open(close_button)
	await create_timer(0.06).timeout
	var stale_action: Array[int] = [0]
	modal.close(func() -> void: stale_action[0] += 1)
	var interrupted_position := panel.global_position
	var interrupted_opacity := modal.modulate.a
	modal.open(close_button)
	_check(panel.global_position.is_equal_approx(interrupted_position) and is_equal_approx(modal.modulate.a, interrupted_opacity), "reopening interrupts exit without a position or opacity jump")
	await create_timer(GuiModal.OPEN_DURATION + 0.04).timeout
	_check(modal.visible and not modal.is_closing() and stale_action[0] == 0, "reopening cancels the previous exit action")
	root.size = Vector2i(960, 540)
	await _settle()
	_check(mask.get_global_rect() == _main.get_global_rect() and panel.get_global_rect().get_center().is_equal_approx(_main.get_global_rect().get_center()), "narrow viewport keeps the shared mask full-size and the modal centered")
	await _capture("modal-960")
	modal.close(func() -> void: stale_action[0] += 1)
	host.hide()
	await create_timer(GuiModal.CLOSE_DURATION + 0.04).timeout
	_check(not modal.visible and not modal.is_transitioning() and stale_action[0] == 0, "hiding the host stops modal input and cancels unfinished actions")
	host.show()
	await _settle()
	_check(not modal.visible, "showing a hidden host does not reopen its modal")
	root.size = Vector2i(1280, 720)
	host.queue_free()
	_main.navigation_page.settings_button.grab_focus()
	await _settle()


func _test_theme() -> void:
	var checked_styles := 0
	for type_name: StringName in _main.theme.get_type_list():
		for style_name: StringName in _main.theme.get_stylebox_list(type_name):
			var style := _main.theme.get_stylebox(style_name, type_name) as StyleBoxFlat
			if style == null:
				continue
			checked_styles += 1
			_check(style.corner_radius_top_left == 0 and style.corner_radius_top_right == 0 and style.corner_radius_bottom_left == 0 and style.corner_radius_bottom_right == 0, "%s/%s has square corners" % [type_name, style_name])
			_check(style.border_width_left == 0 and style.border_width_top == 0 and style.border_width_right == 0 and style.border_width_bottom == 0, "%s/%s has no border" % [type_name, style_name])
			_check(style.bg_color.r == 0 and style.bg_color.g == 0 and style.bg_color.b == 0 and style.bg_color.a < 1, "%s/%s uses translucent black" % [type_name, style_name])
	_check(checked_styles >= 20, "shared theme covers controls and popup states")


func _test_layout() -> void:
	var page := _main.settings_page
	var sidebar := page.get_node("%Categories") as VBoxContainer
	var actions := page.get_node("%Actions") as HBoxContainer
	var body := page.get_node("%Body") as HBoxContainer
	_check(sidebar.get_global_rect().end.y <= body.get_global_rect().end.y + 1, "category buttons fit the body")
	_check(actions.get_global_rect().end.y <= page.get_global_rect().end.y + 1, "settings actions fit the page")
	_check(page.get_node("%RowsScroll").size.y >= 150, "configuration list has useful scrolling space")
	var options := page.get_node("%OptionsPanel") as PanelContainer
	var scroll := page.get_node("%RowsScroll") as ScrollContainer
	_check(options.get_global_rect().end.x <= body.get_global_rect().end.x + 1, "settings fit the available width")
	_check(scroll.size.x >= 438, "configuration controls retain usable width")
	var slot := page.get_node("%DescriptionSlot") as Control
	if slot.visible and not page._sidebar_expanded:
		var description := page.get_node("%DescriptionPanel") as PanelContainer
		_check(description.global_position.x >= scroll.get_global_rect().end.x + 23, "description is right of the list without overlap")
		_check(description.get_global_rect().end.x <= options.get_global_rect().end.x, "description fits the settings panel")
		_check(description.get_global_rect().end.y <= body.get_global_rect().end.y + 1, "description fits the body vertically")
		_check(slot.focus_mode == Control.FOCUS_NONE and description.focus_mode == Control.FOCUS_NONE, "description does not interrupt keyboard navigation")


func _test_page_masks() -> void:
	var mask := _main.get_node("%PageMask") as GuiPageMask
	var backdrop := _main.get_node("Backdrop") as Control
	var pages := _main.get_node("Pages") as Control
	_check(mask != null and mask.color.r == 0 and mask.color.g == 0 and mask.color.b == 0 and mask.color.a > 0 and mask.color.a < 1, "shared background mask is translucent black")
	_check(mask.get_global_rect() == _main.get_global_rect(), "shared background mask covers the viewport")
	_check(mask.get_index() > backdrop.get_index() and mask.get_index() < pages.get_index(), "shared background mask sits between the checkerboard and the pages")
	for page: Control in [_main.navigation_page, _main.settings_page, _main.battle_page, _main.loading_page, _main.map_page]:
		_check(not page.has_node("PageMask"), "%s relies on the shared mask instead of its own copy" % page.name)
	_check(_main.navigation_page.use_background_mask and _main.settings_page.use_background_mask and _main.battle_page.use_background_mask and _main.map_page.use_background_mask, "navigation, settings, battle and map selection pages enable the shared mask")
	_check(not _main.loading_page.use_background_mask, "loading UI disables the shared mask")


func _test_input_hints(settings: bool) -> void:
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var background := hint.get_theme_stylebox("panel") as StyleBoxFlat
	_check(background != null and background.bg_color.a > 0 and background.bg_color.a < 1, "input hints have a translucent background")
	var groups := hint.get_node("Items") as HBoxContainer
	_check(groups.get_child_count() == (5 if settings else 4), "input hints show separate action groups for the current page")
	for index: int in range(groups.get_child_count()):
		var group := groups.get_child(index) as HBoxContainer
		_check(not group.get_node("Text").text.is_empty() and group.get_node("Icons").get_child_count() > 0, "%s combines icons and text" % group.name)
		_check(group.get_node("Text") is Button and group.get_node("Text").focus_mode == Control.FOCUS_NONE, "%s text is clickable without taking keyboard focus" % group.name)
		for icon: Button in group.get_node("Icons").get_children():
			_check(icon.icon != null and icon.icon.resource_path.begins_with("res://assets/ui/godot/"), "%s uses Godot default icons" % group.name)
			_check(icon.focus_mode == Control.FOCUS_NONE and icon.has_node("SelectionGlow") and not icon.has_node("SelectionGlow/WhiteLight"), "%s icon button preserves focus and uses a transparent glow" % icon.name)
		if index > 0:
			var previous := groups.get_child(index - 1) as Control
			_check(group.global_position.x - previous.get_global_rect().end.x >= 27, "input hint groups are separated by spacing")
	_check(hint.get_global_rect().end.x <= _main.get_global_rect().end.x and hint.get_global_rect().end.y <= _main.get_global_rect().end.y, "input hints fit the viewport")
	_check(hint.mouse_filter != Control.MOUSE_FILTER_IGNORE and hint.focus_mode == Control.FOCUS_NONE, "input hints accept mouse clicks without entering keyboard navigation")


func _test_clickable_hints() -> void:
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var navigation := _main.navigation_page
	var page := _main.settings_page
	var original_actions := InputMap.get_actions()
	var cancel_events := InputMap.action_get_events(&"ui_cancel")
	var down_button := hint.get_node("Items/SelectHint/Icons/DownButton") as Button
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = down_button.get_global_rect().get_center()
	press.global_position = press.position
	root.push_input(press, true)
	await _settle()
	_check(root.gui_get_focus_owner() == navigation.settings_button and (down_button.get_node("SelectionGlow") as GuiButtonGlow)._active, "pressing a hint preserves menu focus and plays its transparent glow")
	press.pressed = false
	root.push_input(press, true)
	await _settle()
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_check(root.gui_get_focus_owner() == navigation.battle_button, "clicking the down hint selects the next menu entry")
	await _click(hint.get_node("Items/SelectHint/Icons/UpButton"))
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_check(root.gui_get_focus_owner() == navigation.settings_button, "clicking the up hint selects the previous entry")
	await _click(hint.get_node("Items/ConfirmHint/Icons/KeyboardButton"))
	_check(page.visible and page.sidebar_has_focus(), "clicking the confirm icon opens the selected settings demo")
	await _click(hint.get_node("Items/CategoryHint/Icons/DownButton"))
	_check(page.current_category == "audio" and page.sidebar_has_focus(), "clicking down switches the focused sidebar category")
	await _click(hint.get_node("Items/CategoryHint/Icons/UpButton"))
	await _click(hint.get_node("Items/CategoryHint/Text"))
	_check(page.current_category == "audio", "clicking the selection text performs the displayed operation")
	await _click(hint.get_node("Items/CategoryHint/Icons/UpButton"))
	await _click(hint.get_node("Items/EnterListHint/Icons/RightButton"))
	_check(root.gui_get_focus_owner() == page.get_setting_editor("window_mode") and not page.sidebar_has_focus(), "clicking right enters configuration without focusing the hint")
	_check(hint.get_node("Items/EnterListHint/Text").disabled, "enter-configuration hint is disabled after entering the list")
	await _click(hint.get_node("Items/ConfirmHint/Text"))
	_check((page.get_setting_editor("window_mode") as OptionButton).get_popup().visible, "clicking confirm text opens a focused dropdown")
	await _click(hint.get_node("Items/BackHint/Icons/BackButton"))
	_check(not (page.get_setting_editor("window_mode") as OptionButton).get_popup().visible and not page.sidebar_has_focus() and page.visible, "clicking Escape closes a dropdown before leaving configuration")
	await _click(hint.get_node("Items/ConfirmHint/Icons/KeyboardButton"))
	var popup := (page.get_setting_editor("window_mode") as OptionButton).get_popup()
	popup.set_focused_item(0)
	await _click(hint.get_node("Items/CategoryHint/Icons/DownButton"))
	_check(popup.visible and popup.get_focused_item() == 1 and page.current_category == "display", "clicking down selects a dropdown item without changing category")
	await _click(hint.get_node("Items/CategoryHint/Icons/UpButton"))
	_check(popup.visible and popup.get_focused_item() == 0, "clicking up selects the previous dropdown item")
	await _click(hint.get_node("Items/ConfirmHint/Text"))
	_check(not popup.visible and page.draft.window_mode == 0 and not page.sidebar_has_focus(), "clicking confirm chooses the focused dropdown item and preserves control focus")
	await _click(hint.get_node("Items/ConfirmHint/Text"))
	await _click(hint.get_node("Items/CategoryHint/Icons/DownButton"))
	await _key(KEY_ESCAPE)
	_check(not popup.visible and not page.sidebar_has_focus(), "keyboard Escape retains cancellation priority after using dropdown hint buttons")
	await _click(hint.get_node("Items/ConfirmHint/Icons/KeyboardButton"))
	await _click(page.get_node("%Title"))
	_check(not popup.visible and page.visible and not page.sidebar_has_focus(), "ordinary outside clicks still dismiss dropdowns after hint interaction")
	await _click(hint.get_node("Items/TabHint/Icons/KeyboardButton"))
	_check(root.gui_get_focus_owner() == page.get_setting_editor("resolution"), "clicking Tab moves to the next configuration control")
	await _click(hint.get_node("Items/TabHint/Text"), true)
	_check(root.gui_get_focus_owner() == page.get_setting_editor("window_mode"), "Shift clicking Tab moves to the previous control")
	await _click(hint.get_node("Items/TabHint/Text"))
	await _click(hint.get_node("Items/TabHint/Icons/KeyboardButton"))
	_check(root.gui_get_focus_owner() == page.get_setting_editor("vsync"), "clickable hints retain the switch keyboard path")
	await _click(hint.get_node("Items/ConfirmHint/Icons/KeyboardButton"))
	_check(not page.draft.vsync and _main.settings_store.values.vsync, "clicking confirm toggles the focused switch and stages its value")
	await _click(hint.get_node("Items/ConfirmHint/Text"))
	_check(page.draft.vsync and not page.is_dirty(), "clicking confirm text restores the switch without applying settings")
	await _click(hint.get_node("Items/BackHint/Text"))
	_check(page.sidebar_has_focus() and page.visible, "clicking Escape returns from configuration to the current category")
	await _test_sidebar(true)
	await _capture("clickable-hints")
	await _click(hint.get_node("Items/CategoryHint/Icons/DownButton"))
	await _click(hint.get_node("Items/CategoryHint/Icons/DownButton"))
	_check(page.current_category == "controls", "clickable sidebar navigation reaches key bindings")
	await _click(page.get_setting_editor("light_attack"))
	await _click(hint.get_node("Items/TabHint/Text"))
	await _click(hint.get_node("Items/ConfirmHint/Icons/KeyboardButton"))
	_check(not page.get_node("%CaptureOverlay").visible and page.draft.light_attack == KEY_J, "Tab and confirm hints navigate the rebinding modal without binding a navigation key")
	await _click(page.get_setting_editor("heavy_attack"))
	await _click(hint.get_node("Items/BackHint/Text"))
	_check(not page.get_node("%CaptureOverlay").visible and page.draft.heavy_attack == KEY_K, "clicking Escape cancels rebinding and preserves its value")
	await _click(hint.get_node("Items/BackHint/Icons/BackButton"))
	await _click(hint.get_node("Items/CategoryHint/Icons/UpButton"))
	_check(page.current_category == "audio", "clickable Escape restores sidebar navigation after rebinding")
	await _click(hint.get_node("Items/EnterListHint/Text"))
	var master := page.get_setting_editor("master_volume") as HSlider
	_check(root.gui_get_focus_owner() == master and hint.get_node("Items/ConfirmHint/Text").disabled, "clicking enter text focuses a slider and disables inapplicable confirmation")
	master.value = 53
	await _click(hint.get_node("Items/BackHint/Text"))
	_check(page.sidebar_has_focus() and page.draft.master_volume == 53, "clicking Escape keeps pending values when restoring sidebar focus")
	await _click(hint.get_node("Items/BackHint/Icons/BackButton"))
	_check(page.get_node("%ExitOverlay").visible and hint.get_node("Items/BackHint/Text").text == "Esc 取消", "clicking Escape on the sidebar opens the pending-changes modal")
	await _click(hint.get_node("Items/ConfirmHint/Text"))
	_check(not page.get_node("%ExitOverlay").visible and page.sidebar_has_focus() and page.is_dirty(), "clicking confirm continues editing and restores the sidebar")
	await _click(hint.get_node("Items/BackHint/Text"))
	await _click(hint.get_node("Items/TabHint/Icons/KeyboardButton"))
	_check(root.gui_get_focus_owner().name == "SaveAndExitButton", "clicking Tab stays in the pending-changes modal")
	await _click(hint.get_node("Items/BackHint/Text"))
	_check(not page.get_node("%ExitOverlay").visible and page.is_dirty(), "clicking Escape cancels a return modal without losing pending values")
	await _click(hint.get_node("Items/BackHint/Icons/BackButton"))
	await _click(hint.get_node("Items/TabHint/Text"), true)
	_check(root.gui_get_focus_owner().name == "DiscardButton", "Shift clicking Tab selects the modal's previous action")
	await _click(hint.get_node("Items/ConfirmHint/Text"))
	_check(navigation.visible and _main.settings_store.values.master_volume == 80, "clicking modal confirmation discards staged changes and returns to navigation")
	await _click(hint.get_node("Items/BackHint/Text"))
	_check(navigation.get_node("%QuitDialog").visible, "clicking the navigation Escape text opens exit confirmation")
	await _click(hint.get_node("Items/ConfirmHint/Icons/KeyboardButton"))
	_check(not navigation.get_node("%QuitDialog").visible and navigation.visible, "clicking confirm operates the exit modal's focused cancel action")
	await _click(hint.get_node("Items/MouseHint/Icons/MouseButton"))
	_check(page.visible, "clicking the mouse-selection icon opens the current navigation entry")
	await _click(hint.get_node("Items/CategoryHint/Icons/UpButton"))
	await _click(hint.get_node("Items/BackHint/Text"))
	_check(navigation.visible and page.current_category == "display" and not page.is_dirty(), "clickable return leaves the default settings intact")
	_check(InputMap.get_actions() == original_actions and InputMap.action_get_events(&"ui_cancel") == cancel_events, "clickable hints preserve the existing navigation input map")


func _test_battle_gui() -> void:
	var page := _main.battle_page
	var navigation := _main.navigation_page
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var original_values := _main.settings_store.values.duplicate(true)
	var original_actions := InputMap.get_actions()
	await _click(navigation.battle_button)
	page._damage_rng.seed = 1729
	_check(page.visible and not navigation.visible and not _main.settings_page.visible, "battle GUI entry opens the new demo")
	_check(page.find_child("Title", true, false) == null and page.find_children("*", "Node2D", true, false).is_empty(), "battle demo has no title or game scene")
	_check(page.health == [1000, 1000] and page.energy == [3, 3] and page.time_left == 99, "battle HUD starts with full health, energy and a round timer")
	_check(root.gui_get_focus_owner() == page and hint.get_node("Items").get_child_count() == 6, "battle demo focuses its controls and shows clickable battle hints")
	_test_battle_layout()
	await _capture("battle-gui")
	await _test_battle_damage_feedback()
	await _test_battle_hit_shake()
	await _test_battle_low_health()
	await _test_battle_combo()
	await _key(KEY_A)
	var after_hit_a: int = page.health[0]
	_check_hit_damage(1000, after_hit_a, "A rolls 10 to 60 damage for 1P")
	_check(page.health[1] == 1000 and page.get_node("%HealthText1P").text == "%d / 1000" % after_hit_a, "A damages only 1P and updates the health label")
	var health_1p := page.get_node("%Health1P") as GuiBattleGauge
	_check(is_equal_approx(health_1p.ratio, float(after_hit_a) / 1000) and health_1p.trail_ratio > health_1p.ratio, "1P hit leaves a delayed damage trail")
	await _capture("battle-hit-1p")
	await _key(KEY_D)
	_check_hit_damage(1000, page.health[1], "D rolls 10 to 60 damage for 2P")
	_check(page.health[0] == after_hit_a and page.get_node("%HealthText2P").text == "%d / 1000" % page.health[1], "D damages only 2P and updates its health label")
	await create_timer(1.44).timeout
	_check(is_equal_approx(health_1p.trail_ratio, health_1p.ratio), "delayed health trail settles after damage")
	var before_supers: Array[int] = page.health.duplicate()
	await _key(KEY_F)
	_check(page.energy == [2, 3] and page.health == before_supers and page.get_node("%AnnouncementText").text == "1P 大招", "F consumes 1P energy and displays its super without simulating an opponent hit")
	await create_timer(0.20).timeout
	_check(is_equal_approx(page.get_node("%Energy1P").ratio, 2.0 / 3.0), "1P super animates its segmented energy gauge")
	await _capture("battle-super-1p")
	await _key(KEY_G)
	_check(page.energy == [2, 2] and page.get_node("%AnnouncementText").text == "2P 大招", "G consumes only 2P energy and replaces the super announcement")
	await create_timer(0.20).timeout
	await _capture("battle-super-2p")
	var before_hint_hits: Array[int] = page.health.duplicate()
	await _click(hint.get_node("Items/Hit1PHint/Text"))
	await _click(hint.get_node("Items/Hit2PHint/Icons/KeyboardButton"))
	_check_hit_damage(before_hint_hits[0], page.health[0], "1P hit hint rolls random damage")
	_check_hit_damage(before_hint_hits[1], page.health[1], "2P hit hint rolls random damage")
	_check(root.gui_get_focus_owner() == page, "battle hit hint text and icons perform the same actions without taking focus")
	await _click(hint.get_node("Items/Super1PHint/Icons/KeyboardButton"))
	await _click(hint.get_node("Items/Super2PHint/Text"))
	_check(page.energy == [1, 1], "clickable hints invoke each player's super")
	await _key(KEY_F)
	await _key(KEY_F)
	_check(page.energy[0] == 0 and page.get_node("%AnnouncementText").text == "1P 能量不足", "super energy cannot become negative and insufficient energy is visible")
	await _key(KEY_R)
	_check(page.health == [1000, 1000] and page.energy == [3, 3] and not page.round_over and not page.get_node("%Announcement").visible, "R resets the demo and clears transient feedback")
	var repeated := InputEventKey.new()
	repeated.keycode = KEY_A
	repeated.physical_keycode = KEY_A
	repeated.pressed = true
	repeated.echo = true
	root.push_input(repeated, true)
	await _settle()
	_check(page.health[0] == 1000, "holding a battle key does not generate repeated hits")
	var rolled_damage: Dictionary = {}
	for index: int in range(100):
		if page.round_over:
			break
		var before_hit: int = page.health[0]
		await _key(KEY_A)
		_check_hit_damage(before_hit, page.health[0], "each repeated key press rolls bounded damage and clamps health at zero")
		rolled_damage[before_hit - page.health[0]] = true
	_check(rolled_damage.size() > 1, "damage is rerolled for individual key presses")
	_check(page.health[0] == 0 and page.round_over and page.round_wins == [0, 1], "depleting 1P health ends the round and awards a 2P round marker")
	_check(page.get_node("%AnnouncementText").text == "K.O.\n2P 胜" and page.get_node("%Rounds2P/Round1").modulate.a == 1.0, "KO feedback displays the winner and its round marker")
	_check(hint.get_node("Items/Hit1PHint/Text").disabled and hint.get_node("Items/Super2PHint/Text").disabled, "completed rounds disable hit and super hints")
	await _key(KEY_D)
	await _key(KEY_G)
	_check(page.health[1] == 1000 and page.energy[1] == 3, "finished rounds ignore further hit and super keys")
	await _capture("battle-ko")
	await _click(hint.get_node("Items/ResetHint/Text"))
	_check(page.health == [1000, 1000] and page.round_wins == [0, 0] and not hint.get_node("Items/Hit1PHint/Text").disabled, "clickable reset restores gauges and re-enables demo actions")
	page._process(99.0)
	_check(page.time_left == 0 and page.round_over and page.get_node("%AnnouncementText").text == "时间到\n平局", "round timer expiry presents a draw for equal health")
	await _key(KEY_R)
	root.size = Vector2i(960, 540)
	await _settle()
	_test_battle_layout()
	await _click(hint.get_node("Items/Hit2PHint/Text"))
	_check_hit_damage(1000, page.health[1], "narrow-window hit hint applies random damage")
	_check(page.health[0] == 1000, "battle hints remain clickable in a narrow window")
	await _capture("battle-gui-960")
	await _click(hint.get_node("Items/BackHint/Icons/BackButton"))
	_check(navigation.visible and not page.visible and root.gui_get_focus_owner() == navigation.battle_button, "battle Escape hint returns to its navigation entry")
	var hidden_health := page.health.duplicate()
	var hidden_energy := page.energy.duplicate()
	for code: int in [KEY_A, KEY_D, KEY_F, KEY_G]:
		await _key(code)
	_check(page.health == hidden_health and page.energy == hidden_energy and not page.is_processing(), "hidden battle demo stops processing and ignores its keys")
	root.size = Vector2i(1280, 720)
	await _click(navigation.battle_button)
	_check(page.health == [1000, 1000] and page.energy == [3, 3], "reopening the battle demo starts with fresh HUD values")
	await _key(KEY_ESCAPE)
	_check(navigation.visible and root.gui_get_focus_owner() == navigation.battle_button, "keyboard Escape returns from the battle demo")
	_check(_main.settings_store.values == original_values and InputMap.get_actions() == original_actions, "battle UI does not modify saved settings or create combat input actions")
	await _key(KEY_UP)
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_check(root.gui_get_focus_owner() == navigation.settings_button, "battle tests restore the default navigation selection")


func _check_hit_damage(before: int, after: int, message: String) -> void:
	var damage := before - after
	_check(after >= 0 and damage >= mini(10, before) and damage <= mini(60, before), message)


func _test_loading_ui() -> void:
	var page := _main.loading_page
	var navigation := _main.navigation_page
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var footer := _main.get_node("Footer") as MarginContainer
	var bar := page.get_node("%BottomBar") as ColorRect
	var grid := page.get_node("%SquareGrid") as Control
	var background := page.get_node("Reveal/Content/Background") as ColorRect
	var animation := page.get_node("%LoadingAnimation") as TextureRect
	var tip := page.get_node("%TipLabel") as Label
	var mask := _main.get_node("%PageMask") as GuiPageMask
	var mask_alpha := mask.color.a
	var graphical := DisplayServer.get_name() != "headless"
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_main._open_demo("loading")
	_check(_main.is_transitioning() and navigation.visible and not page.visible and root.gui_get_focus_owner() == null, "loading UI entry fades the navigation out before revealing the page")
	_check(is_equal_approx(mask.color.a, mask_alpha), "entering the loading UI starts fading the shared mask instead of hiding it at once")
	while not page.visible:
		await process_frame
	var early_progress: float = page._reveal_material.get_shader_parameter(&"progress")
	_check(not navigation.visible and early_progress < 0.5 and page._tip_elapsed < 1.0 and page._frame_elapsed < 1.0, "loading UI begins its halftone reveal with fresh timers after the navigation has faded out")
	page._reveal_tween.pause()
	page._set_reveal(0.5)
	var hint_middle := footer.position
	var hint_rest_y := float(root.size.y) + GuiDemoShell.HINT_TOP - page.hint_lift()
	_check(hint.visible and hint.get_node("Items").get_child_count() == 1 and footer.position.y > hint_rest_y and is_equal_approx(footer.modulate.a, 0.5), "loading return hint slides in above the bottom bar with the halftone reveal")
	page._set_reveal(0.75)
	_check(footer.position.y < hint_middle.y and footer.position.y > hint_rest_y and is_equal_approx(footer.modulate.a, 0.75), "loading hint moves upward as the longer page reveal advances")
	page._set_reveal(0.5)
	await _settle()
	if graphical:
		var half_image := root.get_texture().get_image()
		_check(_is_color(half_image.get_pixel(10, 10), background.color) and _is_checkerboard(half_image.get_pixel(1270, 710)), "halftone reveal covers the top-left corner before the bottom-right corner")
	await _capture("loading-entering", false, false)
	page._reveal_tween.play()
	await _wait_for_modals()
	await _settle()
	_check(is_equal_approx(page._reveal_material.get_shader_parameter(&"progress"), 1.0) and not _main.is_transitioning(), "halftone reveal completes with the page fully visible")
	_check(is_equal_approx(mask.color.a, 0.0), "loading UI fades the shared background mask out")
	_check(root.gui_get_focus_owner() == null and hint.get_node("Items").get_child_count() == 1 and hint.get_node("Items/BackHint/Text").text == "Esc 返回导航", "loading UI keeps keyboard focus free and shows only its return hint")
	_check(hint.get_global_rect().position.x == 48.0 and hint.get_global_rect().end.y <= bar.global_position.y, "return hint sits above the bottom bar")
	_check(is_equal_approx(footer.position.y, hint_rest_y) and is_equal_approx(footer.modulate.a, 1.0), "loading reveal restores the lifted hint position and opacity")
	_check(bar.get_global_rect().end.is_equal_approx(page.get_global_rect().end) and bar.size.y == 84.0 and grid.get_global_rect().end.y == bar.global_position.y, "bottom bar anchors the page bottom below the square grid")
	_check(tip.global_position.x == 48.0 and tip.get_global_rect().end.x <= animation.global_position.x and animation.get_global_rect().end.x == page.size.x - 48.0, "tip sits at the bottom-left and the loading animation at the bottom-right")
	_check(bar.get_global_rect().has_point(tip.get_global_rect().get_center()) and bar.get_global_rect().has_point(animation.get_global_rect().get_center()) and animation.size.is_equal_approx(animation.texture.get_size()), "tip and loading animation share the bottom bar")
	_check(GuiSquareGrid.LINE_COLOR.r > background.color.r and bar.color.r > background.color.r and bar.color.r < 0.5, "square lines are lighter than the background and the bottom bar is gray")
	if graphical:
		var image := root.get_texture().get_image()
		var center := Vector2i(grid.get_global_rect().get_center())
		var cell := int(GuiSquareGrid.CELL_SIZE)
		_check(_is_color(image.get_pixel(center.x, center.y + cell / 2), GuiSquareGrid.LINE_COLOR) and _is_color(image.get_pixel(center.x + cell / 2, center.y), GuiSquareGrid.LINE_COLOR) and _is_color(image.get_pixel(center.x + cell / 2, center.y + cell / 2), background.color), "square grid draws evenly spaced horizontal and vertical lines around its center")
		_check(_is_color(image.get_pixel(640, 700), bar.color), "bottom bar fills the lower strip")
	await _capture("loading-ui", true, false)
	var next_frame := (int(page._frame_elapsed / GuiLoadingPage.FRAME_INTERVAL) + 3) % GuiLoadingPage.FRAMES.size()
	page._process(GuiLoadingPage.FRAME_INTERVAL * 3.0 + 0.001)
	_check(page.frame_index == next_frame and animation.texture == GuiLoadingPage.FRAMES[next_frame], "loading animation steps through its frames")
	page._process(GuiLoadingPage.TIP_INTERVAL - page._tip_elapsed - 0.1)
	_check(page.tip_index == 0 and tip.text == GuiLoadingPage.TIPS[0], "tip stays for its first six seconds")
	page._process(0.2)
	_check(page.tip_index == 1 and tip.text == GuiLoadingPage.TIPS[1], "tip advances to the next entry after six seconds")
	page._process(GuiLoadingPage.TIP_INTERVAL)
	page._process(GuiLoadingPage.TIP_INTERVAL)
	_check(page.tip_index == 0 and tip.text == GuiLoadingPage.TIPS[0], "tip cycles back to the first entry")
	_main._show_navigation()
	_check(_main.is_transitioning() and page.visible and page._reveal_tween != null, "leaving the loading UI plays its halftone exit")
	page._reveal_tween.pause()
	page._set_reveal(0.5)
	_check(footer.position.is_equal_approx(hint_middle) and is_equal_approx(footer.modulate.a, 0.5), "loading return hint exits downward using the same halfway position")
	page._set_reveal(0.75)
	_check(footer.position.y > hint_middle.y and is_equal_approx(footer.modulate.a, 0.25), "loading hint moves downward as the halftone exit advances")
	page._set_reveal(0.5)
	await _settle()
	if graphical:
		var leaving_image := root.get_texture().get_image()
		_check(_is_checkerboard(leaving_image.get_pixel(10, 10)) and _is_color(leaving_image.get_pixel(1270, 710), bar.color), "halftone exit clears the top-left corner before the bottom-right corner")
	await _capture("loading-leaving", false, false)
	page._reveal_tween.play()
	await _wait_for_modals()
	await _settle()
	_check(navigation.visible and not page.visible and root.gui_get_focus_owner() == navigation.loading_button and not page.is_processing(), "Escape returns to the loading UI navigation entry and stops the hidden page")
	_check(hint.get_node("Items").get_child_count() == 4 and is_equal_approx(footer.position.y, float(root.size.y) + GuiDemoShell.HINT_TOP) and is_equal_approx(footer.modulate.a, 1.0), "returning from loading restores navigation hints without the bottom-bar lift")
	_check(is_equal_approx(mask.color.a, mask_alpha), "leaving the loading UI fades the shared background mask back in")
	var hidden_requests: Array[int] = [0]
	var count_request := func() -> void: hidden_requests[0] += 1
	page.exit_requested.connect(count_request)
	await _key(KEY_ESCAPE)
	_check(navigation.get_node("%QuitDialog").visible and hidden_requests[0] == 0, "hidden loading UI ignores Escape")
	await _key(KEY_ESCAPE)
	await _key(KEY_ENTER)
	_check(page.visible and page.tip_index == 0 and tip.text == GuiLoadingPage.TIPS[0], "Enter reopens the loading UI and restarts its tips")
	await _click(hint.get_node("Items/BackHint/Text"))
	_check(navigation.visible and not page.visible and hidden_requests[0] == 0, "clicking the return hint leaves the loading UI")
	page.exit_requested.disconnect(count_request)
	root.size = Vector2i(960, 540)
	await _settle()
	await _click(navigation.loading_button)
	_check(page.visible and tip.get_global_rect().end.x <= animation.global_position.x and animation.get_global_rect().end.x <= page.get_global_rect().end.x, "mouse opens the loading UI and the narrow window keeps tip and animation inside the bottom bar")
	await _capture("loading-ui-960", true, false)
	await _key(KEY_ESCAPE)
	root.size = Vector2i(1280, 720)
	await _settle()
	_main._last_demo_id = "settings"
	await _key(KEY_UP)
	await _key(KEY_UP)
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_check(navigation.visible and root.gui_get_focus_owner() == navigation.settings_button, "loading tests restore the default navigation selection")


func _test_map_select() -> void:
	var navigation := _main.navigation_page
	var page := _main.map_page
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var footer := _main.get_node("Footer") as MarginContainer
	var hint_origin := footer.position
	var title := page.get_node("%Title") as Label
	var maps := page.get_node("%Maps") as Control
	var title_origin := title.position
	var maps_origin := maps.position
	var count := maps.get_child_count()
	var first := maps.get_child(0) as Button
	var second := maps.get_child(1) as Button
	var right_side := maps.get_child(2) as Button
	var last := maps.get_child(count - 1) as Button
	await _click(navigation.map_button)
	_check(page.visible and not navigation.visible and not _main.settings_page.visible, "map selection entry opens the new demo")
	_check(count >= 2 and title.text == "选择地图" and title.get_global_rect().end.y <= maps.global_position.y, "title sits directly above the map row")
	_check(root.gui_get_focus_owner() == first and page.selected_index == 0, "map selection starts on the first map with keyboard focus")
	await _settle_maps()
	_test_map_layout(maps)
	var colors: Dictionary = {}
	for index: int in range(count):
		colors[(maps.get_child(index).get_node("Preview") as ColorRect).color] = true
	_check(colors.size() == count, "every map shows its own solid color")
	_check(is_equal_approx(first.get_node("Preview").modulate.a, 1.0) and is_equal_approx(second.get_node("Preview").modulate.a, GuiMapSelectPage.UNSELECTED_ALPHA), "only the selected map keeps its full color")
	_check(first.has_node("SelectionGlow/WhiteLight") and (first.get_node("SelectionGlow") as GuiButtonGlow)._active and not (second.get_node("SelectionGlow") as GuiButtonGlow)._active, "only the focused map plays the selection glow")
	await _key(KEY_RIGHT, false, false)
	_check(root.gui_get_focus_owner() == second and page.selected_index == 1 and is_equal_approx(second.get_node("Preview").modulate.a, 1.0) and is_equal_approx(first.get_node("Preview").modulate.a, GuiMapSelectPage.UNSELECTED_ALPHA), "Right selects the next map")
	_check(second.z_index == 1 and second.size.x < maps.size.x * GuiMapSelectPage.CENTER_WIDTH_RATIO and page._tween != null and page._tween.is_running(), "the next map starts sliding and growing towards the middle")
	await _settle_maps()
	_test_map_layout(maps)
	await _capture("map-select")
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	_check(root.gui_get_focus_owner() == last and page.selected_index == count - 1, "Left selects the previous map and wraps around")
	await _key(KEY_RIGHT)
	_check(root.gui_get_focus_owner() == first and page.selected_index == 0, "Right wraps back to the first map")
	await _settle_maps()
	_test_map_layout(maps)
	_check(hint.get_node("Items").get_child_count() == 2 and hint.get_node("Items/MapHint/Text").text == "选择地图" and hint.get_node("Items/BackHint/Text").text == "Esc 返回导航", "map selection shows its arrow hints with the return hint")
	_check(hint.get_node("Items/MapHint/Icons/LeftButton").icon.resource_path == "res://assets/ui/godot/arrow_left.png" and hint.get_node("Items/MapHint/Icons/RightButton").icon.resource_path == "res://assets/ui/godot/arrow_right.png", "map hints use the Godot default arrow icons")
	await _click(hint.get_node("Items/MapHint/Icons/LeftButton"))
	_check(page.selected_index == count - 1 and root.gui_get_focus_owner() == last, "clickable left hint selects the previous map without taking focus")
	await _click(hint.get_node("Items/MapHint/Text"))
	_check(page.selected_index == 0 and root.gui_get_focus_owner() == first, "clickable hint text selects the next map")
	await _settle_maps()
	var second_rect := second.get_global_rect()
	await _click_at(Vector2(second_rect.end.x - second_rect.size.x * 0.25, second_rect.get_center().y))
	_check(page.selected_index == 1 and root.gui_get_focus_owner() == second, "mouse click on the visible half of a side thumbnail selects it")
	await _key(KEY_ESCAPE, false, false)
	_check(_main.is_transitioning() and page.visible and not navigation.visible and root.gui_get_focus_owner() == null and _main.get_node("%TransitionBlocker").visible, "leaving map selection starts its exit before revealing navigation")
	var exit_first_position := first.position
	var exit_second_position := second.position
	var exit_right_position := right_side.position
	page.transition._player.pause()
	page.transition._player.seek(0.12, true)
	_check(title.position.y < title_origin.y and is_equal_approx(title.modulate.a, 0.5), "map title exits upward while fading during exit")
	_check(maps.scale.x > 1.0 and maps.scale.x < GuiMapSelectPage.EXIT_SCALE and is_equal_approx(maps.modulate.a, 0.5), "the map selection group zooms out as a whole while fading during exit")
	_check(first.position.is_equal_approx(exit_first_position) and second.position.is_equal_approx(exit_second_position) and right_side.position.is_equal_approx(exit_right_position), "map thumbnails keep their layout slots inside the exiting group")
	_check(first.scale.is_equal_approx(Vector2.ONE) and second.scale.is_equal_approx(Vector2.ONE) and right_side.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(first.modulate.a, 1.0) and is_equal_approx(second.modulate.a, 1.0) and is_equal_approx(right_side.modulate.a, 1.0), "map thumbnails have no separate fade or slide animation during exit")
	_check(not last.visible, "the folded map stays hidden during page exit")
	_check(hint.visible and hint.get_node("Items").get_child_count() == 2 and footer.position.y > hint_origin.y and is_equal_approx(footer.modulate.a, 0.5), "map selection hints slide down with the outgoing page")
	await _key(KEY_LEFT, false, false)
	_check(page.selected_index == 1, "leaving map selection blocks arrow input during exit")
	await _capture("map-select-exit-middle", false)
	page.transition._player.play(&"slide")
	page.transition._player.seek(page.transition.duration - 0.02, true)
	await _wait_for_modals()
	await _settle()
	_check(navigation.visible and not page.visible and root.gui_get_focus_owner() == navigation.map_button, "Escape returns to the map selection navigation entry")
	await _key(KEY_RIGHT)
	_check(page.selected_index == 1, "hidden map page ignores arrow keys")
	await _key(KEY_ENTER, false, false)
	_check(_main.is_transitioning() and navigation.visible and not page.visible and root.gui_get_focus_owner() == null, "reopening map selection plays the navigation exit first")
	navigation.transition._player.pause()
	navigation.transition._player.seek(0.12, true)
	_check(hint.visible and hint.get_node("Items").get_child_count() == 4 and footer.position.y > hint_origin.y, "navigation hints slide out before the map page enters")
	navigation.transition._player.play(&"slide")
	navigation.transition._player.seek(navigation.transition.duration - 0.02, true)
	while not page.transition.is_transitioning():
		await process_frame
	page.transition._player.pause()
	page.transition._player.seek(0.12, true)
	_check(page.visible and page.selected_index == 0 and root.gui_get_focus_owner() == null and _main.get_node("%TransitionBlocker").visible, "map selection reopens without taking focus during entry")
	_check(title.position.y < title_origin.y and is_equal_approx(title.modulate.a, 0.5), "map title slides in from above while fading")
	_check(maps.scale.x < 1.0 and maps.scale.x > GuiMapSelectPage.ENTER_SCALE and is_equal_approx(maps.modulate.a, 0.5), "the centered thumbnail group zooms in while fading during entry")
	_check(first.scale.is_equal_approx(Vector2.ONE) and second.scale.is_equal_approx(Vector2.ONE), "map thumbnails keep their layout scale while the group zooms")
	_check(hint.visible and hint.get_node("Items").get_child_count() == 2 and hint.get_node("Items/MapHint/Text").text == "选择地图" and footer.position.y > hint_origin.y and is_equal_approx(footer.modulate.a, 0.5), "map selection hints replace navigation hints and slide up with the entry")
	await _key(KEY_RIGHT, false, false)
	_check(page.selected_index == 0, "incoming map selection ignores arrow input during entry")
	await _capture("map-select-entry-middle", false)
	page.transition._player.play_backwards(&"slide")
	page.transition._player.seek(0.02, true)
	await _wait_for_modals()
	await _settle()
	_check(page.visible and page.selected_index == 0 and root.gui_get_focus_owner() == first, "reopening the page resets the selection and restores focus after entry")
	_check(title.position.is_equal_approx(title_origin) and maps.position.is_equal_approx(maps_origin) and maps.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(maps.modulate.a, 1.0), "map selection regions return to their layout slots")
	root.size = Vector2i(960, 540)
	await _settle_maps()
	_test_map_layout(maps)
	await _capture("map-select-960")
	root.size = Vector2i(1280, 720)
	await _settle()
	await _key(KEY_ESCAPE)
	_main._last_demo_id = "settings"
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_UP)
	await create_timer(GuiNavigationPage.MOVE_DURATION + 0.04).timeout
	_check(navigation.visible and root.gui_get_focus_owner() == navigation.settings_button, "map tests restore the default navigation selection")


func _settle_maps() -> void:
	await create_timer(GuiMapSelectPage.MOVE_DURATION + 0.04).timeout
	await _settle()


func _test_map_layout(maps: Control) -> void:
	var page := _main.map_page
	var title := page.get_node("%Title") as Label
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var page_rect := page.get_global_rect()
	var count := maps.get_child_count()
	var selected := maps.get_child(page.selected_index) as Button
	var center := selected.get_global_rect()
	_check(selected.visible and center.get_center().is_equal_approx(maps.get_global_rect().get_center()), "the selected map is the large block in the middle")
	var previous := wrapi(page.selected_index - 1, 0, count)
	var next := wrapi(page.selected_index + 1, 0, count)
	for index: int in range(count):
		var button := maps.get_child(index) as Button
		var rect := button.get_global_rect()
		if index != page.selected_index and index != previous and index != next:
			_check(not button.visible and is_zero_approx(button.modulate.a), "map %d folds away behind the row" % (index + 1))
			continue
		_check(button.visible and is_equal_approx(button.modulate.a, 1.0), "map %d is fully shown" % (index + 1))
		_check(rect.position.x >= page_rect.position.x and rect.end.x <= page_rect.end.x and rect.end.y <= hint.get_global_rect().position.y, "map %d stays inside the page above the hints" % (index + 1))
		if index == page.selected_index:
			continue
		var edge := center.position.x if index == previous else center.end.x
		_check(rect.size.x < center.size.x and rect.size.y < center.size.y and button.z_index < selected.z_index, "map %d is a smaller thumbnail behind the middle block" % (index + 1))
		_check(is_equal_approx(rect.get_center().x, edge) and is_equal_approx(rect.get_center().y, center.get_center().y), "map %d is half buried behind the middle block" % (index + 1))
	_check(is_equal_approx(title.get_global_rect().position.y, page_rect.position.y + 32.0) and title.get_global_rect().end.y <= maps.global_position.y, "title sits at the top of the page above the map row")


func _is_color(pixel: Color, expected: Color) -> bool:
	return absf(pixel.r - expected.r) < 0.01 and absf(pixel.g - expected.g) < 0.01 and absf(pixel.b - expected.b) < 0.01


func _is_checkerboard(pixel: Color) -> bool:
	return pixel.r < 0.03 or pixel.r > 0.97


func _test_battle_damage_feedback() -> void:
	var page := _main.battle_page
	var health_1p := page.get_node("%Health1P") as GuiBattleGauge
	var health_2p := page.get_node("%Health2P") as GuiBattleGauge
	var original_size := health_1p.size
	var original_position := health_1p.position
	await _key(KEY_A, false, false)
	var first_ratio := float(page.health[0]) / 1000
	_check_hit_damage(1000, page.health[0], "loss feedback uses the rolled hit damage")
	_check(health_1p._loss_slices.size() == 1 and is_equal_approx(health_1p.ratio, first_ratio), "each hit creates a separate loss fragment and updates solid health immediately")
	var loss_color := health_1p.get_theme_color("loss_color", "BattleGauge")
	_check(loss_color.r > loss_color.g * 3 and loss_color.r > loss_color.b * 3, "lost health uses the shared red foreground color")
	var slice := health_1p._loss_slices[0]
	var initial_rect := health_1p._get_loss_rect(slice)
	_check(is_equal_approx(initial_rect.get_center().y, health_1p.size.y * 0.5) and initial_rect.position.x > health_1p.size.x * 0.7 and initial_rect.size.x < health_1p.size.x * 0.2, "1P loss fragment covers only the lost health and starts at the bar's vertical center")
	await create_timer(0.10).timeout
	var grown_rect := health_1p._get_loss_rect(slice)
	var grown_alpha := health_1p._get_loss_alpha(slice)
	_check(grown_rect.size.y > initial_rect.size.y and grown_rect.get_center().is_equal_approx(initial_rect.get_center()) and is_equal_approx(grown_rect.size.x, initial_rect.size.x), "lost health expands vertically from its center without widening or moving")
	_check(grown_alpha > 0 and grown_alpha < 1, "loss height growth and fading start together")
	_check(health_1p.size == original_size and health_1p.position == original_position, "loss growth never changes the health bar's layout within the shaking HUD")
	await _capture("battle-loss-growing")
	await create_timer(0.11).timeout
	_check(health_1p._get_loss_alpha(slice) > 0 and health_1p._get_loss_alpha(slice) < grown_alpha and health_1p._get_loss_rect(slice).size.y > grown_rect.size.y, "loss fragment keeps growing while fading out")
	await _capture("battle-loss-fading")
	await create_timer(0.10).timeout
	_check(health_1p._loss_slices.is_empty() and is_equal_approx(health_1p.ratio, first_ratio), "loss fragment disappears while actual health stays reduced")
	_check(is_equal_approx(health_1p.trail_ratio, 1.0) and is_equal_approx(health_1p._trail_alpha, 1.0), "translucent health remains intact during the quiet window")
	await _capture("battle-trail-held")
	await _key(KEY_A, false, false)
	await create_timer(0.04).timeout
	await _key(KEY_A, false, false)
	_check(health_1p._loss_slices.size() == 2 and is_equal_approx(health_1p.ratio, float(page.health[0]) / 1000), "rapid hits keep independent fragments instead of replacing the previous effect")
	var older_rect := health_1p._get_loss_rect(health_1p._loss_slices[0])
	var newer_rect := health_1p._get_loss_rect(health_1p._loss_slices[1])
	_check(newer_rect.end.x <= older_rect.position.x + 0.01, "consecutive loss fragments retain their separate health ranges")
	await create_timer(0.31).timeout
	await _key(KEY_D, false, false)
	var mirrored_rect := health_2p._get_loss_rect(health_2p._loss_slices[0])
	_check(mirrored_rect.end.x < health_2p.size.x * 0.3 and is_equal_approx(mirrored_rect.get_center().y, health_2p.size.y * 0.5), "2P loss growth mirrors horizontally while keeping the same vertical center")
	await _capture("battle-loss-2p")
	await _key(KEY_A, false, false)
	await _key(KEY_F, false, false)
	health_1p.set_ratio(health_1p.ratio)
	await create_timer(GuiBattleGauge.TRAIL_IDLE_DELAY - 0.25).timeout
	_check(is_equal_approx(health_1p.trail_ratio, 1.0) and is_equal_approx(health_1p._trail_alpha, 1.0), "new hits restart the full quiet window")
	await create_timer(0.35).timeout
	_check(health_1p.trail_ratio < 1.0 and health_1p.trail_ratio > health_1p.ratio and health_1p._trail_alpha < 1.0, "trail begins shrinking and fading after the quiet window without a new hit")
	_check(is_equal_approx(health_2p.trail_ratio, 1.0) and is_equal_approx(health_2p._trail_alpha, 1.0), "other-player hits, supers and unchanged health never restart 1P's timer")
	await _capture("battle-trail-shrinking")
	await create_timer(GuiBattleGauge.TRAIL_FADE_DURATION + 0.05).timeout
	_check(is_equal_approx(health_1p.trail_ratio, health_1p.ratio) and is_zero_approx(health_1p._trail_alpha), "translucent health shrinks to actual health and disappears")
	await _key(KEY_R, false, false)
	await _key(KEY_A, false, false)
	await _key(KEY_R, false, false)
	await create_timer(1.10).timeout
	_check(health_1p._loss_slices.is_empty() and is_equal_approx(health_1p.ratio, 1.0) and is_zero_approx(health_1p._trail_alpha), "reset cancels pending loss fragments and delayed trail callbacks")
	await _key(KEY_D, false, false)
	await _key(KEY_ESCAPE)
	_check(not page.visible and health_2p._loss_slices.is_empty() and is_zero_approx(health_2p._trail_alpha) and not health_2p.is_processing(), "leaving battle clears damage effects and stops their updates")
	await _click(_main.navigation_page.battle_button)


func _test_battle_hit_shake() -> void:
	var page := _main.battle_page
	var huds: Array[Control] = [page.get_node("%HealthHUD1P"), page.get_node("%HealthHUD2P")]
	for player: int in range(2):
		await _key(KEY_R)
		var fixed_parts: Array[Control] = [huds[1 - player], page.get_node("%TimerPanel"), page.get_node("%Energy1P"), page.get_node("%Energy2P")]
		var fixed_origins: Array[Vector2] = []
		for part: Control in fixed_parts:
			fixed_origins.append(part.global_position)
		var hit_key := KEY_A if player == 0 else KEY_D
		await _key(hit_key, false, false)
		var tween := page._health_shake_tweens[player]
		tween.pause()
		await _settle()
		var parts: Array[Control] = [huds[player].get_node("Info"), page._health_gauges[player], page._round_markers[player]]
		var origins: Array[Vector2] = []
		for part: Control in parts:
			origins.append(part.global_position)
		var hud_origin := huds[player].global_position
		tween.custom_step(0.02)
		await _settle()
		var offset := huds[player].global_position - hud_origin
		_check(offset.x > 0 and offset.x <= 3.0 and is_zero_approx(offset.y), "a hit starts a small horizontal shake for the damaged player's HUD")
		for index: int in range(parts.size()):
			_check(parts[index].global_position.is_equal_approx(origins[index] + offset), "health, player information and round markers move together")
		for index: int in range(fixed_parts.size()):
			_check(fixed_parts[index].global_position.is_equal_approx(fixed_origins[index]), "a hit leaves the opponent, timer and energy bars in place")
		await _capture("battle-hit-shake-%dp" % (player + 1))
		tween.custom_step(0.02)
		await _settle()
		_check(huds[player].position.x < 0, "the hit shake swings back in the opposite direction")
		if player == 1:
			var shake_offset := huds[player].position.x
			root.size = Vector2i(960, 540)
			await _settle()
			_check(is_equal_approx(huds[player].position.x, shake_offset), "resizing preserves the shake without moving the HUD's layout slot")
			_test_battle_layout()
			await _capture("battle-hit-shake-960")
			root.size = Vector2i(1280, 720)
			await _settle()
		await _key(hit_key, false, false)
		_check(not tween.is_valid() and page._health_shake_tweens[player] != tween and is_zero_approx(huds[player].position.x), "another hit restarts the shake without accumulating position offsets")
		await create_timer(0.16).timeout
		_check(is_zero_approx(huds[player].position.x) and is_zero_approx(huds[1 - player].position.x) and not page._health_shake_tweens[player].is_running(), "the faster shake automatically returns the HUD within 0.16 seconds")
	await _key(KEY_R)


func _test_battle_low_health() -> void:
	var page := _main.battle_page
	var health_1p := page.get_node("%Health1P") as GuiBattleGauge
	var health_2p := page.get_node("%Health2P") as GuiBattleGauge
	health_2p._warning_rng.seed = 1729
	page.health = [200, 199]
	page._refresh_hud(false)
	var first_color := health_2p._get_fill_color()
	health_2p._process(0.01)
	_check(health_2p._get_fill_color().is_equal_approx(first_color), "low-health brightness stays fixed between flashes without interpolation")
	await _settle()
	var normal_color := health_1p.get_theme_color("fill_color", "BattleGauge")
	_check(health_1p._get_fill_color().is_equal_approx(normal_color) and not health_1p.is_processing(), "exactly 20 percent health keeps its normal color without blinking")
	var red_color := health_2p._get_fill_color()
	_check(red_color.r > red_color.g * 3 and red_color.r > red_color.b * 3 and health_2p.is_processing(), "health below 20 percent is red and starts a warning pulse")
	await _capture("battle-low-health-threshold")
	var lowest_alpha := 1.0
	var highest_alpha := 0.0
	var captured_pulse := false
	var warning_changes := 0
	var dim_levels: Dictionary = {}
	var previous_alpha := health_2p._get_fill_color().a
	var abrupt_levels_only := true
	var deadline := Time.get_ticks_msec() + 1100
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var color := health_2p._get_fill_color()
		lowest_alpha = minf(lowest_alpha, color.a)
		highest_alpha = maxf(highest_alpha, color.a)
		abrupt_levels_only = abrupt_levels_only and (is_equal_approx(color.a, 1.0) or (color.a >= 0.72 and color.a <= 0.86))
		if not is_equal_approx(color.a, previous_alpha):
			warning_changes += 1
			previous_alpha = color.a
			if color.a < 1.0:
				dim_levels[color.a] = true
		if not captured_pulse and color.a < 0.8:
			captured_pulse = true
			await _capture("battle-low-health-pulse")
	_check(highest_alpha - lowest_alpha > 0.15 and lowest_alpha >= 0.72 and highest_alpha <= 1.0, "low health blinks lightly without disappearing")
	_check(warning_changes >= 6 and dim_levels.size() >= 3 and abrupt_levels_only, "red health flashes frequently with random brightness and instant changes")
	_check(health_2p._loss_slices.is_empty() and health_2p.is_processing() and page.health == [200, 199], "the low-health pulse continues between hits without changing health")
	await _key(KEY_A)
	_check(health_1p._has_low_health() and health_1p._get_fill_color().r > health_1p._get_fill_color().g * 3 and page.health[1] == 199, "a hit that crosses below 20 percent immediately turns only that health bar red")
	await create_timer(GuiBattleGauge.LOSS_DURATION + 0.06).timeout
	_check(health_1p._loss_slices.is_empty() and health_1p.is_processing(), "the low-health pulse continues after the red loss animation finishes")
	await _capture("battle-low-health-both")
	root.size = Vector2i(960, 540)
	await _settle()
	_test_battle_layout()
	await _capture("battle-low-health-960")
	root.size = Vector2i(1280, 720)
	page.health[0] = 200
	page._refresh_hud(false)
	_check(health_1p._get_fill_color().is_equal_approx(normal_color) and not health_1p.is_processing() and health_2p.is_processing(), "recovering to 20 percent stops the warning only for that player")
	page.health[1] = 0
	page._refresh_hud(false)
	_check(not health_2p._has_low_health() and not health_2p.is_processing(), "an empty health bar stops pulsing")
	var energy_1p := page.get_node("%Energy1P") as GuiBattleGauge
	energy_1p.set_ratio(0.1, false)
	_check(energy_1p._get_fill_color().is_equal_approx(normal_color) and not energy_1p.is_processing(), "low energy does not use the health warning")
	await _key(KEY_R)
	_check(not health_1p.is_processing() and not health_2p.is_processing() and health_2p._get_fill_color().is_equal_approx(normal_color), "reset restores normal health colors and stops warning pulses")
	page.health[1] = 199
	page._refresh_hud(false)
	await _key(KEY_D, false, false)
	await _key(KEY_ESCAPE)
	_check(not page.visible and not health_2p.is_processing() and is_zero_approx(health_2p._warning_time_left) and is_equal_approx(health_2p._warning_alpha, 1.0) and health_2p._loss_slices.is_empty() and is_zero_approx(page._health_huds[1].position.x) and page._health_shake_tweens[1] == null, "leaving battle clears the low-health pulse, damage animation and HUD shake")
	await _click(_main.navigation_page.battle_button)
	_check(page.health == [1000, 1000] and health_2p._get_fill_color().is_equal_approx(normal_color), "reopening battle restores full, normally colored health")


func _test_battle_combo() -> void:
	var page := _main.battle_page
	var left := page.get_node("%Combo1P") as GuiBattleCombo
	var right := page.get_node("%Combo2P") as GuiBattleCombo
	var events: Array[Vector3i] = []
	var record := func(attacker: int, hits: int, damage: int) -> void:
		events.append(Vector3i(attacker, hits, damage))
	page.combo_updated.connect(record)
	page.set_process(false)
	await _key(KEY_A, false, false)
	_check(page.combo_attacker == 1 and page.combo_hits == 1 and page.combo_damage == 1000 - page.health[0] and events[-1] == Vector3i(1, 1, page.combo_damage), "real 1P damage starts a combo event for the attacking 2P")
	_check(not left._content.visible and not right._content.visible, "a single hit does not display combo feedback")
	await _key(KEY_A, false, false)
	_check(right._content.visible and not left._content.visible and right._count_text.text == "2" and right._damage_text.text == str(1000 - page.health[0]), "two hits display the attacker's combo count and actual cumulative damage")
	await create_timer(GuiBattleCombo.POP_DURATION + 0.04).timeout
	_test_battle_combo_layout()
	_check(right._content.scale.is_equal_approx(Vector2.ONE), "combo emphasis returns to its resting scale")
	await _capture("battle-combo-2p")
	page._process(0.30)
	var deadline := page._combo_time_left
	await _key(KEY_F, false, false)
	_check(is_equal_approx(page._combo_time_left, deadline) and page.combo_hits == 2, "supers neither add combo hits nor extend their window")
	await _key(KEY_A, false, false)
	_check(page.combo_hits == 3 and page.combo_damage == 1000 - page.health[0] and is_equal_approx(page._combo_time_left, GuiBattlePage.COMBO_WINDOW), "another real hit updates damage and restarts the full combo window")
	await create_timer(GuiBattleCombo.POP_DURATION + 0.04).timeout
	await _capture("battle-combo-with-super")
	page._process(GuiBattlePage.COMBO_WINDOW - 0.01)
	_check(right._content.visible and page.combo_hits == 3, "combo feedback remains active before its quiet-window deadline")
	page._process(0.02)
	_check(page.combo_attacker == -1 and page.combo_hits == 0 and page.combo_damage == 0, "a quiet combo window ends the active combo state")
	await create_timer(0.09).timeout
	_check(right._content.visible and right._content.modulate.a > 0 and right._content.modulate.a < 1, "finished combo feedback fades its final count")
	await create_timer(GuiBattleCombo.FADE_DURATION).timeout
	_check(not right._content.visible and right.hits == 0, "expired combo feedback clears after fading")
	await _key(KEY_A, false, false)
	_check(page.combo_hits == 1 and not right._content.visible, "the first hit after a timeout starts a fresh, hidden combo")
	await _key(KEY_A, false, false)
	await _key(KEY_D, false, false)
	_check(page.combo_attacker == 0 and page.combo_hits == 1 and not left._content.visible, "a counter-hit ends the old combo and starts the other attacker's first hit")
	await _key(KEY_D, false, false)
	await create_timer(GuiBattleCombo.FADE_DURATION + 0.04).timeout
	_check(left._content.visible and not right._content.visible and left.hits == 2 and left.damage == 1000 - page.health[1], "the opposite side displays its own fresh combo without carrying over damage")
	await _capture("battle-combo-1p")
	var hint := _main.get_node("%InputHint") as GuiInputHint
	await _click(hint.get_node("Items/Hit2PHint/Icons/KeyboardButton"))
	_check(left.hits == 3 and left.damage == 1000 - page.health[1] and root.gui_get_focus_owner() == page, "clickable hit hints update combo feedback without taking focus")
	root.size = Vector2i(960, 540)
	await create_timer(GuiBattleCombo.POP_DURATION + 0.04).timeout
	_test_battle_layout()
	_test_battle_combo_layout()
	await _capture("battle-combo-960")
	root.size = Vector2i(1280, 720)
	await _settle()
	page._process(GuiBattlePage.COMBO_WINDOW + 0.01)
	var before_restart: int = page.health[1]
	await _key(KEY_D, false, false)
	await _key(KEY_D, false, false)
	await create_timer(GuiBattleCombo.FADE_DURATION + 0.04).timeout
	_check(left._content.visible and left.hits == 2 and left.damage == before_restart - page.health[1], "a new combo cancels old fade callbacks and preserves its new count")
	var before_ko_damage := page.combo_damage
	page.health[1] = 1
	page._refresh_hud(false)
	await _key(KEY_D, false, false)
	_check(page.round_over and page.combo_hits == 3 and page.combo_damage == before_ko_damage + 1 and left.damage == page.combo_damage and events[-1] == Vector3i(0, 3, page.combo_damage), "the KO hit adds only remaining health to the final combo event")
	await create_timer(GuiBattleCombo.POP_DURATION + 0.04).timeout
	await _capture("battle-combo-ko")
	var event_count := events.size()
	await _key(KEY_D, false, false)
	await _key(KEY_G, false, false)
	_check(events.size() == event_count and page.combo_hits == 3, "finished rounds cannot add combo events")
	page._process(GuiBattlePage.COMBO_WINDOW + 0.01)
	await create_timer(GuiBattleCombo.FADE_DURATION + 0.04).timeout
	_check(not left._content.visible and page.get_node("%Announcement").visible, "combo feedback expires after KO while the round announcement stays visible")
	page.reset_demo()
	await _key(KEY_D, false, false)
	await _key(KEY_D, false, false)
	await _key(KEY_R, false, false)
	await create_timer(GuiBattleCombo.FADE_DURATION + 0.04).timeout
	for display: GuiBattleCombo in [left, right]:
		_check(not display._content.visible and display.hits == 0 and display.damage == 0 and display._feedback_tween == null and display._content.scale.is_equal_approx(Vector2.ONE), "reset cancels combo animations and clears each display")
	_check(page.combo_attacker == -1 and page.combo_hits == 0 and page.combo_damage == 0, "reset clears the combo event state")
	await _key(KEY_D, false, false)
	await _key(KEY_D, false, false)
	await _key(KEY_ESCAPE)
	_check(not page.visible and not left._content.visible and left._feedback_tween == null and page.combo_attacker == -1, "leaving battle clears active combo feedback immediately")
	await _key(KEY_A)
	await _key(KEY_D)
	_check(page.combo_attacker == -1 and not left._content.visible and not right._content.visible, "hidden battle input cannot recreate combo feedback")
	await _click(_main.navigation_page.battle_button)
	_check(page.health == [1000, 1000] and page.combo_attacker == -1 and not left._content.visible and not right._content.visible, "reopening battle starts with fresh health and no combo")
	page.combo_updated.disconnect(record)


func _test_battle_combo_layout() -> void:
	var page := _main.battle_page
	var left := page.get_node("%Combo1P") as GuiBattleCombo
	var right := page.get_node("%Combo2P") as GuiBattleCombo
	var left_rect := left.get_global_rect()
	var right_rect := right.get_global_rect()
	_check(not left.mirrored and right.mirrored and left_rect.size.is_equal_approx(right_rect.size) and is_equal_approx(left_rect.position.x, page.global_position.x + 48) and is_equal_approx(right_rect.end.x, page.get_global_rect().end.x - 48), "combo displays mirror at the viewport edges")
	_check(left_rect.position.y > page.get_node("%TopHUD").get_global_rect().end.y and left_rect.end.y < page.get_node("%BottomHUD").global_position.y and left_rect.end.x < page.get_global_rect().get_center().x and right_rect.position.x > page.get_global_rect().get_center().x, "combo displays leave health, energy and central announcements unobstructed")
	for display: GuiBattleCombo in [left, right]:
		var word := display.get_node("ComboContent/CountRow/HitsWord") as Label
		var damage_word := display.get_node("ComboContent/DamageRow/DamageWord") as Label
		_check(display.find_children("*", "PanelContainer", true, false).is_empty() and display.mouse_filter == Control.MOUSE_FILTER_IGNORE, "combo feedback has no background panel and ignores mouse input")
		_check(word.text == "HITS" and damage_word.text == "DAMAGE" and word.get_theme_font("font").resource_path == "res://assets/ui/fonts/battle_uppercase.fnt" and damage_word.get_theme_font("font") == word.get_theme_font("font") and word.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "combo English labels use the supplied bitmap alphabet with nearest filtering")


func _test_battle_layout() -> void:
	var page := _main.battle_page
	var health_1p := page.get_node("%Health1P") as GuiBattleGauge
	var health_2p := page.get_node("%Health2P") as GuiBattleGauge
	var timer := page.get_node("%TimerPanel") as PanelContainer
	var energy_1p := page.get_node("%Energy1P") as GuiBattleGauge
	var energy_2p := page.get_node("%Energy2P") as GuiBattleGauge
	_check(health_1p.get_global_rect().end.x < timer.global_position.x and health_2p.global_position.x > timer.get_global_rect().end.x, "classic health bars flank the centered round timer")
	_check(is_equal_approx(health_1p.size.x, health_2p.size.x) and not health_1p.mirrored and health_2p.mirrored, "health gauges have equal widths and mirror toward the screen edges")
	_check(is_equal_approx(timer.get_global_rect().get_center().x, page.get_global_rect().get_center().x), "battle timer remains centered")
	_check(energy_1p.segments == 3 and energy_2p.segments == 3 and not energy_1p.mirrored and energy_2p.mirrored, "classic energy gauges have three mirrored stocks")
	_check(energy_1p.global_position.y > page.size.y * 0.7 and energy_2p.get_global_rect().end.x <= page.get_global_rect().end.x - 47, "energy gauges fit at the bottom corners")
	_check(energy_1p.get_global_rect().end.y < _main.get_node("%InputHint").global_position.y, "battle energy gauges leave room for clickable input hints")
	_check(page.get_node("%TopHUD").get_global_rect().end.y < page.size.y * 0.3, "battle HUD leaves the middle of the screen empty")


func _test_selection_glow() -> void:
	var button := _main.navigation_page.settings_button
	_check(button.has_node("SelectionGlow/WhiteLight"), "navigation button has the shared white glow")
	button.release_focus()
	await _settle()
	var light := button.get_node("SelectionGlow/WhiteLight") as ColorRect
	_check(not light.visible, "unselected button stops the glow")
	button.grab_focus()
	await _settle()
	var glow := button.get_node("SelectionGlow") as GuiButtonGlow
	var start := light.modulate.a
	var start_time := glow._pulse.get_total_elapsed_time()
	await create_timer(GuiButtonGlow.HALF_CYCLE / 6.0).timeout
	var first := light.modulate.a
	var first_time := glow._pulse.get_total_elapsed_time()
	await create_timer(GuiButtonGlow.HALF_CYCLE / 6.0).timeout
	var second := light.modulate.a
	var second_time := glow._pulse.get_total_elapsed_time()
	_check(first > start and second > first, "white glow fades in")
	var first_speed := (first - start) / (first_time - start_time)
	var second_speed := (second - first) / (second_time - first_time)
	_check(absf(first_speed - second_speed) < 0.001, "white glow opacity changes linearly")
	await create_timer(GuiButtonGlow.HALF_CYCLE * 5.0 / 6.0).timeout
	var peak_side := light.modulate.a
	await create_timer(GuiButtonGlow.HALF_CYCLE / 6.0).timeout
	_check(light.modulate.a < peak_side, "white glow fades out after the peak")
	await create_timer(GuiButtonGlow.HALF_CYCLE * 5.0 / 6.0).timeout
	var loop_start := light.modulate.a
	await create_timer(GuiButtonGlow.HALF_CYCLE / 6.0).timeout
	_check(light.modulate.a > loop_start, "white glow repeats its cycle")


func _test_sidebar(expanded: bool) -> void:
	await create_timer(GuiSettingsPage.SIDEBAR_DURATION + 0.04).timeout
	await _settle()
	var page := _main.settings_page
	var description := page.get_node("%DescriptionSlot") as Control
	if expanded:
		_check(not description.visible and is_zero_approx(description.custom_minimum_size.x), "sidebar focus hides the description and restores list width")
	else:
		_check(description.visible and is_equal_approx(description.custom_minimum_size.x, GuiSettingsPage.DESCRIPTION_WIDTH), "collapsed sidebar inserts the description")
		_check(is_equal_approx(page.get_node("%DescriptionPanel").modulate.a, 1.0), "description finishes its fade in")
	for category: Dictionary in GuiSettingsStore.CATEGORIES:
		var button := page.get_node("%Categories/" + category.id.to_pascal_case() + "CategoryButton") as Button
		var label := button.get_node("CategoryLabel") as Label
		_check(button.icon != null and button.icon.resource_path.begins_with("res://assets/ui/godot/"), "%s uses a Godot default icon" % category.id)
		if expanded:
			_check(label.text == category.label and is_equal_approx(label.modulate.a, 1.0) and button.size.x >= 196, "%s expands with the entire sidebar" % category.id)
		else:
			_check(is_equal_approx(label.modulate.a, 0.0) and button.size.x <= 53, "%s collapses with the entire sidebar" % category.id)


func _test_switch() -> void:
	var page := _main.settings_page
	var toggle := page.get_setting_editor("vsync") as GuiSettingSwitch
	_check(toggle != null and toggle.toggle_mode and toggle.button_pressed and toggle.text == "开启", "display toggle uses an initially enabled switch")
	await _key(KEY_RIGHT)
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	_check(root.gui_get_focus_owner() == toggle, "keyboard reaches the switch")
	_test_description("vsync")
	await _key(KEY_ENTER)
	_check(not toggle.button_pressed and toggle.text == "关闭" and not page.draft.vsync and _main.settings_store.values.vsync, "Enter switches off and stages the value")
	await _test_sidebar(false)
	await _capture("switch-off")
	await _click(page.get_node("%ApplyButton"))
	var reloaded := GuiSettingsStore.new()
	reloaded.save_path = _config_path
	_check(not page.is_dirty() and reloaded.load_settings() == OK and not reloaded.values.vsync, "disabled switch state persists on apply")
	await _click(toggle)
	_check(toggle.button_pressed and toggle.text == "开启" and page.draft.vsync, "mouse switches on and updates its label")
	await _capture("switch-on")
	await _click(page.get_node("%ApplyButton"))
	_check(not page.is_dirty() and reloaded.load_settings() == OK and reloaded.values.vsync, "enabled switch state persists on apply")
	var category := page.get_node("%Categories/DisplayCategoryButton") as Button
	var toggle_glow := toggle.get_node("SelectionGlow") as GuiButtonGlow
	var category_glow := category.get_node("SelectionGlow") as GuiButtonGlow
	page.get_node("%ResetButton").grab_focus()
	await _settle()
	var active_opacity := (toggle.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color.a
	_check(active_opacity < (toggle.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a, "activation uses a different static brightness")
	_check(toggle.button_pressed and category.button_pressed and not toggle_glow._active and not category_glow._active, "activated switch and category remain active without selection animation")
	await create_timer(GuiButtonGlow.HALF_CYCLE + 0.05).timeout
	_check(toggle_glow._pulse == null and category_glow._pulse == null and not toggle.get_node("SelectionGlow/WhiteLight").visible and not category.get_node("SelectionGlow/WhiteLight").visible, "activation never starts a repeating white glow")
	_check(is_equal_approx((toggle.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color.a, active_opacity), "activation brightness stays constant")
	toggle.grab_focus()
	await _settle()
	_check(toggle_glow._active and toggle_glow._pulse != null and toggle.get_node("SelectionGlow/WhiteLight").visible, "focused active switch plays selection glow separately")
	toggle.disabled = true
	await _settle()
	_check(not toggle_glow._active and toggle_glow._pulse == null and toggle.button_pressed, "disabled switch stops selection animation and retains its value")
	toggle.disabled = false
	page.get_node("%ResetButton").grab_focus()
	await _hover(page.get_node("%Rows/ResolutionRow"))
	_test_description("resolution")
	_check(root.gui_get_focus_owner() == page.get_node("%ResetButton"), "mouse description updates preserve keyboard focus")
	category.grab_focus()
	await _test_sidebar(true)


func _test_description(key: String) -> void:
	var page := _main.settings_page
	for definition: Dictionary in GuiSettingsStore.definitions_for(page.current_category):
		if definition.key == key:
			_check(page.get_node("%DescriptionTitle").text == definition.label and page.get_node("%DescriptionText").text == definition.description, "description follows the selected %s setting" % key)
			return
	_check(false, "description key is in the current category")


func _test_header_and_actions() -> void:
	var page := _main.settings_page
	_check(page.find_child("BackButton", true, false) == null, "settings title has no return button")
	_check(page.get_node("%Title").get_parent() is HBoxContainer, "settings title has no background panel")
	_check(page.get_node("%Title").get_parent().get_child_count() == 1 and is_equal_approx(page.get_node("%Title").global_position.x, page.get_node("%Categories").global_position.x), "settings title stands alone and aligns with the sidebar")
	var reset := page.get_node("%ResetButton") as Button
	var apply := page.get_node("%ApplyButton") as Button
	_check(reset.get_parent() == apply.get_parent() and is_equal_approx(apply.global_position.x - reset.get_global_rect().end.x, 12), "reset and apply are adjacent")
	_check(page.get_node_or_null("%Status") == null and not page.get_node("%ErrorMessage").visible, "there is no persistent saved indicator")
	_check((page.get_node("%OptionsPanel").get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a == 0.0, "configuration list has no background")
	var margin := page.get_node("%OptionsPanel/Margin") as MarginContainer
	_check(margin.get_theme_constant("margin_top") == 0 and margin.get_theme_constant("margin_bottom") == 0, "configuration list has no vertical padding")
	for row: PanelContainer in page.get_node("%Rows").get_children():
		var background := row.get_theme_stylebox("panel") as StyleBoxFlat
		_check(background.bg_color.r == 0 and background.bg_color.g == 0 and background.bg_color.b == 0 and background.bg_color.a > 0 and background.bg_color.a < 1, "%s keeps its translucent black background" % row.name)


func _category(category_id: String) -> void:
	await _click(_main.settings_page.get_node("%Categories/" + category_id.to_pascal_case() + "CategoryButton"))
	_check(_main.settings_page.current_category == category_id, "mouse switches to %s" % category_id)


func _request_settings_exit() -> void:
	if not _main.settings_page.sidebar_has_focus():
		await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)


func _click(control: Control, shift: bool = false) -> void:
	await _wait_for_modals()
	await _settle()
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(control)
			await _settle()
			break
		ancestor = ancestor.get_parent()
	await _click_at(control.get_global_rect().get_center(), shift)


func _click_at(position: Vector2, shift: bool = false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.shift_pressed = shift
		event.position = position
		event.global_position = position
		root.push_input(event, true)
		await process_frame
	await _wait_for_modals()
	await _settle()


func _hover(control: Control) -> void:
	await _settle()
	var event := InputEventMouseMotion.new()
	event.position = control.global_position + Vector2(12, control.size.y / 2.0)
	event.global_position = event.position
	root.push_input(event, true)
	await _settle()


func _key(code: int, shift: bool = false, advance_frames: bool = true) -> void:
	if advance_frames:
		await _wait_for_modals()
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = pressed
		root.push_input(event, true)
		if advance_frames:
			await process_frame
	if advance_frames:
		await _wait_for_modals()
		await _settle()


func _wait_for_modals() -> void:
	for node: Node in root.find_children("*", "", true, false):
		if is_instance_valid(node) and node is GuiModal:
			while is_instance_valid(node) and node.is_transitioning():
				await process_frame
	if is_instance_valid(_main):
		while _main.is_transitioning():
			await process_frame


func _settle() -> void:
	await process_frame
	await process_frame


func _capture(label: String, settle_modals: bool = true, checkerboard: bool = true) -> void:
	if _capture_prefix.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		_check(false, "screenshots require a graphical display")
		return
	if settle_modals:
		await _wait_for_modals()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if checkerboard:
		var white_cell := image.get_pixel(74, 10)
		_check(image.get_pixel(10, 10).is_equal_approx(Color.BLACK) and white_cell.r > 0.05 and white_cell.r < 1 and is_equal_approx(white_cell.r, white_cell.g) and is_equal_approx(white_cell.g, white_cell.b), "capture %s has a checkerboard under the black mask" % label)
	_check(image.save_png(_capture_prefix + "-" + label + ".png") == OK, "capture %s" % label)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
