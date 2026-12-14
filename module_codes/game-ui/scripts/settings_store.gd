class_name GuiSettingsStore
extends RefCounted

const CATEGORIES: Array[Dictionary] = [
	{"id": "display", "label": "显示", "description": "调整窗口与画面表现。窗口更改在应用后生效。"},
	{"id": "audio", "label": "声音", "description": "声音调整可即时试听，应用后保存。"},
	{"id": "controls", "label": "操作", "description": "点击按键重新绑定。此处演示战斗键位配置。"},
	{"id": "accessibility", "label": "辅助", "description": "按自己的习惯调整界面体验。"},
]
const DEFINITIONS: Array[Dictionary] = [
	{"key": "window_mode", "category": "display", "label": "显示模式", "hint": "选择窗口或全屏显示", "description": "选择窗口、无边框全屏或独占全屏，应用后生效。全屏时使用桌面分辨率。", "kind": "choice", "options": ["窗口", "无边框全屏", "独占全屏"], "default": 0},
	{"key": "resolution", "category": "display", "label": "窗口分辨率", "hint": "全屏模式使用桌面分辨率", "description": "设置窗口大小，应用后生效。实际尺寸会适配屏幕可用区域；全屏模式使用桌面分辨率，此项禁用。", "kind": "choice", "options": ["960 × 540", "1280 × 720", "1600 × 900", "1920 × 1080"], "default": 1},
	{"key": "vsync", "category": "display", "label": "垂直同步", "hint": "减少画面撕裂", "description": "让画面刷新与显示器同步，减少画面撕裂。切换后需应用，帧率仍受「帧率上限」限制。", "kind": "toggle", "default": true},
	{"key": "fps_limit", "category": "display", "label": "帧率上限", "hint": "界面演示的渲染帧率", "description": "选择界面渲染的帧率上限，应用后生效。选择「不限」时不主动限制帧率。", "kind": "choice", "options": ["60 FPS", "120 FPS", "不限"], "default": 0},
	{"key": "master_volume", "category": "audio", "label": "主音量", "hint": "控制所有声音的整体音量", "description": "控制所有声音的整体音量，修改时即时预览。应用后保存；放弃更改会恢复已保存的音量。", "kind": "slider", "min": 0, "max": 100, "default": 80},
	{"key": "music_volume", "category": "audio", "label": "音乐音量", "hint": "背景音乐的音量", "description": "调整背景音乐的音量。当前演示没有背景音乐；应用后保存该设置。", "kind": "slider", "min": 0, "max": 100, "default": 70},
	{"key": "sfx_volume", "category": "audio", "label": "音效音量", "hint": "点击试听按钮试听", "description": "调整音效音量，修改时即时预览。点击「试听音效」试听，应用后保存。", "kind": "slider", "min": 0, "max": 100, "default": 85},
	{"key": "mute", "category": "audio", "label": "全部静音", "hint": "暂时关闭声音，保留音量设置", "description": "关闭全部声音并保留各项音量，切换时即时预览。关闭静音即可恢复声音，应用后保存。", "kind": "toggle", "default": false},
	{"key": "move_left", "category": "controls", "label": "向左移动", "hint": "战斗操作", "description": "设置向左移动的演示按键。点击后按下新键，Esc 取消。按键不可重复；当前未接入实际战斗。", "kind": "key", "default": KEY_A},
	{"key": "move_right", "category": "controls", "label": "向右移动", "hint": "战斗操作", "description": "设置向右移动的演示按键。点击后按下新键，Esc 取消。按键不可重复；当前未接入实际战斗。", "kind": "key", "default": KEY_D},
	{"key": "jump", "category": "controls", "label": "跳跃", "hint": "战斗操作", "description": "设置跳跃的演示按键。点击后按下新键，Esc 取消。按键不可重复；当前未接入实际战斗。", "kind": "key", "default": KEY_W},
	{"key": "crouch", "category": "controls", "label": "下蹲", "hint": "战斗操作", "description": "设置下蹲的演示按键。点击后按下新键，Esc 取消。按键不可重复；当前未接入实际战斗。", "kind": "key", "default": KEY_S},
	{"key": "light_attack", "category": "controls", "label": "轻攻击", "hint": "战斗操作", "description": "设置轻攻击的演示按键。点击后按下新键，Esc 取消。按键不可重复；当前未接入实际战斗。", "kind": "key", "default": KEY_J},
	{"key": "heavy_attack", "category": "controls", "label": "重攻击", "hint": "战斗操作", "description": "设置重攻击的演示按键。点击后按下新键，Esc 取消。按键不可重复；当前未接入实际战斗。", "kind": "key", "default": KEY_K},
	{"key": "special_attack", "category": "controls", "label": "特殊技", "hint": "战斗操作", "description": "设置特殊技的演示按键。点击后按下新键，Esc 取消。按键不可重复；当前未接入实际战斗。", "kind": "key", "default": KEY_L},
	{"key": "interface_sounds", "category": "accessibility", "label": "界面音效", "hint": "选择与确认时播放提示音", "description": "鼠标选择、键盘导航和确认操作时播放不同提示音，切换时即时预览。关闭后仍可主动试听；应用后保存，放弃更改会恢复原设置。", "kind": "toggle", "default": true},
	{"key": "show_hints", "category": "accessibility", "label": "操作提示", "hint": "显示页面底部的操作提示", "description": "显示页面底部的键盘操作提示，切换时即时预览。应用后保存；放弃更改会恢复原设置。", "kind": "toggle", "default": true},
]
const RESOLUTIONS: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const FPS_LIMITS: Array[int] = [60, 120, 0]
const RESERVED_KEYS: Array[int] = [KEY_ESCAPE, KEY_TAB, KEY_ENTER, KEY_KP_ENTER]

