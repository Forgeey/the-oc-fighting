class_name GuiBattleGauge
extends Control

const TRAIL_IDLE_DELAY: float = 1.0
const TRAIL_FADE_DURATION: float = 0.38
const LOSS_DURATION: float = 0.30
const LOSS_HEIGHT_SCALE: float = 2.0
const LOW_HEALTH_THRESHOLD: float = 0.20
const LOW_HEALTH_MIN_INTERVAL: float = 0.05
const LOW_HEALTH_MAX_INTERVAL: float = 0.12
const LOW_HEALTH_MIN_ALPHA: float = 0.72
const LOW_HEALTH_MAX_DIM_ALPHA: float = 0.86

class DamageSlice extends RefCounted:
	var high_ratio: float
	var low_ratio: float
	var elapsed: float = 0.0

	func _init(previous: float, current: float) -> void:
		high_ratio = previous
		low_ratio = current


@export var mirrored: bool = false
@export var damage_trail: bool = false
@export var low_health_warning: bool = false
@export_range(1, 6, 1) var segments: int = 1

var ratio: float = 1.0
var trail_ratio: float = 1.0
var _trail_alpha: float = 0.0
var _loss_slices: Array[DamageSlice] = []
var _flash_alpha: float = 0.0
var _warning_time_left: float = 0.0
var _warning_alpha: float = 1.0
var _warning_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _value_tween: Tween
var _trail_tween: Tween
var _flash_tween: Tween


func _ready() -> void:
	_warning_rng.randomize()
	resized.connect(queue_redraw)
	visibility_changed.connect(_on_visibility_changed)
	_refresh_processing()


