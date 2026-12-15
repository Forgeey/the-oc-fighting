class_name GuiLoadingPage
extends Control

const FRAME_INTERVAL: float = 0.04
const TIP_INTERVAL: float = 6.0
const REVEAL_DURATION: float = 0.6
const TIPS: Array[String] = [
	"123456789abab站位内容1",
	"123456789abab站位内容2",
	"123456789abab站位内容3",
]
const FRAMES: Array[Texture2D] = [
	preload("res://assets/ui/loading/loading_01.png"),
	preload("res://assets/ui/loading/loading_02.png"),
	preload("res://assets/ui/loading/loading_03.png"),
	preload("res://assets/ui/loading/loading_04.png"),
	preload("res://assets/ui/loading/loading_05.png"),
	preload("res://assets/ui/loading/loading_06.png"),
	preload("res://assets/ui/loading/loading_07.png"),
	preload("res://assets/ui/loading/loading_08.png"),
	preload("res://assets/ui/loading/loading_09.png"),
	preload("res://assets/ui/loading/loading_10.png"),
	preload("res://assets/ui/loading/loading_11.png"),
	preload("res://assets/ui/loading/loading_12.png"),
	preload("res://assets/ui/loading/loading_13.png"),
	preload("res://assets/ui/loading/loading_14.png"),
	preload("res://assets/ui/loading/loading_15.png"),
	preload("res://assets/ui/loading/loading_16.png"),
	preload("res://assets/ui/loading/loading_17.png"),
	preload("res://assets/ui/loading/loading_18.png"),
	preload("res://assets/ui/loading/loading_19.png"),
	preload("res://assets/ui/loading/loading_20.png"),
	preload("res://assets/ui/loading/loading_21.png"),
	preload("res://assets/ui/loading/loading_22.png"),
	preload("res://assets/ui/loading/loading_23.png"),
	preload("res://assets/ui/loading/loading_24.png"),
	preload("res://assets/ui/loading/loading_25.png"),
	preload("res://assets/ui/loading/loading_26.png"),
	preload("res://assets/ui/loading/loading_27.png"),
	preload("res://assets/ui/loading/loading_28.png"),
	preload("res://assets/ui/loading/loading_29.png"),
	preload("res://assets/ui/loading/loading_30.png"),
]

@export var use_background_mask: bool = true

signal exit_requested
signal transition_finished(completed: bool)
signal reveal_progress_changed(progress: float, fading_out: bool)

var tip_index: int = 0
var frame_index: int = 0
var _tip_elapsed: float = 0.0
var _frame_elapsed: float = 0.0
var _reveal_tween: Tween
var _page_transitioning: bool = false

@onready var _reveal_material: ShaderMaterial = %Reveal.material
@onready var _content: Control = %Content
@onready var _bottom_bar: Control = %BottomBar
@onready var _tip_label: Label = %TipLabel
@onready var _animation: TextureRect = %LoadingAnimation


func _ready() -> void:
	resized.connect(_sync_size)
	visibility_changed.connect(_on_visibility_changed)
	_sync_size()
	_set_reveal(0.0)
	_show_tip()
	_show_frame()
	set_process(false)


func begin() -> void:
	tip_index = 0
	frame_index = 0
	_tip_elapsed = 0.0
	_frame_elapsed = 0.0
	_show_tip()
	_show_frame()
	set_process(true)


func set_page_transitioning(active: bool) -> void:
	_page_transitioning = active


func play_enter() -> void:
	_start_reveal(false)


func play_exit() -> void:
	_start_reveal(true)


func hint_lift() -> float:
	return _bottom_bar.size.y


func _process(delta: float) -> void:
	_frame_elapsed += delta
	var frame := int(_frame_elapsed / FRAME_INTERVAL) % FRAMES.size()
	if frame != frame_index:
		frame_index = frame
		_show_frame()
	_tip_elapsed += delta
	if _tip_elapsed >= TIP_INTERVAL:
		_tip_elapsed -= TIP_INTERVAL
		tip_index = (tip_index + 1) % TIPS.size()
		_show_tip()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _page_transitioning:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		exit_requested.emit()


func _start_reveal(fading_out: bool) -> void:
	if _reveal_tween != null:
		_reveal_tween.kill()
	_reveal_material.set_shader_parameter(&"fading_out", fading_out)
	_set_reveal(0.0)
	_reveal_tween = create_tween().set_trans(Tween.TRANS_LINEAR)
	_reveal_tween.tween_method(_set_reveal, 0.0, 1.0, REVEAL_DURATION)
	_reveal_tween.tween_callback(_finish_reveal)


func _finish_reveal() -> void:
	_reveal_tween = null
	transition_finished.emit(true)


func _set_reveal(progress: float) -> void:
	_reveal_material.set_shader_parameter(&"progress", progress)
	reveal_progress_changed.emit(progress, _reveal_material.get_shader_parameter(&"fading_out"))


func _sync_size() -> void:
	_content.size = size
	_reveal_material.set_shader_parameter(&"page_size", size)


func _show_tip() -> void:
	_tip_label.text = TIPS[tip_index]


func _show_frame() -> void:
	_animation.texture = FRAMES[frame_index]


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		return
	set_process(false)
	if _reveal_tween != null:
		_reveal_tween.kill()
		_reveal_tween = null
		transition_finished.emit(false)
