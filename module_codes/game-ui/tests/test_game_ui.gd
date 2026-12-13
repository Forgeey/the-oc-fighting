extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")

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
	_check(_main.navigation_page.visible and not _main.settings_page.visible, "startup opens navigation")
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/main.tscn", "main scene is configured")
	_test_theme()
	_test_page_masks()
	_test_input_hints(false)
	await _test_selection_glow()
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
	await _click(page.get_node("%BackButton"))
	_check(page.get_node("ExitOverlay").visible and page.visible, "pending changes open a return dialog")
	_test_description("interface_sounds")
	await _key(KEY_ESCAPE)
	_check(not page.get_node("ExitOverlay").visible and page.visible and page.is_dirty(), "Escape cancels the exit dialog before changing page focus")
	await _key(KEY_ESCAPE)
	_check(page.sidebar_has_focus() and page.current_category == "accessibility" and page.is_dirty(), "Escape from the back button restores sidebar focus")
	await _click(page.get_node("%BackButton"))
	await _key(KEY_TAB)
	_check(page.get_node("ExitOverlay").is_ancestor_of(root.gui_get_focus_owner()), "modal retains keyboard focus")
	await _capture("pending-changes")
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/ContinueButton"))
	_check(not page.get_node("ExitOverlay").visible and page.is_dirty(), "continue editing retains the draft")
	await _click(page.get_node("%BackButton"))
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/DiscardButton"))
	_check(_main.navigation_page.visible and not page.visible, "discard returns to navigation")
	_check(_main.get_node("%InputHint").visible and _main._preview_values.interface_sounds, "discard restores live previews")
	_check(_main.settings_store.values.light_attack == KEY_T, "discard preserves earlier applied bindings")
	await _click(_main.navigation_page.settings_button)
	await _category("audio")
	await _click(page.get_node("%ResetButton"))
	_check(page.draft == GuiSettingsStore.defaults() and page.is_dirty(), "reset stages defaults for every category")
	_check(_main.settings_store.values.master_volume == 38, "reset does not save automatically")
	await _click(page.get_node("%BackButton"))
	await _click(page.get_node("ExitOverlay/Center/Panel/Margin/Content/Actions/SaveAndExitButton"))
	_check(_main.navigation_page.visible and _main.settings_store.values == GuiSettingsStore.defaults(), "apply and return saves defaults")
	_check(reloaded.load_settings() == OK and reloaded.values == GuiSettingsStore.defaults(), "default values persist")
	await _click(_main.navigation_page.settings_button)
	await _category("display")
	await _test_sidebar(true)
	root.size = Vector2i(960, 540)
	await _settle()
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
	await _key(KEY_ESCAPE)
	_check(_main.navigation_page.visible, "Escape returns when there are no pending changes")
	_check(not (page.get_node("%Categories/DisplayCategoryButton/SelectionGlow") as GuiButtonGlow)._active and not (page.get_setting_editor("vsync").get_node("SelectionGlow") as GuiButtonGlow)._active, "hidden settings stop selection glows for active controls")
	_main.queue_free()
	await _settle()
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
	for page: Control in [_main.navigation_page, _main.settings_page]:
		var mask := page.get_node("%PageMask") as ColorRect
		_check(mask.color.r == 0 and mask.color.g == 0 and mask.color.b == 0 and mask.color.a > 0 and mask.color.a < 1, "%s has a translucent black mask" % page.name)
		_check(mask.get_global_rect() == _main.get_global_rect(), "%s mask covers the viewport" % page.name)


func _test_input_hints(settings: bool) -> void:
	var hint := _main.get_node("%InputHint") as GuiInputHint
	var background := hint.get_theme_stylebox("panel") as StyleBoxFlat
	_check(background != null and background.bg_color.a > 0 and background.bg_color.a < 1, "input hints have a translucent background")
	var groups := hint.get_node("Items") as HBoxContainer
	_check(groups.get_child_count() == (5 if settings else 3), "input hints show separate action groups for the current page")
	for index: int in range(groups.get_child_count()):
		var group := groups.get_child(index) as HBoxContainer
		_check(not group.get_node("Text").text.is_empty() and group.get_node("Icons").get_child_count() > 0, "%s combines icons and text" % group.name)
		for icon: TextureRect in group.get_node("Icons").get_children():
			_check(icon.texture != null and icon.texture.resource_path.begins_with("res://assets/ui/godot/"), "%s uses Godot default icons" % group.name)
		if index > 0:
			var previous := groups.get_child(index - 1) as Control
			_check(group.global_position.x - previous.get_global_rect().end.x >= 27, "input hint groups are separated by spacing")
	_check(hint.get_global_rect().end.x <= _main.get_global_rect().end.x and hint.get_global_rect().end.y <= _main.get_global_rect().end.y, "input hints fit the viewport")
	_check(hint.mouse_filter == Control.MOUSE_FILTER_IGNORE and hint.focus_mode == Control.FOCUS_NONE, "input hints do not intercept navigation")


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
	var back := page.get_node("%BackButton") as Button
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := back.get_theme_stylebox(state) as StyleBoxFlat
		_check(style != null and style.bg_color.a == 0, "return button %s has no background" % state)
	_check(page.get_node("%Title").get_parent() is HBoxContainer, "settings title has no background panel")
	_check(back.has_node("SelectionGlow") and not back.has_node("SelectionGlow/WhiteLight"), "return button glow preserves its transparent background")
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


func _click(control: Control) -> void:
	await _settle()
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(control)
			await _settle()
			break
		ancestor = ancestor.get_parent()
	var position := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		event.global_position = position
		root.push_input(event, true)
		await process_frame
	await _settle()


func _hover(control: Control) -> void:
	await _settle()
	var event := InputEventMouseMotion.new()
	event.position = control.global_position + Vector2(12, control.size.y / 2.0)
	event.global_position = event.position
	root.push_input(event, true)
	await _settle()


func _key(code: int, shift: bool = false, advance_frames: bool = true) -> void:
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
		await _settle()


func _settle() -> void:
	await process_frame
	await process_frame


func _capture(label: String) -> void:
	if _capture_prefix.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		_check(false, "screenshots require a graphical display")
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var white_cell := image.get_pixel(74, 10)
	_check(image.get_pixel(10, 10).is_equal_approx(Color.BLACK) and white_cell.r > 0.05 and white_cell.r < 1 and is_equal_approx(white_cell.r, white_cell.g) and is_equal_approx(white_cell.g, white_cell.b), "capture %s has a checkerboard under the black mask" % label)
	_check(image.save_png(_capture_prefix + "-" + label + ".png") == OK, "capture %s" % label)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
