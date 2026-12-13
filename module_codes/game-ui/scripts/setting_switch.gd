class_name GuiSettingSwitch
extends Button


func _init() -> void:
	toggle_mode = true
	theme_type_variation = &"SwitchButton"
	custom_minimum_size = Vector2(144, 42)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggled.connect(_sync_value)
	_sync_value(false)


func _draw() -> void:
	var track_size := Vector2(
		get_theme_constant("switch_width"), get_theme_constant("switch_height")
	)
	var padding := get_theme_stylebox("normal").content_margin_right
	var track := Rect2(Vector2(size.x - padding - track_size.x, (size.y - track_size.y) / 2.0), track_size)
	var track_style := "switch_on" if button_pressed else "switch_off"
	draw_style_box(get_theme_stylebox(track_style), track)
	var inset := float(get_theme_constant("switch_inset"))
	var thumb_size := Vector2.ONE * (track_size.y - inset * 2.0)
	var thumb_position := track.position + Vector2(inset, inset)
	if button_pressed:
		thumb_position.x = track.end.x - inset - thumb_size.x
	var thumb_color := "switch_thumb_on" if button_pressed else "switch_thumb_off"
	if disabled:
		thumb_color = "switch_thumb_disabled"
	draw_rect(Rect2(thumb_position, thumb_size), get_theme_color(thumb_color))


func _sync_value(enabled: bool) -> void:
	text = "开启" if enabled else "关闭"
	queue_redraw()
