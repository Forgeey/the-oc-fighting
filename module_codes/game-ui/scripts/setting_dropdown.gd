class_name GuiSettingDropdown
extends OptionButton

const OPEN_DURATION: float = 0.14
const SLIDE_DISTANCE: float = 10.0

var _popup: PopupMenu
var _popup_panel: Control
var _popup_tween: Tween
var _popup_anchor: Vector2
var _popup_origin: Vector2
var _popup_pending: bool = false
var _slide_offset: float = 0.0


func _ready() -> void:
	_popup = get_popup()
	# PopupMenu is a Window; fade its native visual root without replacing its input.
	for child: Node in _popup.get_children(true):
		if child is PanelContainer:
			_popup_panel = child
			break
	_popup.about_to_popup.connect(_prepare_popup)
	_popup.visibility_changed.connect(_on_popup_visibility_changed)
	visibility_changed.connect(_on_visibility_changed)
	set_process(false)


func _prepare_popup() -> void:
	_stop_animation()
	_popup_anchor = get_screen_position()
	_popup_pending = true
	if _popup_panel != null:
		_popup_panel.modulate.a = 0.0
	set_process(true)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or disabled:
		_popup.hide()
	if not _popup.visible:
		_stop_animation()
		return
	if _popup_pending:
		# Capture the final native placement after the popup has been sized and shown.
		_popup_origin = Vector2(_popup.position)
		_popup_pending = false
		if _popup.get_focused_item() < 0 and selected >= 0:
			_popup.set_focused_item(selected)
		_slide_offset = SLIDE_DISTANCE if _popup_origin.y < _popup_anchor.y else -SLIDE_DISTANCE
		_popup_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_popup_tween.tween_property(self, "_slide_offset", 0.0, OPEN_DURATION)
		if _popup_panel != null:
			_popup_tween.tween_property(_popup_panel, "modulate:a", 1.0, OPEN_DURATION)
		_popup_tween.chain().tween_callback(_finish_animation)
	_popup.position = Vector2i(_popup_origin + get_screen_position() - _popup_anchor + Vector2(0, _slide_offset))


func _finish_animation() -> void:
	_popup_tween = null
	_slide_offset = 0.0
	if _popup_panel != null:
		_popup_panel.modulate.a = 1.0


func _stop_animation() -> void:
	if _popup_tween != null:
		_popup_tween.kill()
		_popup_tween = null
	_popup_pending = false
	_slide_offset = 0.0
	if is_instance_valid(_popup_panel):
		_popup_panel.modulate.a = 1.0
	set_process(false)


func _on_popup_visibility_changed() -> void:
	if not _popup.visible:
		_stop_animation()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_popup.hide()
		_stop_animation()


func _exit_tree() -> void:
	_stop_animation()
