class_name GuiPageMask
extends ColorRect

const FADE_DURATION: float = 0.24

var _rest_alpha: float = 1.0
var _tween: Tween


func _ready() -> void:
	_rest_alpha = color.a


func set_page_enabled(enabled: bool, animated: bool = true) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	var target := _rest_alpha if enabled else 0.0
	if not animated or is_equal_approx(color.a, target):
		color.a = target
		return
	_tween = create_tween()
	_tween.tween_property(self, "color:a", target, FADE_DURATION)
	_tween.finished.connect(_on_fade_finished)


func _on_fade_finished() -> void:
	_tween = null
