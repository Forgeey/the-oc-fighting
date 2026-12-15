class_name GuiButtonGlow
extends Control

const MIN_ALPHA: float = 0.06
const MAX_ALPHA: float = 0.20
const HALF_CYCLE: float = 0.30
const TEXT_MIN_ALPHA: float = 0.85

var _button: Button
var _popup: PopupMenu
var _popup_hover: StyleBoxFlat
var _popup_hover_color: Color
var _focused_item: int = -1
var _light: ColorRect
var _pulse: Tween
var _active: bool = false
var _pressing: bool = false
var _transparent: bool = false
var _original_modulate: Color


static func attach(button: Button) -> void:
	if not button.has_node("SelectionGlow"):
		var glow := GuiButtonGlow.new()
		glow.name = "SelectionGlow"
		button.add_child(glow)
	if button is OptionButton:
		_attach_popup(button.get_popup())


static func _attach_popup(popup: PopupMenu) -> void:
	if popup.has_node("SelectionGlow"):
		return
	var glow := GuiButtonGlow.new()
	glow.name = "SelectionGlow"
	popup.add_child(glow)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup = get_parent() as PopupMenu
	if _popup != null:
		# Animate the native hover style so the glow follows the exact item hit area.
		_popup_hover = _popup.get_theme_stylebox("hover").duplicate() as StyleBoxFlat
		_popup_hover_color = _popup_hover.bg_color
		_popup.add_theme_stylebox_override("hover", _popup_hover)
		_popup.visibility_changed.connect(_sync_selection)
		_popup.id_focused.connect(_on_popup_focused)
		_sync_selection()
		return
	_button = get_parent() as Button
	_transparent = _button.theme_type_variation in [&"TransparentButton", &"InputHintButton"]
	_original_modulate = _button.self_modulate
	_button.button_down.connect(_on_button_down)
	_button.button_up.connect(_on_button_up)
	_button.focus_entered.connect(_sync_selection)
	_button.focus_exited.connect(_sync_selection)
	if _button is OptionButton:
		_button.get_popup().visibility_changed.connect(_sync_selection)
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
	var selected: bool = false
	var item_changed: bool = false
	if _popup != null:
		var focused_item := _popup.get_focused_item() if _popup.visible else -1
		item_changed = focused_item != _focused_item
		_focused_item = focused_item
		selected = focused_item >= 0 and focused_item < _popup.item_count and not (
			_popup.is_item_disabled(focused_item) or _popup.is_item_separator(focused_item)
		)
	else:
		var popup_open: bool = _button is OptionButton and _button.get_popup().visible
		if not _button.is_visible_in_tree() or _button.disabled or popup_open:
			_pressing = false
		selected = _button.is_visible_in_tree() and not _button.disabled and not popup_open and (
			_button.has_focus() or _pressing
		)
	if selected == _active and not item_changed:
		return
	_active = selected
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	if not selected:
		if _button != null:
			_button.self_modulate = _original_modulate
		if _popup_hover != null:
			_popup_hover.bg_color = _popup_hover_color
		if _light != null:
			_light.hide()
		return
	_pulse = create_tween().set_trans(Tween.TRANS_LINEAR).set_loops()
	if _popup_hover != null:
		_popup_hover.bg_color = Color(1.0, 1.0, 1.0, MIN_ALPHA)
		_pulse.tween_property(_popup_hover, "bg_color:a", MAX_ALPHA, HALF_CYCLE)
		_pulse.tween_property(_popup_hover, "bg_color:a", MIN_ALPHA, HALF_CYCLE)
	elif _transparent:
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


func _on_popup_focused(_id: int) -> void:
	_sync_selection()