func set_ratio(value: float, animated: bool = true) -> void:
	var target := clampf(value, 0.0, 1.0)
	if animated and is_equal_approx(target, ratio):
		return
	var previous := ratio
	_stop_value_tweens()
	if not animated:
		stop_animation()
		ratio = target
		trail_ratio = target
	elif damage_trail:
		ratio = target
		if target < previous:
			trail_ratio = maxf(trail_ratio, previous)
			_trail_alpha = 1.0
			_loss_slices.append(DamageSlice.new(previous, target))
			_trail_tween = create_tween()
			_trail_tween.tween_interval(TRAIL_IDLE_DELAY)
			_trail_tween.tween_method(_set_trail_ratio, trail_ratio, target, TRAIL_FADE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_trail_tween.parallel().tween_method(_set_trail_alpha, 1.0, 0.0, TRAIL_FADE_DURATION)
		else:
			trail_ratio = target
			_trail_alpha = 0.0
			_loss_slices.clear()
	else:
		trail_ratio = target
		_value_tween = create_tween()
		_value_tween.tween_method(_set_ratio, ratio, target, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_refresh_processing()
	queue_redraw()


func flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_alpha = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash_alpha, 1.0, 0.0, 0.18)
	queue_redraw()


func stop_animation() -> void:
	_stop_value_tweens()
	if _flash_tween != null:
		_flash_tween.kill()
		_flash_tween = null
	trail_ratio = ratio
	_trail_alpha = 0.0
	_loss_slices.clear()
	set_process(false)
	_flash_alpha = 0.0
	_warning_time_left = 0.0
	_warning_alpha = 1.0
	queue_redraw()


func _draw() -> void:
	draw_style_box(get_theme_stylebox("track", "BattleGauge"), Rect2(Vector2.ZERO, size))
	var area := Rect2(Vector2(4, 4), (size - Vector2(8, 8)).max(Vector2.ZERO))
	if area.size.x <= 0 or area.size.y <= 0:
		return
	if damage_trail:
		var trail_color := get_theme_color("trail_color", "BattleGauge")
		trail_color.a *= _trail_alpha
		_draw_fill(area, trail_ratio, trail_color)
	_draw_fill(area, ratio, _get_fill_color())
	for slice: DamageSlice in _loss_slices:
		var color := get_theme_color("loss_color", "BattleGauge")
		color.a *= _get_loss_alpha(slice)
		draw_rect(_get_loss_rect(slice), color)
	if _flash_alpha > 0:
		var color := get_theme_color("flash_color", "BattleGauge")
		color.a *= _flash_alpha
		draw_rect(area, color)


func _process(delta: float) -> void:
	if _has_low_health():
		_warning_time_left -= delta
		while _warning_time_left <= 0.0:
			_warning_alpha = 1.0 if _warning_alpha < 1.0 else _warning_rng.randf_range(LOW_HEALTH_MIN_ALPHA, LOW_HEALTH_MAX_DIM_ALPHA)
			_warning_time_left += _warning_rng.randf_range(LOW_HEALTH_MIN_INTERVAL, LOW_HEALTH_MAX_INTERVAL)
	for index: int in range(_loss_slices.size() - 1, -1, -1):
		var slice := _loss_slices[index]
		slice.elapsed += delta
		if slice.elapsed >= LOSS_DURATION:
			_loss_slices.remove_at(index)
	_refresh_processing()
	queue_redraw()


func _has_low_health() -> bool:
	return low_health_warning and ratio > 0.0 and ratio < LOW_HEALTH_THRESHOLD


func _get_fill_color() -> Color:
	if not _has_low_health():
		return get_theme_color("fill_color", "BattleGauge")
	var color := get_theme_color("low_health_color", "BattleGauge")
	color.a *= _warning_alpha
	return color


func _refresh_processing() -> void:
	if _has_low_health():
		if _warning_time_left <= 0.0:
			_warning_time_left = _warning_rng.randf_range(LOW_HEALTH_MIN_INTERVAL, LOW_HEALTH_MAX_INTERVAL)
	else:
		_warning_time_left = 0.0
		_warning_alpha = 1.0
	set_process(is_visible_in_tree() and (not _loss_slices.is_empty() or _has_low_health()))


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_refresh_processing()
	else:
		stop_animation()


func _get_loss_rect(slice: DamageSlice) -> Rect2:
	var area := Rect2(Vector2(4, 4), (size - Vector2(8, 8)).max(Vector2.ZERO))
	var progress := clampf(slice.elapsed / LOSS_DURATION, 0.0, 1.0)
	var height := area.size.y * lerpf(1.0, LOSS_HEIGHT_SCALE, sin(progress * PI * 0.5))
	var width := area.size.x * (slice.high_ratio - slice.low_ratio)
	var x := area.position.x + area.size.x * slice.low_ratio
	if mirrored:
		x = area.end.x - area.size.x * slice.high_ratio
	return Rect2(Vector2(x, area.get_center().y - height * 0.5), Vector2(width, height))


func _get_loss_alpha(slice: DamageSlice) -> float:
	return 1.0 - clampf(slice.elapsed / LOSS_DURATION, 0.0, 1.0)


func _draw_fill(area: Rect2, value: float, color: Color) -> void:
	var gap := 6.0
	var width := (area.size.x - gap * (segments - 1)) / segments
	for index: int in range(segments):
		var portion := clampf(value * segments - index, 0.0, 1.0)
		if portion <= 0:
			continue
		var x := area.position.x + index * (width + gap)
		if mirrored:
			x = area.end.x - (index + 1) * width - index * gap
			x += width * (1.0 - portion)
		draw_rect(Rect2(Vector2(x, area.position.y), Vector2(width * portion, area.size.y)), color)


func _set_ratio(value: float) -> void:
	ratio = value
	_refresh_processing()
	queue_redraw()


func _set_trail_ratio(value: float) -> void:
	trail_ratio = value
	queue_redraw()


func _set_trail_alpha(value: float) -> void:
	_trail_alpha = value
	queue_redraw()


func _set_flash_alpha(value: float) -> void:
	_flash_alpha = value
	queue_redraw()


func _stop_value_tweens() -> void:
	if _value_tween != null:
		_value_tween.kill()
		_value_tween = null
	if _trail_tween != null:
		_trail_tween.kill()
		_trail_tween = null


func _exit_tree() -> void:
	_stop_value_tweens()
	if _flash_tween != null:
		_flash_tween.kill()
