class_name GuiButtonGlow
extends Control

const MIN_ALPHA: float = 0.06
const MAX_ALPHA: float = 0.20
const HALF_CYCLE: float = 0.30
const TEXT_MIN_ALPHA: float = 0.85

var _button: Button
var _light: ColorRect
var _pulse: Tween
var _active: bool = false
var _pressing: bool = false
var _transparent: bool = false
var _original_modulate: Color


static func attach(button: Button) -> void:
	if button.has_node("SelectionGlow"):
		return
	var glow := GuiButtonGlow.new()
	glow.name = "SelectionGlow"
	button.add_child(glow)


func _ready() -> void:
	_button = get_parent() as Button
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transparent = _button.theme_type_variation in [&"TransparentButton", &"InputHintButton"]
	_original_modulate = _button.self_modulate
	_button.button_down.connect(_on_button_down)
	_button.button_up.connect(_on_button_up)
	_button.focus_entered.connect(_sync_selection)
	_button.focus_exited.connect(_sync_selection)
	if not _transparent:
		_light = ColorRect.new()
		_light.name = "WhiteLight"
		_light.color = Color.WHITE
		_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_light)
		_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_light.hide()
	_sync_selection()


func _process(_delta: float) -> void:
	_sync_selection()


func _exit_tree() -> void:
	if _pulse != null:
		_pulse.kill()


func _sync_selection() -> void:
	if not _button.is_visible_in_tree() or _button.disabled:
		_pressing = false
	var selected := _button.is_visible_in_tree() and not _button.disabled and (
		_button.has_focus() or _pressing
	)
	if selected == _active:
		return
	_active = selected
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	if not selected:
		_button.self_modulate = _original_modulate
		if _light != null:
			_light.hide()
		return
	_pulse = create_tween().set_trans(Tween.TRANS_LINEAR).set_loops()
	if _transparent:
		_button.self_modulate.a = TEXT_MIN_ALPHA
		_pulse.tween_property(_button, "self_modulate:a", _original_modulate.a, HALF_CYCLE)
		_pulse.tween_property(_button, "self_modulate:a", TEXT_MIN_ALPHA, HALF_CYCLE)
	else:
		_light.modulate.a = MIN_ALPHA
		_light.show()
		_pulse.tween_property(_light, "modulate:a", MAX_ALPHA, HALF_CYCLE)
		_pulse.tween_property(_light, "modulate:a", MIN_ALPHA, HALF_CYCLE)


func _on_button_down() -> void:
	_pressing = true
	_sync_selection()


func _on_button_up() -> void:
	_pressing = false
	_sync_selection()