var save_path: String = "user://gui_settings.cfg"
var values: Dictionary = defaults()


static func defaults() -> Dictionary:
	var result: Dictionary = {}
	for definition: Dictionary in DEFINITIONS:
		result[definition.key] = definition.default
	return result


static func definitions_for(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for definition: Dictionary in DEFINITIONS:
		if definition.category == category:
			result.append(definition)
	return result


static func sanitize(source: Dictionary) -> Dictionary:
	var result := defaults()
	var used_keys: Array[int] = []
	for definition: Dictionary in DEFINITIONS:
		var key: String = definition.key
		var candidate: Variant = source.get(key, definition.default)
		match definition.kind:
			"toggle":
				if candidate is bool:
					result[key] = candidate
			"choice":
				if candidate is int and candidate >= 0 and candidate < definition.options.size():
					result[key] = candidate
			"slider":
				if (candidate is int or candidate is float) and is_finite(float(candidate)):
					result[key] = clampi(int(candidate), definition.min, definition.max)
			"key":
				if candidate is int and candidate > 0 and candidate < KEY_UNKNOWN and not candidate in RESERVED_KEYS and not candidate in used_keys and not OS.get_keycode_string(candidate).is_empty():
					result[key] = candidate
				if result[key] in used_keys:
					# Malformed bindings are recovered together, preserving unique defaults.
					for binding: Dictionary in definitions_for("controls"):
						result[binding.key] = binding.default
					return _sanitize_without_bindings(source, result)
				used_keys.append(result[key])
	return result


static func _sanitize_without_bindings(source: Dictionary, recovered: Dictionary) -> Dictionary:
	var clean_source := source.duplicate(true)
	for binding: Dictionary in definitions_for("controls"):
		clean_source[binding.key] = recovered[binding.key]
	return sanitize(clean_source)


func load_settings() -> Error:
	values = defaults()
	var config := ConfigFile.new()
	var error := config.load(save_path)
	if error != OK:
		return error
	var loaded: Dictionary = {}
	for definition: Dictionary in DEFINITIONS:
		loaded[definition.key] = config.get_value(definition.category, definition.key, definition.default)
	values = sanitize(loaded)
	return OK


func commit(source: Dictionary) -> Error:
	var sanitized := sanitize(source)
	var config := ConfigFile.new()
	for definition: Dictionary in DEFINITIONS:
		config.set_value(definition.category, definition.key, sanitized[definition.key])
	var error := config.save(save_path)
	if error == OK:
		values = sanitized
	return error
