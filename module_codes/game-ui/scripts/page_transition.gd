class_name GuiPageTransition
extends Node

const SLIDE_DURATION: float = 0.24
const EDGE_MARGIN: float = 24.0

signal finished(completed: bool)
signal phase_changed(phase: float)

class SlideItem extends Node:
	var phase: float = 0.0:
		set(value):
			phase = clampf(value, 0.0, 1.0)
			_apply_motion()
	var control: Control
	var _page: Control
	var _slot: Control
	var _direction: Vector2
	var _rest_anchor_offset: Vector2
	var _anchor: Vector2
	var _rest_modulate: Color

	func configure(page: Control, content: Control, direction: Vector2) -> void:
		_page = page
		control = content
		_slot = content.get_parent() as Control
		_direction = direction
		if _slot != _page:
			control.grow_horizontal = Control.GROW_DIRECTION_END
			control.grow_vertical = Control.GROW_DIRECTION_END
			control.minimum_size_changed.connect(_sync_minimum_size)
			_sync_minimum_size()
			_slot.size = _slot.size.max(_slot.custom_minimum_size)
			control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_slot.resized.connect(_on_layout_changed)
		capture_rest()
		_page.resized.connect(_on_layout_changed)

	func capture_rest() -> void:
		_anchor = Vector2(control.anchor_left, control.anchor_top)
		_rest_anchor_offset = control.position - _slot.size * _anchor
		_rest_modulate = control.modulate

	func _sync_minimum_size() -> void:
		_slot.custom_minimum_size = control.get_combined_minimum_size()

	func _on_layout_changed() -> void:
		if _slot != _page:
			control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if phase > 0.0:
			_apply_motion()

	func _apply_motion() -> void:
		if not is_instance_valid(control) or not is_instance_valid(_page):
			return
		var rest_position := _rest_anchor_offset + _slot.size * _anchor
		var origin := _slot.global_position + rest_position
		var page_rect := _page.get_global_rect()
		var displacement := Vector2.ZERO
		if _direction.x < 0:
			displacement.x = page_rect.position.x - origin.x - control.size.x - EDGE_MARGIN
		elif _direction.x > 0:
			displacement.x = page_rect.end.x - origin.x + EDGE_MARGIN
		if _direction.y < 0:
			displacement.y = page_rect.position.y - origin.y - control.size.y - EDGE_MARGIN
		elif _direction.y > 0:
			displacement.y = page_rect.end.y - origin.y + EDGE_MARGIN
		# Cubic acceleration on exit becomes deceleration when played backwards.
		control.position = rest_position + displacement * phase * phase * phase
		control.modulate = Color(_rest_modulate, _rest_modulate.a * (1.0 - phase))


var duration: float = SLIDE_DURATION
var entering: bool = false
var _items: Array[SlideItem] = []
var _player: AnimationPlayer
var _playing: bool = false
var phase: float = 0.0:
	set(value):
		phase = clampf(value, 0.0, 1.0)
		for item: SlideItem in _items:
			item.phase = phase
		phase_changed.emit(phase)


func configure(controls: Array[Control], directions: Array[Vector2]) -> void:
	var page := get_parent() as Control
	_player = AnimationPlayer.new()
	_player.name = "AnimationPlayer"
	add_child(_player)
	_player.animation_finished.connect(_on_animation_finished)
	page.visibility_changed.connect(_on_page_visibility_changed)
	var animation := Animation.new()
	animation.length = duration
	for index: int in range(controls.size()):
		var item := SlideItem.new()
		item.name = "Slide%d" % index
		add_child(item)
		item.configure(page, controls[index], directions[index])
		_items.append(item)
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath(".:phase"))
	animation.track_insert_key(track, 0.0, 0.0)
	animation.track_insert_key(track, duration, 1.0)
	var library := AnimationLibrary.new()
	library.add_animation(&"slide", animation)
	_player.add_animation_library(&"", library)
	reset()


func prepare_enter() -> void:
	_capture_rest()
	entering = true
	phase = 1.0


func prepare_exit() -> void:
	_capture_rest()
	entering = false
	phase = 0.0


func play_enter() -> void:
	entering = true
	_playing = true
	_player.play_backwards(&"slide")
	_player.seek(duration, true)
	_player.advance(0.0)


func play_exit() -> void:
	prepare_exit()
	_playing = true
	_player.play(&"slide")
	_player.seek(0.0, true)
	_player.advance(0.0)


func is_transitioning() -> bool:
	return _playing


func reset() -> void:
	if _player != null:
		_player.stop()
	_playing = false
	entering = false
	phase = 0.0


func cancel() -> void:
	var was_playing := _playing
	reset()
	if was_playing:
		finished.emit(false)


func _capture_rest() -> void:
	for item: SlideItem in _items:
		item.capture_rest()


func _on_animation_finished(_animation: StringName) -> void:
	_playing = false
	finished.emit(true)


func _on_page_visibility_changed() -> void:
	if not (get_parent() as Control).is_visible_in_tree():
		cancel()


func _exit_tree() -> void:
	cancel()
